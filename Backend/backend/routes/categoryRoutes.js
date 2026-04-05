const express = require('express');

const router = express.Router();

const categories = [
  { id: 'c1', name: 'Fashion' },
  { id: 'c2', name: 'Accessories' },
  { id: 'c3', name: 'Shoes' },
  { id: 'c4', name: 'Beauty' },
];

router.get('/', async (_req, res) => {
  return res.json({ categories });
});

module.exports = router;
