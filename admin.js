/* =============================================
   ANORA — Admin Dashboard Logic
   admin.js
   ============================================= */

import { db } from './firebase-config.js';
import {
  collection, getDocs, doc, updateDoc, query, orderBy
} from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-firestore.js';

/* ── Admin Password (change this) ── */
const ADMIN_PASSWORD = 'anora2026';

/* ── Login ── */
const adminLogin     = document.getElementById('adminLogin');
const adminDashboard = document.getElementById('adminDashboard');

// Check if already logged in this session
if (sessionStorage.getItem('anora_admin') === 'true') {
  showDashboard();
}

document.getElementById('loginBtn').addEventListener('click', () => {
  const pass = document.getElementById('adminPass').value;
  if (pass === ADMIN_PASSWORD) {
    sessionStorage.setItem('anora_admin', 'true');
    showDashboard();
  } else {
    document.getElementById('loginError').style.display = 'block';
  }
});

document.getElementById('adminPass').addEventListener('keydown', e => {
  if (e.key === 'Enter') document.getElementById('loginBtn').click();
});

document.getElementById('logoutBtn').addEventListener('click', () => {
  sessionStorage.removeItem('anora_admin');
  adminDashboard.style.display = 'none';
  adminLogin.style.display = 'flex';
});

function showDashboard() {
  adminLogin.style.display = 'none';
  adminDashboard.style.display = 'grid';
  loadOrders();
}

/* ── Orders Data ── */
let allOrders = [];

async function loadOrders() {
  try {
    const q = query(collection(db, 'orders'), orderBy('createdAt', 'desc'));
    const snapshot = await getDocs(q);
    allOrders = snapshot.docs.map(d => ({ _docId: d.id, ...d.data() }));
    renderOrders(allOrders);
    renderStats(allOrders);
  } catch (err) {
    console.error('[Admin] Error loading orders:', err);
    document.getElementById('ordersTableBody').innerHTML =
      `<tr><td colspan="8" class="admin-loading">Error loading orders. Check Firebase config.</td></tr>`;
  }
}

/* ── Stats ── */
function renderStats(orders) {
  document.getElementById('adminOrderCount').textContent = `${orders.length} order${orders.length !== 1 ? 's' : ''}`;
  document.getElementById('statTotal').textContent   = orders.length;
  document.getElementById('statPending').textContent  = orders.filter(o => o.orderStatus === 'Payment Verification Pending').length;
  document.getElementById('statApproved').textContent = orders.filter(o => o.orderStatus === 'Payment Approved').length;

  const revenue = orders
    .filter(o => ['Payment Approved','Processing','Shipped','Delivered'].includes(o.orderStatus))
    .reduce((s, o) => s + (o.totalAmount || 0), 0);
  document.getElementById('statRevenue').textContent = `₹${revenue.toLocaleString('en-IN')}`;
}

/* ── Render Table ── */
function renderOrders(orders) {
  const tbody = document.getElementById('ordersTableBody');
  if (orders.length === 0) {
    tbody.innerHTML = `<tr><td colspan="8" class="admin-no-results">No orders found.</td></tr>`;
    return;
  }

  tbody.innerHTML = orders.map(order => {
    const date = order.createdAt?.toDate
      ? order.createdAt.toDate().toLocaleDateString('en-IN', { day:'2-digit', month:'short', year:'numeric' })
      : '—';

    const items = (order.products || []).map(p => `${p.name} ×${p.qty}`).join(', ');
    const statusClass = statusCSSClass(order.orderStatus);

    return `
      <tr data-doc="${order._docId}">
        <td><strong style="color:var(--gold);font-size:0.75rem">${esc(order.orderId || '—')}</strong></td>
        <td style="white-space:nowrap;font-size:0.75rem">${date}</td>
        <td>
          <div style="font-size:0.82rem;color:rgba(229,211,179,0.85)">${esc(order.customerName || '—')}</div>
          <div style="font-size:0.68rem;color:rgba(229,211,179,0.35)">${esc(order.email || '')}</div>
        </td>
        <td style="font-size:0.75rem">${esc(order.phone || '—')}</td>
        <td style="font-size:0.72rem;max-width:180px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap" title="${esc(items)}">${esc(items)}</td>
        <td style="color:var(--gold);font-size:0.85rem;white-space:nowrap">₹${(order.totalAmount || 0).toLocaleString('en-IN')}</td>
        <td><span class="status-badge ${statusClass}">${esc(order.orderStatus || '—')}</span></td>
        <td>
          <button class="admin-btn view-btn" data-doc="${order._docId}">View</button>
        </td>
      </tr>
    `;
  }).join('');

  // Bind view buttons
  tbody.querySelectorAll('.view-btn').forEach(btn => {
    btn.addEventListener('click', () => {
      const order = allOrders.find(o => o._docId === btn.dataset.doc);
      if (order) openOrderModal(order);
    });
  });
}

function statusCSSClass(status) {
  const map = {
    'Payment Verification Pending': 'status-pending',
    'Payment Approved':             'status-approved',
    'Payment Rejected':             'status-rejected',
    'Processing':                   'status-processing',
    'Shipped':                      'status-shipped',
    'Delivered':                    'status-delivered',
  };
  return map[status] || 'status-pending';
}

/* ── Search & Filter ── */
document.getElementById('adminSearch').addEventListener('input', applyFilters);
document.getElementById('statusFilter').addEventListener('change', applyFilters);

function applyFilters() {
  const q      = document.getElementById('adminSearch').value.toLowerCase().trim();
  const status = document.getElementById('statusFilter').value;

  const filtered = allOrders.filter(o => {
    const matchQ = !q ||
      (o.orderId || '').toLowerCase().includes(q) ||
      (o.customerName || '').toLowerCase().includes(q) ||
      (o.phone || '').includes(q);
    const matchStatus = !status || o.orderStatus === status;
    return matchQ && matchStatus;
  });

  renderOrders(filtered);
}

/* ── Order Detail Modal ── */
const modalBackdrop = document.getElementById('adminModalBackdrop');
const modalBody     = document.getElementById('adminModalBody');

document.getElementById('adminModalClose').addEventListener('click', closeModal);
modalBackdrop.addEventListener('click', e => { if (e.target === modalBackdrop) closeModal(); });

document.addEventListener('keydown', e => { if (e.key === 'Escape') closeModal(); });

function openOrderModal(order) {
  document.getElementById('modalTitle').textContent = order.orderId || 'Order Details';

  const date = order.createdAt?.toDate
    ? order.createdAt.toDate().toLocaleString('en-IN')
    : '—';

  const itemsHTML = (order.products || []).map(p => `
    <div class="modal-row">
      <span class="modal-label">${esc(p.name)}</span>
      <span class="modal-value">${esc(p.size)} · Qty ${p.qty} · ₹${(p.price * p.qty).toLocaleString('en-IN')}</span>
    </div>
  `).join('');

  const statusClass = statusCSSClass(order.orderStatus);

  modalBody.innerHTML = `
    <!-- Customer -->
    <div class="modal-section">
      <p class="modal-section-title">Customer Details</p>
      <div class="modal-row"><span class="modal-label">Name</span><span class="modal-value">${esc(order.customerName)}</span></div>
      <div class="modal-row"><span class="modal-label">Phone</span><span class="modal-value">${esc(order.phone || '—')}</span></div>
      <div class="modal-row"><span class="modal-label">Email</span><span class="modal-value">${esc(order.email || '—')}</span></div>
      <div class="modal-row"><span class="modal-label">Address</span><span class="modal-value">${esc(order.address || '—')}</span></div>
      <div class="modal-row"><span class="modal-label">Order Date</span><span class="modal-value">${date}</span></div>
    </div>

    <!-- Items -->
    <div class="modal-section">
      <p class="modal-section-title">Order Items</p>
      ${itemsHTML}
      <div class="modal-row" style="border-top:1px solid rgba(200,164,106,0.1);padding-top:10px;margin-top:4px">
        <span class="modal-label" style="color:var(--gold)">Total</span>
        <span class="modal-value" style="color:var(--gold);font-size:1rem">₹${(order.totalAmount || 0).toLocaleString('en-IN')}</span>
      </div>
    </div>

    <!-- Screenshot -->
    <div class="modal-section">
      <p class="modal-section-title">Payment Screenshot</p>
      ${order.paymentScreenshot
        ? `<a href="${order.paymentScreenshot}" target="_blank" rel="noopener">
             <img src="${order.paymentScreenshot}" class="modal-screenshot" alt="Payment screenshot" />
           </a>`
        : `<p style="font-size:0.8rem;color:rgba(229,211,179,0.35)">No screenshot available.</p>`}
    </div>

    <!-- Status -->
    <div class="modal-section">
      <p class="modal-section-title">Order Status</p>
      <div style="margin-bottom:12px">
        Current: <span class="status-badge ${statusClass}">${esc(order.orderStatus || '—')}</span>
      </div>
      <div class="modal-status-change">
        <select class="modal-status-select" id="newStatus">
          <option value="Payment Verification Pending" ${order.orderStatus === 'Payment Verification Pending' ? 'selected' : ''}>Payment Verification Pending</option>
          <option value="Payment Approved"   ${order.orderStatus === 'Payment Approved'   ? 'selected' : ''}>Payment Approved</option>
          <option value="Payment Rejected"   ${order.orderStatus === 'Payment Rejected'   ? 'selected' : ''}>Payment Rejected</option>
          <option value="Processing"         ${order.orderStatus === 'Processing'         ? 'selected' : ''}>Processing</option>
          <option value="Shipped"            ${order.orderStatus === 'Shipped'            ? 'selected' : ''}>Shipped</option>
          <option value="Delivered"          ${order.orderStatus === 'Delivered'          ? 'selected' : ''}>Delivered</option>
        </select>
        <button class="modal-update-btn" id="updateStatusBtn">Update</button>
      </div>
    </div>
  `;

  document.getElementById('updateStatusBtn').addEventListener('click', async () => {
    const newStatus = document.getElementById('newStatus').value;
    const btn = document.getElementById('updateStatusBtn');
    btn.textContent = 'Saving…';
    btn.disabled = true;

    try {
      await updateDoc(doc(db, 'orders', order._docId), { orderStatus: newStatus });
      // Update local cache
      order.orderStatus = newStatus;
      const idx = allOrders.findIndex(o => o._docId === order._docId);
      if (idx !== -1) allOrders[idx].orderStatus = newStatus;
      renderOrders(allOrders);
      renderStats(allOrders);
      btn.textContent = 'Updated ✓';
      setTimeout(() => { btn.textContent = 'Update'; btn.disabled = false; }, 1500);
    } catch (err) {
      console.error('[Admin] Update failed:', err);
      btn.textContent = 'Failed';
      btn.disabled = false;
    }
  });

  modalBackdrop.style.display = 'flex';
}

function closeModal() {
  modalBackdrop.style.display = 'none';
}

/* ── Export CSV ── */
document.getElementById('exportBtn').addEventListener('click', () => {
  if (allOrders.length === 0) return;

  const headers = ['Order ID','Date','Customer','Phone','Email','Address','Items','Total','Status'];
  const rows = allOrders.map(o => {
    const date = o.createdAt?.toDate ? o.createdAt.toDate().toLocaleDateString('en-IN') : '';
    const items = (o.products || []).map(p => `${p.name} x${p.qty}`).join(' | ');
    return [
      o.orderId || '',
      date,
      o.customerName || '',
      o.phone || '',
      o.email || '',
      `"${(o.address || '').replace(/"/g,'""')}"`,
      `"${items.replace(/"/g,'""')}"`,
      o.totalAmount || 0,
      o.orderStatus || '',
    ];
  });

  const csv = [headers, ...rows].map(r => r.join(',')).join('\n');
  const blob = new Blob([csv], { type: 'text/csv' });
  const url  = URL.createObjectURL(blob);
  const a    = document.createElement('a');
  a.href     = url;
  a.download = `anora-orders-${new Date().toISOString().slice(0,10)}.csv`;
  a.click();
  URL.revokeObjectURL(url);
});

/* ── Helper ── */
function esc(s) {
  return String(s || '')
    .replace(/&/g,'&amp;')
    .replace(/</g,'&lt;')
    .replace(/>/g,'&gt;')
    .replace(/"/g,'&quot;');
}
