const mongoose = require('mongoose');

const PaymentHistorySchema = new mongoose.Schema(
  {
    orderRef: { type: mongoose.Schema.Types.ObjectId, ref: 'Order' },
    orderId: { type: String, required: true },
    md5: { type: String, required: true, index: true },
    amount: { type: Number, required: true },
    status: {
      type: String,
      enum: ['PENDING', 'PAID', 'EXPIRED', 'FAILED', 'CANCELLED'],
      default: 'PENDING',
    },
    provider: { type: String, default: 'KHQR' },
    rawResult: { type: mongoose.Schema.Types.Mixed },
    paidAt: { type: Date },
  },
  {
    timestamps: true,
  }
);

PaymentHistorySchema.index({ orderId: 1, md5: 1 }, { unique: true });

module.exports = mongoose.model('PaymentHistory', PaymentHistorySchema);
