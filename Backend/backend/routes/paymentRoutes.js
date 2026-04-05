const express = require("express");
const axios = require("axios");

const Order = require("../models/Order");
const PaymentHistory = require("../models/PaymentHistory");
const {
  toApiStatus,
  createPendingPaymentHistory,
  markOrderStatus,
  syncOrderPaymentStatus,
} = require("../services/paymentSyncService");

const router = express.Router();

const PYTHON_URL = process.env.PYTHON_PAYMENT_URL || "http://localhost:5001";


// Create Order + QR
router.post("/charge", async (req, res) => {

  try {

    const { amount } = req.body;

    // Call Python
    const response =
    await axios.post(
      `${PYTHON_URL}/create_qr`,
      { amount }
    );

    const { qr, md5 } =
    response.data;

    // Save Order
    const order =
    new Order({

      orderId:
      "ORD" + Date.now(),

      amount,
      qr,
      md5

    });

    await order.save();
    await createPendingPaymentHistory(order);

    res.json(order);

  }
  catch (err) {

    res.status(500).json({
      error: err.message
    });

  }

});


// Create KHQR transaction for Flutter app
router.post("/khqr/create", async (req, res) => {
  try {
    const { orderId, amount } = req.body || {};
    if (!amount) {
      return res.status(400).json({ error: "amount is required" });
    }

    const response = await axios.post(`${PYTHON_URL}/create_qr`, {
      amount,
      bill_number: orderId || `ORD${Date.now()}`,
      terminal_label: "Mobileapp",
      static: false,
    });

    const { qr, md5 } = response.data || {};

    const order = new Order({
      orderId: orderId || `ORD${Date.now()}`,
      amount,
      qr,
      md5,
      status: "PENDING",
    });
    await order.save();
    await createPendingPaymentHistory(order);

    return res.status(201).json({
      id: order._id,
      orderId: order.orderId,
      md5: order.md5,
      qrPayload: order.qr,
      status: "pending",
      expiredAt: new Date(Date.now() + 3 * 60 * 1000).toISOString(),
      createdAt: order.createdAt,
    });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});


// Check KHQR transaction state by md5 for Flutter app
router.get("/khqr/status/md5", async (req, res) => {
  try {
    const md5 = req.query.md5;
    if (!md5) return res.status(400).json({ error: "md5 is required" });

    const order = await Order.findOne({ md5 });
    if (!order) return res.status(404).json({ error: "Order not found" });

    const { status, result } = await syncOrderPaymentStatus(order, PYTHON_URL);

    return res.json({
      status,
      md5: order.md5,
      orderId: order.orderId,
      amount: order.amount,
      result,
      createdAt: order.createdAt,
    });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});


// Mark KHQR transaction as cancelled
router.post("/khqr/cancel", async (req, res) => {
  try {
    const { md5 } = req.body || {};
    if (!md5) return res.status(400).json({ error: "md5 is required" });

    const order = await Order.findOne({ md5 });
    if (!order) return res.status(404).json({ error: "Order not found" });

    await markOrderStatus(order, "cancelled", { reason: "cancelled-by-user" });

    return res.json({
      ok: true,
      md5: order.md5,
      status: "cancelled",
    });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});


// KHQR payment history
router.get("/history", async (req, res) => {
  try {
    const page = Math.max(Number(req.query.page || 1), 1);
    const pageSize = Math.min(Math.max(Number(req.query.pageSize || 10), 1), 100);
    const skip = (page - 1) * pageSize;

    const [items, total] = await Promise.all([
      PaymentHistory.find()
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(pageSize)
        .lean(),
      PaymentHistory.countDocuments(),
    ]);

    const payments = items.map((item) => ({
      _id: item._id,
      orderId: item.orderId,
      reference: item.orderId,
      md5: item.md5,
      amount: item.amount,
      status: toApiStatus(item.status),
      createdAt: item.createdAt,
      paidAt: item.paidAt,
    }));

    return res.json({
      payments,
      page,
      pageSize,
      total,
      totalPages: Math.max(Math.ceil(total / pageSize), 1),
    });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});


// Check Payment
router.get("/check/:id", async (req, res) => {

  try {

    const order =
    await Order.findById(
      req.params.id
    );

    if (!order)
      return res
      .status(404)
      .json({ error: "Order not found" });

    const { status, result } = await syncOrderPaymentStatus(order, PYTHON_URL);

    res.json({
      status,
      result,
      order,
    });

  }
  catch (err) {

    res.status(500).json({
      error: err.message
    });

  }

});

module.exports = router;