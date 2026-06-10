/* =============================================
   ANORA — Cashfree Payment Webhook
   netlify/functions/cashfree-webhook.js

   Cashfree calls this URL after every payment attempt.
   We verify the signature and update the order in Firestore.
   ============================================= */

const crypto = require('crypto');

exports.handler = async function (event) {
  if (event.httpMethod !== 'POST') {
    return { statusCode: 405, body: 'Method Not Allowed' };
  }

  const SECRET_KEY = process.env.CASHFREE_SECRET_KEY;

  // Verify Cashfree signature
  const timestamp = event.headers['x-webhook-timestamp'];
  const signature = event.headers['x-webhook-signature'];
  const rawBody   = event.body;

  if (timestamp && signature && SECRET_KEY) {
    const signedPayload = `${timestamp}${rawBody}`;
    const expectedSig = crypto
      .createHmac('sha256', SECRET_KEY)
      .update(signedPayload)
      .digest('base64');

    if (expectedSig !== signature) {
      console.warn('[Webhook] Signature mismatch — ignoring');
      return { statusCode: 401, body: 'Unauthorized' };
    }
  }

  let payload;
  try {
    payload = JSON.parse(rawBody);
  } catch {
    return { statusCode: 400, body: 'Invalid JSON' };
  }

  const orderId     = payload?.data?.order?.order_id;
  const orderStatus = payload?.data?.payment?.payment_status;

  console.info(`[Webhook] Order ${orderId} → ${orderStatus}`);

  // Map Cashfree status to ANORA status
  const statusMap = {
    SUCCESS:    'Payment Approved',
    FAILED:     'Payment Failed',
    USER_DROPPED: 'Payment Abandoned',
    PENDING:    'Payment Pending',
  };

  const anoraStatus = statusMap[orderStatus] || orderStatus;

  // Update Firestore if Firebase Admin is available
  // (Optional — orders are also updated client-side on the return URL)
  try {
    const { initializeApp, getApps, cert } = require('firebase-admin/app');
    const { getFirestore }                  = require('firebase-admin/firestore');

    if (!getApps().length && process.env.FIREBASE_SERVICE_ACCOUNT) {
      const serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT);
      initializeApp({ credential: cert(serviceAccount) });
    }

    if (getApps().length && orderId) {
      const db = getFirestore();
      const snap = await db.collection('orders')
        .where('cashfreeOrderId', '==', orderId)
        .limit(1).get();

      if (!snap.empty) {
        await snap.docs[0].ref.update({
          orderStatus:      anoraStatus,
          cashfreeStatus:   orderStatus,
          lastUpdated:      new Date().toISOString(),
        });
        console.info(`[Webhook] Firestore updated for order ${orderId}`);
      }
    }
  } catch (err) {
    // Firebase Admin not configured — webhook still returns 200
    console.warn('[Webhook] Firestore update skipped:', err.message);
  }

  return { statusCode: 200, body: 'OK' };
};
