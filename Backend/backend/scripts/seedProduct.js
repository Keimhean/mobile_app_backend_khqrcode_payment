require('dotenv').config();
const mongoose = require('mongoose');

const uri = process.env.MONGO_URI || 'mongodb://localhost:27017/backend_dev';
const dbName = process.env.MONGO_DB_NAME || undefined;
const productsCollection = process.env.PRODUCTS_COLLECTION || 'products';

const connect = async () => {
  await mongoose.connect(uri, {
    useNewUrlParser: true,
    useUnifiedTopology: true,
    dbName: dbName,
  });
};

function inferCategoryId(name) {
  const value = String(name || '').toLowerCase();
  if (/(sneaker|shoe|sandals|sandal|slip-on)/.test(value)) return 'c3';
  if (/(bag|tote|cap|hat|watch|belt|scarf)/.test(value)) return 'c2';
  if (/(serum|beauty|cream|lotion|lip|mask|skin)/.test(value)) return 'c4';
  return 'c1';
}

const categoryOverrides = {
  'KS-CP-031': 'c4',
  'KS-SC-036': 'c4',
};

const products = [
  {
    sku: 'KS-TS-001',
    name: 'Classic Cotton Tee - Black',
    description: 'Soft cotton t-shirt for everyday wear.',
    price: 12.99,
    image: 'https://picsum.photos/seed/ks-ts-001/640/640',
    stock: 120,
  },
  {
    sku: 'KS-TS-002',
    name: 'Classic Cotton Tee - White',
    description: 'Breathable and lightweight cotton t-shirt.',
    price: 12.99,
    image: 'https://picsum.photos/seed/ks-ts-002/640/640',
    stock: 110,
  },
  {
    sku: 'KS-TS-003',
    name: 'Oversized Street Tee',
    description: 'Relaxed fit oversized t-shirt.',
    price: 15.5,
    image: 'https://picsum.photos/seed/ks-ts-003/640/640',
    stock: 90,
  },
  {
    sku: 'KS-SH-004',
    name: 'Slim Denim Shirt',
    description: 'Modern slim-fit denim shirt.',
    price: 24.0,
    image: 'https://picsum.photos/seed/ks-sh-004/640/640',
    stock: 60,
  },
  {
    sku: 'KS-SH-005',
    name: 'Linen Shirt - Beige',
    description: 'Light linen shirt perfect for warm weather.',
    price: 26.5,
    image: 'https://picsum.photos/seed/ks-sh-005/640/640',
    stock: 70,
  },
  {
    sku: 'KS-SH-006',
    name: 'Oxford Shirt - Blue',
    description: 'Timeless oxford shirt for casual and formal use.',
    price: 28.0,
    image: 'https://picsum.photos/seed/ks-sh-006/640/640',
    stock: 80,
  },
  {
    sku: 'KS-PN-007',
    name: 'Chino Pants - Khaki',
    description: 'Comfort fit chino pants.',
    price: 29.99,
    image: 'https://picsum.photos/seed/ks-pn-007/640/640',
    stock: 95,
  },
  {
    sku: 'KS-PN-008',
    name: 'Chino Pants - Navy',
    description: 'Stretch chino pants with tapered leg.',
    price: 29.99,
    image: 'https://picsum.photos/seed/ks-pn-008/640/640',
    stock: 85,
  },
  {
    sku: 'KS-PN-009',
    name: 'Cargo Pants - Olive',
    description: 'Functional cargo pants with side pockets.',
    price: 34.0,
    image: 'https://picsum.photos/seed/ks-pn-009/640/640',
    stock: 75,
  },
  {
    sku: 'KS-JN-010',
    name: 'Skinny Jeans - Dark Wash',
    description: 'Stretch skinny jeans in dark wash.',
    price: 31.5,
    image: 'https://picsum.photos/seed/ks-jn-010/640/640',
    stock: 100,
  },
  {
    sku: 'KS-JN-011',
    name: 'Straight Jeans - Mid Wash',
    description: 'Classic straight-leg denim jeans.',
    price: 32.0,
    image: 'https://picsum.photos/seed/ks-jn-011/640/640',
    stock: 88,
  },
  {
    sku: 'KS-JK-012',
    name: 'Bomber Jacket - Black',
    description: 'Lightweight bomber jacket.',
    price: 45.0,
    image: 'https://picsum.photos/seed/ks-jk-012/640/640',
    stock: 50,
  },
  {
    sku: 'KS-JK-013',
    name: 'Denim Jacket - Blue',
    description: 'Washed denim jacket with chest pockets.',
    price: 49.99,
    image: 'https://picsum.photos/seed/ks-jk-013/640/640',
    stock: 44,
  },
  {
    sku: 'KS-JK-014',
    name: 'Windbreaker - Gray',
    description: 'Packable windbreaker for daily commute.',
    price: 39.5,
    image: 'https://picsum.photos/seed/ks-jk-014/640/640',
    stock: 55,
  },
  {
    sku: 'KS-HO-015',
    name: 'Pullover Hoodie - Charcoal',
    description: 'Warm fleece hoodie with kangaroo pocket.',
    price: 36.0,
    image: 'https://picsum.photos/seed/ks-ho-015/640/640',
    stock: 92,
  },
  {
    sku: 'KS-HO-016',
    name: 'Zip Hoodie - Navy',
    description: 'Comfortable zip-up hoodie.',
    price: 37.5,
    image: 'https://picsum.photos/seed/ks-ho-016/640/640',
    stock: 78,
  },
  {
    sku: 'KS-SW-017',
    name: 'Crewneck Sweatshirt - Brown',
    description: 'Everyday crewneck sweatshirt.',
    price: 30.0,
    image: 'https://picsum.photos/seed/ks-sw-017/640/640',
    stock: 65,
  },
  {
    sku: 'KS-SW-018',
    name: 'Crewneck Sweatshirt - Green',
    description: 'Soft brushed cotton sweatshirt.',
    price: 30.0,
    image: 'https://picsum.photos/seed/ks-sw-018/640/640',
    stock: 62,
  },
  {
    sku: 'KS-SR-019',
    name: 'Running Shorts - Black',
    description: 'Quick-dry running shorts.',
    price: 18.0,
    image: 'https://picsum.photos/seed/ks-sr-019/640/640',
    stock: 130,
  },
  {
    sku: 'KS-SR-020',
    name: 'Training Shorts - Gray',
    description: 'Flexible shorts for workouts.',
    price: 19.5,
    image: 'https://picsum.photos/seed/ks-sr-020/640/640',
    stock: 115,
  },
  {
    sku: 'KS-DR-021',
    name: 'Casual Dress - Floral',
    description: 'Light floral dress for day outings.',
    price: 33.0,
    image: 'https://picsum.photos/seed/ks-dr-021/640/640',
    stock: 58,
  },
  {
    sku: 'KS-DR-022',
    name: 'Bodycon Dress - Red',
    description: 'Elegant bodycon dress.',
    price: 38.5,
    image: 'https://picsum.photos/seed/ks-dr-022/640/640',
    stock: 42,
  },
  {
    sku: 'KS-SK-023',
    name: 'Midi Skirt - Cream',
    description: 'Pleated midi skirt with flowy fit.',
    price: 27.0,
    image: 'https://picsum.photos/seed/ks-sk-023/640/640',
    stock: 57,
  },
  {
    sku: 'KS-SK-024',
    name: 'Mini Skirt - Black',
    description: 'Classic mini skirt style.',
    price: 24.5,
    image: 'https://picsum.photos/seed/ks-sk-024/640/640',
    stock: 64,
  },
  {
    sku: 'KS-BG-025',
    name: 'Canvas Tote Bag',
    description: 'Durable tote bag for everyday use.',
    price: 14.0,
    image: 'https://picsum.photos/seed/ks-bg-025/640/640',
    stock: 150,
  },
  {
    sku: 'KS-BG-026',
    name: 'Crossbody Bag - Tan',
    description: 'Minimal crossbody bag.',
    price: 22.0,
    image: 'https://picsum.photos/seed/ks-bg-026/640/640',
    stock: 73,
  },
  {
    sku: 'KS-SH-027',
    name: 'Sneakers - White',
    description: 'Clean low-top sneakers.',
    price: 42.0,
    image: 'https://picsum.photos/seed/ks-sh-027/640/640',
    stock: 90,
  },
  {
    sku: 'KS-SH-028',
    name: 'Slip-On Shoes - Gray',
    description: 'Lightweight slip-on shoes.',
    price: 35.5,
    image: 'https://picsum.photos/seed/ks-sh-028/640/640',
    stock: 68,
  },
  {
    sku: 'KS-SD-029',
    name: 'Flat Sandals - Nude',
    description: 'Simple flat sandals.',
    price: 20.0,
    image: 'https://picsum.photos/seed/ks-sd-029/640/640',
    stock: 84,
  },
  {
    sku: 'KS-CP-030',
    name: 'Baseball Cap - Black',
    description: 'Adjustable cotton baseball cap.',
    price: 11.0,
    image: 'https://picsum.photos/seed/ks-cp-030/640/640',
    stock: 140,
  },
  {
    sku: 'KS-CP-031',
    name: 'Bucket Hat - Beige',
    description: 'Summer bucket hat.',
    price: 13.5,
    image: 'https://picsum.photos/seed/ks-cp-031/640/640',
    stock: 96,
  },
  {
    sku: 'KS-WT-032',
    name: 'Digital Sport Watch',
    description: 'Water-resistant digital sport watch.',
    price: 55.0,
    image: 'https://picsum.photos/seed/ks-wt-032/640/640',
    stock: 34,
  },
  {
    sku: 'KS-WT-033',
    name: 'Analog Minimal Watch',
    description: 'Minimal analog watch with leather strap.',
    price: 58.0,
    image: 'https://picsum.photos/seed/ks-wt-033/640/640',
    stock: 29,
  },
  {
    sku: 'KS-BT-034',
    name: 'Leather Belt - Brown',
    description: 'Genuine leather belt.',
    price: 16.5,
    image: 'https://picsum.photos/seed/ks-bt-034/640/640',
    stock: 88,
  },
  {
    sku: 'KS-BT-035',
    name: 'Canvas Belt - Navy',
    description: 'Casual canvas belt.',
    price: 12.0,
    image: 'https://picsum.photos/seed/ks-bt-035/640/640',
    stock: 97,
  },
  {
    sku: 'KS-SC-036',
    name: 'Cotton Scarf - Gray',
    description: 'Soft cotton scarf for all seasons.',
    price: 14.5,
    image: 'https://picsum.photos/seed/ks-sc-036/640/640',
    stock: 76,
  },
];

(async () => {
  try {
    await connect();
    console.log('Connected to MongoDB');

    const Product = mongoose.connection.collection(productsCollection);

    const ops = products.map((item) => ({
      updateOne: {
        filter: { sku: item.sku },
        update: {
          $set: {
            name: item.name,
            description: item.description,
            price: item.price,
            image: item.image,
            categoryId: categoryOverrides[item.sku] || inferCategoryId(item.name),
            stock: item.stock,
          },
          $setOnInsert: {
            sku: item.sku,
            createdAt: new Date(),
          },
        },
        upsert: true,
      },
    }));

    const res = await Product.bulkWrite(ops, { ordered: false });
    console.log('Seed complete');
    console.log('Matched:', res.matchedCount);
    console.log('Modified:', res.modifiedCount);
    console.log('Upserted:', res.upsertedCount);
    console.log('Total seed set:', products.length);

    process.exit(0);
  } catch (err) {
    console.error('Failed to insert product:', err);
    process.exit(2);
  }
})();
