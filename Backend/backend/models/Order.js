const mongoose = require("mongoose");

const OrderSchema = new mongoose.Schema({

  orderId: {
    type: String,
    required: true
  },

  amount: {
    type: Number,
    required: true
  },

  md5: {
    type: String
  },

  qr: {
    type: String
  },

  paymentMethod: {
    type: String,
    default: 'khqr'
  },

  paidAt: {
    type: Date
  },

  status: {
    type: String,
    default: "PENDING"
  },

  createdAt: {
    type: Date,
    default: Date.now
  }

}, {
  timestamps: true
});

module.exports =
mongoose.model("Order", OrderSchema);