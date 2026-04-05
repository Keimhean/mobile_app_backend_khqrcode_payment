const express = require('express');
const mongoose = require('mongoose');
const { adminMiddleware } = require('../middleware/authMiddleware');

const router = express.Router();
const collectionName = 'banners';

function mapBanner(b) {
  return {
    id: b._id?.toString(),
    code: b.code || '',
    title: b.title || 'Weekend Drop',
    subtitle: b.subtitle || b.description || 'Up to 35% off selected essentials.',
    imageUrl: b.imageUrl || '',
    actionType: b.actionType || '',
    actionValue: b.actionValue || '',
    isActive: b.isActive !== false,
    sortOrder: b.sortOrder || 0,
  };
}

async function readActiveBanners() {
  const items = await mongoose.connection.db
    .collection(collectionName)
    .find({ isActive: { $ne: false } })
    .sort({ sortOrder: 1, createdAt: -1 })
    .toArray();
  return items.map(mapBanner);
}

async function emitBanners(io) {
  if (!io) return;
  const banners = await readActiveBanners();
  io.emit('banners:update', { banners });
}

router.get('/', async (_req, res) => {
  try {
    const banners = await readActiveBanners();

    return res.json({ banners });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to load banners', error: err.message });
  }
});

router.post('/', adminMiddleware, async (req, res) => {
  try {
    const {
      code,
      title,
      subtitle,
      imageUrl,
      actionType,
      actionValue,
      isActive = true,
      sortOrder = 0,
    } = req.body || {};

    const doc = {
      code: code || `BANNER-${Date.now()}`,
      title: title || 'Weekend Drop',
      subtitle: subtitle || 'Up to 35% off selected essentials.',
      imageUrl: imageUrl || '',
      actionType: actionType || '',
      actionValue: actionValue || '',
      isActive: !!isActive,
      sortOrder: Number(sortOrder) || 0,
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    const result = await mongoose.connection.db.collection(collectionName).insertOne(doc);
    const inserted = { _id: result.insertedId, ...doc };
    await emitBanners(req.app.get('io'));
    return res.status(201).json({ banner: mapBanner(inserted) });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to create banner', error: err.message });
  }
});

router.put('/:id', adminMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    if (!mongoose.Types.ObjectId.isValid(id)) {
      return res.status(400).json({ message: 'Invalid banner id' });
    }

    const payload = req.body || {};
    const update = {
      ...payload,
      updatedAt: new Date(),
    };
    delete update._id;

    await mongoose.connection.db.collection(collectionName).updateOne(
      { _id: new mongoose.Types.ObjectId(id) },
      { $set: update },
    );

    const row = await mongoose.connection.db.collection(collectionName).findOne({
      _id: new mongoose.Types.ObjectId(id),
    });
    await emitBanners(req.app.get('io'));
    return res.json({ banner: row ? mapBanner(row) : null });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to update banner', error: err.message });
  }
});

router.delete('/:id', adminMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    if (!mongoose.Types.ObjectId.isValid(id)) {
      return res.status(400).json({ message: 'Invalid banner id' });
    }

    await mongoose.connection.db.collection(collectionName).deleteOne({
      _id: new mongoose.Types.ObjectId(id),
    });
    await emitBanners(req.app.get('io'));
    return res.json({ success: true });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to delete banner', error: err.message });
  }
});

module.exports = router;
