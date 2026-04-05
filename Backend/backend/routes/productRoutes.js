const express = require('express');
const mongoose = require('mongoose');
const Product = require('../models/Product');
const { adminMiddleware } = require('../middleware/authMiddleware');

const router = express.Router();
const collectionName = process.env.PRODUCTS_COLLECTION || 'products';
const ratingsCollectionName = process.env.PRODUCT_RATINGS_COLLECTION || 'product_ratings';

function roundToOne(value) {
  return Math.round((Number(value) + Number.EPSILON) * 10) / 10;
}

async function ensureSku(inputSku) {
  const candidate = String(inputSku || '').trim().toUpperCase();
  if (candidate) return candidate;

  for (let i = 0; i < 10; i++) {
    const generated = `SKU-${Date.now().toString().slice(-8)}-${Math.floor(Math.random() * 900 + 100)}`;
    const exists = await Product.findOne({ sku: generated }).lean();
    if (!exists) return generated;
  }

  return `SKU-${Date.now()}-${Math.floor(Math.random() * 100000)}`;
}

//  Get All Products (supports pagination)
router.get('/', async (req, res) => {
  try {
    const page = parseInt(req.query.page || '1', 10);
    const limit = parseInt(req.query.limit || '20', 10);
    const skip = (page - 1) * limit;
    const categoryId = (req.query.categoryId || '').toString();
    const query = ['c1', 'c2', 'c3', 'c4'].includes(categoryId)
      ? { categoryId }
      : {};

    const [data, total] = await Promise.all([
      Product.aggregate([
        { $match: query },
        { $skip: skip },
        { $limit: limit },
        {
          $lookup: {
            from: ratingsCollectionName,
            localField: 'sku',
            foreignField: 'sku',
            as: 'ratingDocs',
          },
        },
        {
          $addFields: {
            rating: {
              $round: [{ $ifNull: [{ $avg: '$ratingDocs.rating' }, 0] }, 1],
            },
            ratingCount: { $size: '$ratingDocs' },
          },
        },
        { $project: { ratingDocs: 0 } },
      ]),
      Product.countDocuments(query),
    ]);

    return res.json({ products: data, data, total, page, limit });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to list products', error: err.message });
  }
});

// Get product by ID or SKU
router.get('/:id', async (req, res) => {
  try {
    const id = req.params.id;
    let doc = null;

    // try ObjectId first
    if (mongoose.Types.ObjectId.isValid(id)) {
      doc = await Product.findById(id).lean();
    }

    // fallback to sku lookup
    if (!doc) doc = await Product.findOne({ sku: id }).lean();

    if (!doc) return res.status(404).json({ message: 'Product not found' });

    const [ratingRow] = await mongoose.connection.db
      .collection(ratingsCollectionName)
      .aggregate([
        { $match: { sku: doc.sku } },
        {
          $group: {
            _id: '$sku',
            avgRating: { $avg: '$rating' },
            ratingCount: { $sum: 1 },
          },
        },
      ])
      .toArray();

    return res.json({
      ...doc,
      rating: roundToOne(ratingRow?.avgRating || 0),
      ratingCount: ratingRow?.ratingCount || 0,
    });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to get product', error: err.message });
  }
});

// ➕ Create Product (Admin)
router.post('/', adminMiddleware, async (req, res) => {
  try {
    const { sku, name, price, description, image, stock, categoryId = 'c1' } = req.body;
    const safeSku = await ensureSku(sku);
    const product = new Product({
      sku: safeSku,
      name,
      price,
      description,
      image,
      stock,
      categoryId,
    });
    await product.save();
    return res.status(201).json(product);
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// ✏️ Update Product (Admin)
router.put('/:id', adminMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    const { sku, name, price, description, image, stock, categoryId } = req.body;

    let product;
    if (mongoose.Types.ObjectId.isValid(id)) {
      product = await Product.findById(id);
    } else {
      product = await Product.findOne({ sku: id });
    }

    if (!product) {
      return res.status(404).json({ message: 'Product not found' });
    }

    // Update fields
    if (sku) product.sku = sku;
    if (name) product.name = name;
    if (price !== undefined) product.price = price;
    if (description) product.description = description;
    if (image) product.image = image;
    if (stock !== undefined) product.stock = stock;
    if (categoryId) product.categoryId = categoryId;

    await product.save();
    return res.json(product);
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// 🗑️ Delete Product (Admin)
router.delete('/:id', adminMiddleware, async (req, res) => {
  try {
    const { id } = req.params;

    let product;
    if (mongoose.Types.ObjectId.isValid(id)) {
      product = await Product.findByIdAndDelete(id);
    } else {
      product = await Product.findOneAndDelete({ sku: id });
    }

    if (!product) {
      return res.status(404).json({ message: 'Product not found' });
    }

    return res.json({ message: 'Product deleted successfully', product });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

module.exports = router;