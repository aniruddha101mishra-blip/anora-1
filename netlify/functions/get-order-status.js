/* =============================================
   ANORA — Get Cashfree Order Status
   netlify/functions/get-order-status.js
   ============================================= */

exports.handler = async function (event) {
  const orderId = event.queryStringParameters?.order_id;
  if (!orderId) {
    return { statusCode: 400, body: JSON.stringify({ error: 'order_id required' }) };
  }

  const APP_ID     = process.env.CASHFREE_APP_ID;
  const SECRET_KEY = process.env.CASHFREE_SECRET_KEY;
  const ENV        = process.env.CASHFREE_ENV || 'sandbox';

  const BASE_URL = ENV === 'production'
    ? 'https://api.cashfree.com/pg'
    : 'https://sandbox.cashfree.com/pg';

  try {
    const res = await fetch(`${BASE_URL}/orders/${encodeURIComponent(orderId)}`, {
      headers: {
        'x-api-version':   '2023-08-01',
        'x-client-id':     APP_ID,
        'x-client-secret': SECRET_KEY,
      },
    });

    const data = await res.json();
    return {
      statusCode: 200,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(data),
    };
  } catch (err) {
    return { statusCode: 500, body: JSON.stringify({ error: err.message }) };
  }
};
