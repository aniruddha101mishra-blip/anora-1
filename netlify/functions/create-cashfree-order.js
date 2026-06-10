/* =============================================
   ANORA — Netlify Serverless Function
   netlify/functions/create-cashfree-order.js

   Creates a Cashfree payment session server-side
   so API credentials are never exposed to the browser.
   ============================================= */

exports.handler = async function (event) {
  // Only allow POST
  if (event.httpMethod !== 'POST') {
    return { statusCode: 405, body: 'Method Not Allowed' };
  }

  let body;
  try {
    body = JSON.parse(event.body);
  } catch {
    return { statusCode: 400, body: JSON.stringify({ error: 'Invalid JSON' }) };
  }

  const { orderId, amount, customerName, customerEmail, customerPhone } = body;

  if (!orderId || !amount || !customerName || !customerPhone) {
    return {
      statusCode: 400,
      body: JSON.stringify({ error: 'Missing required fields' }),
    };
  }

  // ── Cashfree credentials from Netlify environment variables ──
  // Set these in: Netlify Dashboard → Site → Environment Variables
  const APP_ID     = process.env.CASHFREE_APP_ID;
  const SECRET_KEY = process.env.CASHFREE_SECRET_KEY;
  const ENV        = process.env.CASHFREE_ENV || 'sandbox'; // 'sandbox' or 'production'

  const BASE_URL = ENV === 'production'
    ? 'https://api.cashfree.com/pg'
    : 'https://sandbox.cashfree.com/pg';

  try {
    const response = await fetch(`${BASE_URL}/orders`, {
      method: 'POST',
      headers: {
        'Content-Type':   'application/json',
        'x-api-version':  '2023-08-01',
        'x-client-id':    APP_ID,
        'x-client-secret': SECRET_KEY,
      },
      body: JSON.stringify({
        order_id:       orderId,
        order_amount:   amount,
        order_currency: 'INR',
        customer_details: {
          customer_id:    customerPhone.replace(/\D/g, ''),
          customer_name:  customerName,
          customer_email: customerEmail || 'customer@anora.in',
          customer_phone: customerPhone.replace(/\D/g, '').slice(-10),
        },
        order_meta: {
          return_url: `${process.env.SITE_URL || 'https://your-site.netlify.app'}/payment-result.html?order_id={order_id}&order_token={order_token}`,
          notify_url: `${process.env.SITE_URL || 'https://your-site.netlify.app'}/.netlify/functions/cashfree-webhook`,
        },
      }),
    });

    const data = await response.json();

    if (!response.ok) {
      console.error('[Cashfree] Order creation failed:', data);
      return {
        statusCode: response.status,
        body: JSON.stringify({ error: data.message || 'Cashfree error' }),
      };
    }

    return {
      statusCode: 200,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        payment_session_id: data.payment_session_id,
        order_id:           data.order_id,
        order_status:       data.order_status,
      }),
    };

  } catch (err) {
    console.error('[Cashfree] Network error:', err);
    return {
      statusCode: 500,
      body: JSON.stringify({ error: 'Internal server error' }),
    };
  }
};
