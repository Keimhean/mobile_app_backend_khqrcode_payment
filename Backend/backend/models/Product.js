const mongoose = require("mongoose");

const ProductSchema =
new mongoose.Schema({

  sku: {
    type: String
  },

  name: {
    type: String,
    required: true
  },

  price: {
    type: Number,
    required: true
  },

  description: {
    type: String
  },

  image: {
    type: String
  },

  categoryId: {
    type: String,
    enum: ['c1', 'c2', 'c3', 'c4'],
    default: 'c1'
  },

  stock: {
    type: Number,
    default: 0
  },

  createdAt: {
    type: Date,
    default: Date.now
  }

});

module.exports =
mongoose.model(
  "Product",
  ProductSchema
);