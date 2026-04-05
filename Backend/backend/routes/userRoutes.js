const express = require('express');
const fs = require('fs');
const mongoose = require('mongoose');
const path = require('path');
const multer = require('multer');
const auth = require('../middleware/auth');
const User = require('../models/User');

const router = express.Router();
const uploadDir = path.join(__dirname, '..', 'uploads', 'profiles');
fs.mkdirSync(uploadDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadDir),
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase() || '.jpg';
    cb(null, `profile_${req.userId}_${Date.now()}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 },
});

function toProfilePayload(user, profileDoc, addresses) {
  return {
    id: user._id.toString(),
    name: user.name,
    email: user.email,
    isAdmin: user.role === 'admin',
    phone: profileDoc?.phone || '',
    photoUrl: profileDoc?.avatarUrl || '',
    addresses: (addresses || []).map((a) => ({
      id: a._id?.toString() || a.id?.toString() || '',
      label: a.label || 'Home',
      receiver: a.receiverName || '',
      phone: a.phone || '',
      fullAddress: [a.line1, a.line2, a.city, a.province, a.country]
        .filter(Boolean)
        .join(', '),
      isDefault: !!a.isDefault,
    })),
  };
}

router.get('/me/profile', auth, async (req, res) => {
  try {
    const [user, settingDocs] = await Promise.all([
      User.findById(req.userId).lean(),
      mongoose.connection.db
        .collection('settings')
        .find({ key: { $in: ['store_name', 'support_phone'] } })
        .toArray(),
    ]);

    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const [effectiveProfile, effectiveAddresses] = await Promise.all([
      mongoose.connection.db
        .collection('user_profiles')
        .findOne({ userEmail: normalizedEmail }),
      mongoose.connection.db
        .collection('user_addresses')
        .find({ userEmail: normalizedEmail })
        .toArray(),
    ]);

    const settings = settingDocs.reduce((acc, item) => {
      acc[item.key] = item.value;
      return acc;
    }, {});

    return res.json({
      profile: toProfilePayload(user, effectiveProfile, effectiveAddresses),
      settings,
    });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to fetch profile', error: err.message });
  }
});

router.put('/me/profile', auth, async (req, res) => {
  try {
    const { name, phone, photoUrl } = req.body || {};

    const user = await User.findById(req.userId);
    if (!user) return res.status(404).json({ message: 'User not found' });

    if (typeof name === 'string' && name.trim().length > 0) {
      user.name = name.trim();
      await user.save();
    }

    const normalizedEmail = String(user.email || '').toLowerCase();
    await mongoose.connection.db.collection('user_profiles').updateOne(
      { userEmail: normalizedEmail },
      {
        $set: {
          userEmail: normalizedEmail,
          firstName: user.name,
          phone: typeof phone === 'string' ? phone : '',
          avatarUrl: typeof photoUrl === 'string' ? photoUrl : '',
          updatedAt: new Date(),
        },
        $setOnInsert: { createdAt: new Date() },
      },
      { upsert: true },
    );

    const [profileDoc, addresses] = await Promise.all([
      mongoose.connection.db.collection('user_profiles').findOne({ userEmail: normalizedEmail }),
      mongoose.connection.db
        .collection('user_addresses')
        .find({ userEmail: normalizedEmail })
        .toArray(),
    ]);

    return res.json({ profile: toProfilePayload(user.toObject(), profileDoc, addresses) });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to update profile', error: err.message });
  }
});

router.post('/me/profile/photo', auth, upload.single('photo'), async (req, res) => {
  try {
    if (!req.file) return res.status(400).json({ message: 'photo file is required' });

    const user = await User.findById(req.userId);
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const photoUrl = `${req.protocol}://${req.get('host')}/uploads/profiles/${req.file.filename}`;

    await mongoose.connection.db.collection('user_profiles').updateOne(
      { userEmail: normalizedEmail },
      {
        $set: {
          userEmail: normalizedEmail,
          firstName: user.name,
          avatarUrl: photoUrl,
          updatedAt: new Date(),
        },
        $setOnInsert: { createdAt: new Date() },
      },
      { upsert: true },
    );

    return res.status(201).json({ photoUrl });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to upload profile photo', error: err.message });
  }
});

router.get('/me/addresses', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const items = await mongoose.connection.db
      .collection('user_addresses')
      .find({ userEmail: normalizedEmail })
      .toArray();

    const addresses = items.map((a) => ({
      id: a._id.toString(),
      label: a.label || 'Home',
      receiver: a.receiverName || '',
      phone: a.phone || '',
      fullAddress: [a.line1, a.line2, a.city, a.province, a.country]
        .filter(Boolean)
        .join(', '),
      isDefault: !!a.isDefault,
    }));

    return res.json({ addresses });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to fetch addresses', error: err.message });
  }
});

router.post('/me/addresses', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const { label, receiver, phone, fullAddress, isDefault = false } = req.body || {};

    if (!label || !receiver || !phone || !fullAddress) {
      return res.status(400).json({ message: 'Missing required fields' });
    }

    const existingCount = await mongoose.connection.db
      .collection('user_addresses')
      .countDocuments({ userEmail: normalizedEmail });
    const shouldDefault = !!isDefault || existingCount === 0;

    if (shouldDefault) {
      await mongoose.connection.db.collection('user_addresses').updateMany(
        { userEmail: normalizedEmail },
        { $set: { isDefault: false } },
      );
    }

    const insert = {
      userEmail: normalizedEmail,
      label,
      receiverName: receiver,
      phone,
      line1: fullAddress,
      city: '',
      province: '',
      country: 'Cambodia',
      isDefault: shouldDefault,
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    const result = await mongoose.connection.db.collection('user_addresses').insertOne(insert);

    return res.status(201).json({
      address: {
        id: result.insertedId.toString(),
        label,
        receiver,
        phone,
        fullAddress,
        isDefault: shouldDefault,
      },
    });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to add address', error: err.message });
  }
});

router.put('/me/addresses/:id', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const { id } = req.params;
    if (!mongoose.Types.ObjectId.isValid(id)) {
      return res.status(400).json({ message: 'Invalid address id' });
    }

    const { label, receiver, phone, fullAddress, isDefault = false } = req.body || {};

    if (isDefault) {
      await mongoose.connection.db.collection('user_addresses').updateMany(
        { userEmail: normalizedEmail },
        { $set: { isDefault: false } },
      );
    }

    await mongoose.connection.db.collection('user_addresses').updateOne(
      { _id: new mongoose.Types.ObjectId(id), userEmail: normalizedEmail },
      {
        $set: {
          label,
          receiverName: receiver,
          phone,
          line1: fullAddress,
          isDefault: !!isDefault,
          updatedAt: new Date(),
        },
      },
    );

    return res.json({ success: true });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to update address', error: err.message });
  }
});

router.delete('/me/addresses/:id', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const { id } = req.params;
    if (!mongoose.Types.ObjectId.isValid(id)) {
      return res.status(400).json({ message: 'Invalid address id' });
    }

    const target = await mongoose.connection.db.collection('user_addresses').findOne({
      _id: new mongoose.Types.ObjectId(id),
      userEmail: normalizedEmail,
    });

    await mongoose.connection.db.collection('user_addresses').deleteOne({
      _id: new mongoose.Types.ObjectId(id),
      userEmail: normalizedEmail,
    });

    if (target?.isDefault) {
      const next = await mongoose.connection.db.collection('user_addresses').findOne(
        { userEmail: normalizedEmail },
        { sort: { createdAt: 1 } },
      );
      if (next?._id) {
        await mongoose.connection.db.collection('user_addresses').updateOne(
          { _id: next._id },
          { $set: { isDefault: true, updatedAt: new Date() } },
        );
      }
    }

    return res.json({ success: true });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to delete address', error: err.message });
  }
});

router.get('/me/wishlist', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const rows = await mongoose.connection.db
      .collection('wishlist')
      .find({ userEmail: normalizedEmail })
      .sort({ addedAt: -1 })
      .toArray();

    const productIds = rows
      .map((r) => r.productId)
      .filter(Boolean)
      .map((v) => (mongoose.Types.ObjectId.isValid(String(v))
        ? new mongoose.Types.ObjectId(String(v))
        : null))
      .filter(Boolean);

    const skus = rows.map((r) => r.sku).filter(Boolean);

    const productQuery = [];
    if (productIds.length > 0) productQuery.push({ _id: { $in: productIds } });
    if (skus.length > 0) productQuery.push({ sku: { $in: skus } });

    const products = productQuery.length > 0
      ? await mongoose.connection.db
          .collection('products')
          .find({ $or: productQuery })
          .toArray()
      : [];

    const productById = new Map(products.map((p) => [p._id.toString(), p]));
    const productBySku = new Map(products.map((p) => [String(p.sku || ''), p]));
    const wishlist = rows
      .map((row) => {
        const product = productById.get(String(row.productId)) || productBySku.get(String(row.sku || ''));
        if (!product) return null;
        return {
          id: row._id.toString(),
          addedAt: row.addedAt,
          product,
        };
      })
      .filter(Boolean);

    return res.json({ wishlist });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to fetch wishlist', error: err.message });
  }
});

router.post('/me/wishlist', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const { productId } = req.body || {};
    if (!productId || !mongoose.Types.ObjectId.isValid(String(productId))) {
      return res.status(400).json({ message: 'Valid productId is required' });
    }

    const normalizedEmail = String(user.email || '').toLowerCase();
    const objectId = new mongoose.Types.ObjectId(String(productId));

    const exists = await mongoose.connection.db.collection('products').findOne({ _id: objectId });
    if (!exists) return res.status(404).json({ message: 'Product not found' });

    await mongoose.connection.db.collection('wishlist').updateOne(
      { userEmail: normalizedEmail, productId: objectId.toString() },
      {
        $set: {
          userEmail: normalizedEmail,
          productId: objectId.toString(),
          sku: exists.sku || null,
          updatedAt: new Date(),
        },
        $setOnInsert: { addedAt: new Date(), createdAt: new Date() },
      },
      { upsert: true },
    );

    return res.status(201).json({ success: true });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to add wishlist item', error: err.message });
  }
});

router.delete('/me/wishlist/:productId', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const { productId } = req.params;
    await mongoose.connection.db.collection('wishlist').deleteOne({
      userEmail: normalizedEmail,
      productId: String(productId),
    });

    return res.json({ success: true });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to remove wishlist item', error: err.message });
  }
});

router.get('/me/notifications', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const items = await mongoose.connection.db
      .collection('notifications')
      .find({ userEmail: normalizedEmail })
      .sort({ createdAt: -1 })
      .toArray();

    const notifications = items.map((n) => ({
      id: n._id.toString(),
      title: n.title || '',
      message: n.message || '',
      type: n.type || 'general',
      isRead: !!n.isRead,
      createdAt: n.createdAt,
    }));
    return res.json({
      notifications,
      unreadCount: notifications.filter((n) => !n.isRead).length,
    });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to fetch notifications', error: err.message });
  }
});

router.patch('/me/notifications/:id/read', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    const { id } = req.params;
    if (!mongoose.Types.ObjectId.isValid(id)) {
      return res.status(400).json({ message: 'Invalid notification id' });
    }

    await mongoose.connection.db.collection('notifications').updateOne(
      { _id: new mongoose.Types.ObjectId(id), userEmail: normalizedEmail },
      { $set: { isRead: true, updatedAt: new Date() } },
    );

    return res.json({ success: true });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to mark notification', error: err.message });
  }
});

router.patch('/me/notifications/read-all', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).lean();
    if (!user) return res.status(404).json({ message: 'User not found' });

    const normalizedEmail = String(user.email || '').toLowerCase();
    await mongoose.connection.db.collection('notifications').updateMany(
      { userEmail: normalizedEmail, isRead: { $ne: true } },
      { $set: { isRead: true, updatedAt: new Date() } },
    );

    return res.json({ success: true });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to mark all notifications', error: err.message });
  }
});

module.exports = router;
