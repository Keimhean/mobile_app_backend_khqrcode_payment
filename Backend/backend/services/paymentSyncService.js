const axios = require('axios');

const Order = require('../models/Order');
const PaymentHistory = require('../models/PaymentHistory');

function isPaidResult(result) {
  if (!result) return false;
  if (typeof result === 'boolean') return result;

  const status = String(
    result.status || result.trackingStatus || result.transactionStatus || ''
  ).toLowerCase();

  if (['paid', 'success', 'completed', 'settled'].includes(status)) {
    return true;
  }

  return Boolean(
    result.acknowledgedDateMs ||
      result.externalRef ||
      result.transactionHash ||
      result.hash
  );
}

function toApiStatus(status) {
  const raw = String(status || '').toUpperCase();
  switch (raw) {
    case 'PAID':
      return 'paid';
    case 'EXPIRED':
      return 'expired';
    case 'FAILED':
      return 'failed';
    case 'CANCELLED':
    case 'CANCELED':
      return 'cancelled';
    default:
      return 'pending';
  }
}

function toDbStatus(status) {
  const raw = String(status || '').toLowerCase();
  switch (raw) {
    case 'paid':
      return 'PAID';
    case 'expired':
      return 'EXPIRED';
    case 'failed':
      return 'FAILED';
    case 'cancelled':
    case 'canceled':
      return 'CANCELLED';
    default:
      return 'PENDING';
  }
}

async function upsertPaymentHistory(order, { status, result }) {
  if (!order || !order.md5) return null;

  const dbStatus = toDbStatus(status);
  const paidAt = dbStatus === 'PAID' ? new Date() : undefined;

  return PaymentHistory.findOneAndUpdate(
    { orderId: order.orderId, md5: order.md5 },
    {
      $set: {
        orderRef: order._id,
        amount: order.amount,
        status: dbStatus,
        rawResult: result,
        ...(paidAt ? { paidAt } : {}),
      },
      $setOnInsert: {
        provider: 'KHQR',
      },
    },
    { upsert: true, new: true }
  );
}

async function createPendingPaymentHistory(order) {
  return upsertPaymentHistory(order, { status: 'pending', result: null });
}

async function markOrderStatus(order, apiStatus, result) {
  const dbStatus = toDbStatus(apiStatus);
  if (String(order.status || '').toUpperCase() !== dbStatus) {
    order.status = dbStatus;
    if (dbStatus === 'PAID' && !order.paidAt) {
      order.paidAt = new Date();
    }
    await order.save();
  }
  await upsertPaymentHistory(order, { status: apiStatus, result });
}

async function syncOrderPaymentStatus(order, pythonUrl) {
  const response = await axios.get(`${pythonUrl}/get_payment`, {
    params: { md5: order.md5 },
  });
  const result = response.data?.result ?? response.data;
  const paid = isPaidResult(result);
  const apiStatus = paid ? 'paid' : toApiStatus(order.status);

  await markOrderStatus(order, apiStatus, result);

  return {
    status: apiStatus,
    paid,
    result,
  };
}

async function getPendingOrders(limit = 50) {
  return Order.find({ status: 'PENDING', md5: { $nin: [null, ''] } })
    .sort({ createdAt: 1 })
    .limit(limit);
}

module.exports = {
  isPaidResult,
  toApiStatus,
  toDbStatus,
  createPendingPaymentHistory,
  upsertPaymentHistory,
  markOrderStatus,
  syncOrderPaymentStatus,
  getPendingOrders,
};
