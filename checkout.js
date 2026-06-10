/* =============================================
   ANORA — Checkout Logic (Cashfree + UPI)
   checkout.js
   ============================================= */

import { db, storage } from './firebase-config.js';
import {
  collection, addDoc, serverTimestamp
} from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-firestore.js';
import {
  ref, uploadBytes, getDownloadURL
} from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-storage.js';

/* ── Config ── */
const UPI_ID = 'your-upi@phonepe'; // ← Replace with your UPI ID

/* ── Load cart ── */
function loadCart() {
  try { return JSON.parse(localStorage.getItem('anora_cart') || '[]'); }
  catch { return []; }
}
function cartTotal(cart) {
  return cart.reduce((s, i) => s + i.price * i.qty, 0);
}

const cart  = loadCart();
const total = cartTotal(cart);

/* ── DOM refs ── */
const coCartItems   = document.getElementById('coCartItems');
const coSubtotal    = document.getElementById('coSubtotal');
const coTotal       = document.getElementById('coTotal');
const coPayAmount   = document.getElementById('coPayAmount');
const coPayAmountCashfree = document.getElementById('coPayAmountCashfree');
const coUpiId       = document.getElementById('coUpiId');
const pageCheckout  = document.getElementById('pageCheckout');
const pageSuccess   = document.getElementById('pageSuccess');

if (coUpiId) coUpiId.textContent = UPI_ID;

/* ── Render cart ── */
if (cart.length === 0) {
  coCartItems.innerHTML = `<div class="co-empty-cart"><h2>Your cart is empty</h2><p><a href="index.html" style="color:var(--gold)">Back to shop →</a></p></div>`;
  ['coTotal','coSubtotal','coPayAmount','coPayAmountCashfree'].forEach(id => {
    const el = document.getElementById(id); if (el) el.textContent = '₹0';
  });
} else {
  coCartItems.innerHTML = cart.map(item => `
    <div class="co-cart-item">
      ${item.image
        ? `<img class="co-item-img" src="${esc(item.image)}" alt="${esc(item.name)}" />`
        : `<div class="co-item-img-placeholder">A</div>`}
      <div class="co-item-info">
        <div class="co-item-name">${esc(item.name)}</div>
        <div class="co-item-size">${esc(item.size)}</div>
        <div class="co-item-qty">Qty: ${item.qty}</div>
      </div>
      <div class="co-item-price">₹${(item.price * item.qty).toLocaleString('en-IN')}</div>
    </div>
  `).join('');
  const fmt = `₹${total.toLocaleString('en-IN')}`;
  ['coSubtotal','coTotal','coPayAmount','coPayAmountCashfree'].forEach(id => {
    const el = document.getElementById(id); if (el) el.textContent = fmt;
  });
}

/* ── Payment Method Toggle ── */
let activeMethod = 'cashfree';
const sectionCashfree = document.getElementById('sectionCashfree');
const sectionUpi      = document.getElementById('sectionUpi');

document.querySelectorAll('.co-pay-method-btn').forEach(btn => {
  btn.addEventListener('click', () => {
    activeMethod = btn.dataset.method;
    document.querySelectorAll('.co-pay-method-btn').forEach(b => b.classList.remove('active'));
    btn.classList.add('active');
    sectionCashfree.style.display = activeMethod === 'cashfree' ? 'block' : 'none';
    sectionUpi.style.display      = activeMethod === 'upi'      ? 'block' : 'none';
  });
});

/* ── Copy UPI ID ── */
const copyUpiBtn = document.getElementById('copyUpiBtn');
if (copyUpiBtn) {
  copyUpiBtn.addEventListener('click', () => {
    navigator.clipboard.writeText(UPI_ID).then(() => {
      copyUpiBtn.textContent = 'Copied!';
      copyUpiBtn.classList.add('copied');
      setTimeout(() => { copyUpiBtn.textContent = 'Copy'; copyUpiBtn.classList.remove('copied'); }, 2000);
    });
  });
}

/* ── Screenshot Upload (UPI flow) ── */
const uploadZone        = document.getElementById('uploadZone');
const uploadInner       = document.getElementById('uploadInner');
const screenshotInput   = document.getElementById('screenshotInput');
const screenshotPreview = document.getElementById('screenshotPreview');
const removeBtn         = document.getElementById('removeScreenshot');
const uploadError       = document.getElementById('uploadError');
let screenshotFile = null;

if (uploadZone) {
  uploadZone.addEventListener('click', () => screenshotInput.click());
  uploadZone.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') screenshotInput.click(); });
  uploadZone.addEventListener('dragover', e => { e.preventDefault(); uploadZone.classList.add('drag-over'); });
  uploadZone.addEventListener('dragleave', () => uploadZone.classList.remove('drag-over'));
  uploadZone.addEventListener('drop', e => {
    e.preventDefault(); uploadZone.classList.remove('drag-over');
    if (e.dataTransfer.files[0]) handleFileSelect(e.dataTransfer.files[0]);
  });
}
if (screenshotInput) screenshotInput.addEventListener('change', () => { if (screenshotInput.files[0]) handleFileSelect(screenshotInput.files[0]); });

function handleFileSelect(file) {
  if (!['image/jpeg','image/jpg','image/png'].includes(file.type)) { showUploadError('Only JPG, JPEG, PNG files are allowed.'); return; }
  if (file.size > 10 * 1024 * 1024) { showUploadError('File size must be under 10MB.'); return; }
  screenshotFile = file;
  uploadError.style.display = 'none';
  const reader = new FileReader();
  reader.onload = e => {
    screenshotPreview.src = e.target.result;
    screenshotPreview.style.display = 'block';
    uploadInner.style.display = 'none';
    uploadZone.classList.add('has-file');
    removeBtn.style.display = 'inline-block';
  };
  reader.readAsDataURL(file);
}

function showUploadError(msg) { uploadError.textContent = msg; uploadError.style.display = 'block'; }

if (removeBtn) removeBtn.addEventListener('click', e => {
  e.stopPropagation();
  screenshotFile = null;
  screenshotPreview.src = '';
  screenshotPreview.style.display = 'none';
  uploadInner.style.display = 'flex';
  uploadZone.classList.remove('has-file');
  removeBtn.style.display = 'none';
  screenshotInput.value = '';
  uploadError.style.display = 'none';
});

/* ── Helpers ── */
function generateOrderId() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  let id = 'ANORA-';
  for (let i = 0; i < 6; i++) id += chars[Math.floor(Math.random() * chars.length)];
  return id;
}

function validateForm(form) {
  const required = ['co-name','co-phone','co-address','co-city','co-state','co-pin'];
  let valid = true;
  required.forEach(id => {
    const el = form.querySelector(`#${id}`);
    if (!el.value.trim()) { el.classList.add('error'); el.addEventListener('input', () => el.classList.remove('error'), { once: true }); valid = false; }
  });
  const pin = form.querySelector('#co-pin');
  if (pin.value && !/^\d{6}$/.test(pin.value.trim())) { pin.classList.add('error'); valid = false; }
  return valid;
}

function getCustomer(form) {
  return {
    name:    form.querySelector('#co-name').value.trim(),
    phone:   form.querySelector('#co-phone').value.trim(),
    email:   form.querySelector('#co-email').value.trim(),
    address: form.querySelector('#co-address').value.trim(),
    city:    form.querySelector('#co-city').value.trim(),
    state:   form.querySelector('#co-state').value.trim(),
    pin:     form.querySelector('#co-pin').value.trim(),
  };
}

function showSuccess(orderId, customer, method) {
  document.getElementById('successOrderId').textContent = orderId;
  document.getElementById('successName').textContent    = customer.name;
  document.getElementById('successAmount').textContent  = `₹${total.toLocaleString('en-IN')}`;
  pageCheckout.style.display = 'none';
  pageSuccess.style.display  = 'flex';
  document.getElementById('stepIndicator3').classList.add('active');
  window.scrollTo({ top: 0, behavior: 'smooth' });
}

/* ══════════════════════════════════════════
   CASHFREE PAYMENT FLOW
   ══════════════════════════════════════════ */
const placeOrderBtnCashfree    = document.getElementById('placeOrderBtnCashfree');
const placeOrderTextCashfree   = document.getElementById('placeOrderTextCashfree');
const placeOrderSpinnerCashfree = document.getElementById('placeOrderSpinnerCashfree');

if (placeOrderBtnCashfree) {
  placeOrderBtnCashfree.addEventListener('click', async () => {
    if (cart.length === 0) return;

    const form = document.getElementById('checkoutForm');
    if (!validateForm(form)) { form.scrollIntoView({ behavior: 'smooth', block: 'center' }); return; }

    const customer = getCustomer(form);
    const orderId  = generateOrderId();

    // Show spinner
    placeOrderBtnCashfree.disabled = true;
    placeOrderTextCashfree.textContent = 'Initialising Payment…';
    placeOrderSpinnerCashfree.style.display = 'block';

    try {
      // 1. Save order to Firestore with pending status
      await addDoc(collection(db, 'orders'), {
        orderId,
        cashfreeOrderId:  orderId,
        customerName:     customer.name,
        phone:            customer.phone,
        email:            customer.email,
        address:          `${customer.address}, ${customer.city}, ${customer.state} - ${customer.pin}`,
        products:         cart.map(i => ({ id: i.id, name: i.name, size: i.size, price: i.price, qty: i.qty })),
        totalAmount:      total,
        paymentMethod:    'Cashfree',
        orderStatus:      'Payment Initiated',
        createdAt:        serverTimestamp(),
      });

      // 2. Create Cashfree payment session via serverless function
      const res = await fetch('/.netlify/functions/create-cashfree-order', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          orderId,
          amount:        total,
          customerName:  customer.name,
          customerEmail: customer.email || 'customer@anora.in',
          customerPhone: customer.phone,
        }),
      });

      if (!res.ok) throw new Error('Failed to create payment session');

      const { payment_session_id } = await res.json();

      // 3. Open Cashfree checkout
      const cashfree = Cashfree({ mode: 'production' }); // change to 'sandbox' for testing
      cashfree.checkout({
        paymentSessionId: payment_session_id,
        redirectTarget: '_self',
      });

      // Cart cleared on payment-result.html after success
    } catch (err) {
      console.error('[Cashfree] Error:', err);
      placeOrderBtnCashfree.disabled = false;
      placeOrderTextCashfree.textContent = 'Pay Now via Cashfree';
      placeOrderSpinnerCashfree.style.display = 'none';
      alert('Could not start payment. Please try again or use Manual UPI.');
    }
  });
}

/* ══════════════════════════════════════════
   MANUAL UPI FLOW (screenshot upload)
   ══════════════════════════════════════════ */
const placeOrderBtn     = document.getElementById('placeOrderBtn');
const placeOrderText    = document.getElementById('placeOrderText');
const placeOrderSpinner = document.getElementById('placeOrderSpinner');

if (placeOrderBtn) {
  placeOrderBtn.addEventListener('click', async () => {
    if (cart.length === 0) return;

    const form = document.getElementById('checkoutForm');
    if (!validateForm(form)) { form.scrollIntoView({ behavior: 'smooth', block: 'center' }); return; }

    if (!screenshotFile) {
      uploadError.textContent = 'Please upload your payment screenshot to continue.';
      uploadError.style.display = 'block';
      uploadZone.scrollIntoView({ behavior: 'smooth', block: 'center' });
      return;
    }

    const customer = getCustomer(form);
    const orderId  = generateOrderId();

    placeOrderBtn.disabled = true;
    placeOrderText.textContent = 'Placing Order…';
    placeOrderSpinner.style.display = 'block';

    try {
      // Upload screenshot
      const storageRef  = ref(storage, `screenshots/${orderId}-${Date.now()}.${screenshotFile.name.split('.').pop()}`);
      const snapshot    = await uploadBytes(storageRef, screenshotFile);
      const screenshotURL = await getDownloadURL(snapshot.ref);

      // Save to Firestore
      await addDoc(collection(db, 'orders'), {
        orderId,
        customerName:       customer.name,
        phone:              customer.phone,
        email:              customer.email,
        address:            `${customer.address}, ${customer.city}, ${customer.state} - ${customer.pin}`,
        products:           cart.map(i => ({ id: i.id, name: i.name, size: i.size, price: i.price, qty: i.qty })),
        totalAmount:        total,
        paymentMethod:      'Manual UPI',
        paymentScreenshot:  screenshotURL,
        orderStatus:        'Payment Verification Pending',
        createdAt:          serverTimestamp(),
      });

      localStorage.removeItem('anora_cart');
      showSuccess(orderId, customer, 'Manual UPI');

    } catch (err) {
      console.error('[UPI] Error:', err);
      placeOrderBtn.disabled = false;
      placeOrderText.textContent = 'Try Again';
      placeOrderSpinner.style.display = 'none';
      alert('Something went wrong. Please check your connection and try again.');
    }
  });
}

/* ── Helpers ── */
function esc(s) {
  return String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
}
