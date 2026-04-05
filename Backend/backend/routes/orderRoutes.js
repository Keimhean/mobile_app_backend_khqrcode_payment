const express = require('express');
const axios = require('axios');
const Order = require('../models/Order');
const auth = require('../middleware/auth');

const router = express.Router();
const PY_SERVICE = process.env.PYTHON_PAYMENT_URL || 'http://localhost:5001';

// Create an order and request a QR from the Python KHQR service
router.post('/', auth, async (req, res) => {
  try {
    const { amount, currency = 'KHR', description } = req.body;
    if (!amount) return res.status(400).json({ message: 'amount is required' });

    const order = await Order.create({ orderId: Date.now().toString(), amount, status: 'PENDING' });

    // Request QR from Python service
    try {
      const resp = await axios.post(`${PY_SERVICE}/create_qr`, { amount, currency, description });
      const { qr, md5 } = resp.data || {};
      order.qr = qr || order.qr;
      order.md5 = md5 || order.md5;
      await order.save();
    } catch (err) {
      // keep order but return warning
      return res.status(201).json({ order, warning: 'Failed to create QR', detail: err.message });
    }

    return res.status(201).json(order);
  } catch (err) {
    return res.status(500).json({ message: 'Server error', error: err.message });
  }
});

// List user's orders
router.get('/', auth, async (req, res) => {
  try {
    const orders = await Order.find();
    return res.json(orders);
  } catch (err) {
    return res.status(500).json({ message: 'Server error' });
  }
});

// Check payment for an order and update status to PAID when confirmed
router.get('/:id/check', auth, async (req, res) => {
  try {
    const order = await Order.findById(req.params.id);
    if (!order) return res.status(404).json({ message: 'Order not found' });
    if (!order.md5) return res.status(400).json({ message: 'Order has no md5 to check' });

    try {
      const resp = await axios.get(`${PY_SERVICE}/get_payment`, { params: { md5: order.md5 } });
      const result = resp.data && resp.data.result ? resp.data.result : resp.data;

      // Determine paid status heuristically
      const paid = result && (result.acknowledgedDateMs || result.trackingStatus || result.externalRef);
      if (paid) {
        order.status = 'PAID';
        await order.save();
      }

      return res.json({ paid: !!paid, result, order });
    } catch (err) {
      return res.status(500).json({ message: 'Payment check failed', detail: err.message });
    }
  } catch (err) {
    return res.status(500).json({ message: 'Server error' });
  }
});

module.exports = router;
