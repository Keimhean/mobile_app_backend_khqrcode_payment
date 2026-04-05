const {
  getPendingOrders,
  syncOrderPaymentStatus,
} = require('./paymentSyncService');

let timer = null;

function startAutoPaymentChecker({
  pythonUrl,
  intervalMs = Number(process.env.PAYMENT_CHECK_INTERVAL_MS || 15000),
  batchSize = Number(process.env.PAYMENT_CHECK_BATCH_SIZE || 25),
} = {}) {
  if (timer) return;
  if (!pythonUrl) return;

  timer = setInterval(async () => {
    try {
      const pendingOrders = await getPendingOrders(batchSize);
      for (const order of pendingOrders) {
        try {
          await syncOrderPaymentStatus(order, pythonUrl);
        } catch (_) {
          // Keep checker resilient; individual failures are retried next cycle.
        }
      }
    } catch (_) {
      // Swallow checker-level errors to keep process alive.
    }
  }, intervalMs);
}

module.exports = {
  startAutoPaymentChecker,
};
