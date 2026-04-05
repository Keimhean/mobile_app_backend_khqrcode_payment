require('dotenv').config();
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const uri = process.env.MONGO_URI || 'mongodb://localhost:27017/backend_dev';
const dbName = process.env.MONGO_DB_NAME || undefined;

function nowPlusDays(days) {
  const d = new Date();
  d.setDate(d.getDate() + days);
  return d;
}

async function upsertMany(db, collectionName, docs, uniqueFields) {
  if (!docs.length) return;
  const collection = db.collection(collectionName);

  const ops = docs.map((doc) => {
    const setDoc = { ...doc };
    const setOnInsert = {};
    if (!('createdAt' in setDoc)) {
      setOnInsert.createdAt = new Date();
    }

    const filter = {};
    for (const field of uniqueFields) {
      filter[field] = doc[field];
    }
    return {
      updateOne: {
        filter,
        update: {
          $set: setDoc,
          $setOnInsert: setOnInsert,
        },
        upsert: true,
      },
    };
  });

  await collection.bulkWrite(ops, { ordered: false });
}

async function ensureIndexes(db) {
  await db.collection('users').createIndex({ email: 1 }, { unique: true });
  await db.collection('products').createIndex({ sku: 1 }, { unique: true });
  await db.collection('categories').createIndex({ code: 1 }, { unique: true });
  await db.collection('subcategories').createIndex({ code: 1 }, { unique: true });
  await db.collection('brands').createIndex({ code: 1 }, { unique: true });
  await db.collection('coupons').createIndex({ code: 1 }, { unique: true });
}

async function seed() {
  await mongoose.connect(uri, {
    useNewUrlParser: true,
    useUnifiedTopology: true,
    dbName,
  });

  const db = mongoose.connection.db;

  const permissionDocs = [
    { key: 'manage_users', name: 'Manage Users' },
    { key: 'manage_products', name: 'Manage Products' },
    { key: 'manage_orders', name: 'Manage Orders' },
    { key: 'manage_payments', name: 'Manage Payments' },
    { key: 'view_reports', name: 'View Reports' },
    { key: 'shop', name: 'Shop' },
  ];

  const roleDocs = [
    { code: 'admin', name: 'Administrator', permissionKeys: permissionDocs.map((p) => p.key) },
    { code: 'customer', name: 'Customer', permissionKeys: ['shop'] },
  ];

  const adminPassword = await bcrypt.hash('admin123', 10);
  const userPassword = await bcrypt.hash('user123', 10);

  const userDocs = [
    {
      name: 'Admin',
      email: 'admin@example.com',
      password: adminPassword,
      role: 'admin',
      status: 'active',
      createdAt: new Date(),
    },
    {
      name: 'Sok Dara',
      email: 'dara@example.com',
      password: userPassword,
      role: 'user',
      status: 'active',
      createdAt: new Date(),
    },
  ];

  const userProfiles = [
    {
      userEmail: 'admin@example.com',
      firstName: 'Admin',
      lastName: 'User',
      phone: '+85510000001',
      gender: 'other',
      dob: new Date('1995-01-01'),
      avatarUrl: 'https://picsum.photos/seed/admin-avatar/300/300',
    },
    {
      userEmail: 'dara@example.com',
      firstName: 'Sok',
      lastName: 'Dara',
      phone: '+85510000002',
      gender: 'male',
      dob: new Date('1999-07-18'),
      avatarUrl: 'https://picsum.photos/seed/dara-avatar/300/300',
    },
  ];

  const userAddresses = [
    {
      userEmail: 'dara@example.com',
      label: 'Home',
      receiverName: 'Sok Dara',
      phone: '+85510000002',
      line1: 'Street 271',
      city: 'Phnom Penh',
      province: 'Phnom Penh',
      postalCode: '120101',
      country: 'Cambodia',
      isDefault: true,
    },
  ];

  const categories = [
    { code: 'c1', name: 'Fashion', sortOrder: 1 },
    { code: 'c2', name: 'Accessories', sortOrder: 2 },
    { code: 'c3', name: 'Shoes', sortOrder: 3 },
    { code: 'c4', name: 'Beauty', sortOrder: 4 },
  ];

  const subcategories = [
    { code: 'sc1', categoryCode: 'c1', name: 'T-Shirts' },
    { code: 'sc2', categoryCode: 'c1', name: 'Shirts' },
    { code: 'sc3', categoryCode: 'c3', name: 'Sneakers' },
    { code: 'sc4', categoryCode: 'c4', name: 'Skincare' },
  ];

  const brands = [
    { code: 'kb', name: 'Keim Brand', country: 'Cambodia' },
    { code: 'ur', name: 'Urban Root', country: 'Thailand' },
  ];

  const products = [
    {
      sku: 'KS-TS-001',
      name: 'Classic Cotton Tee - Black',
      description: 'Soft cotton t-shirt for everyday wear.',
      price: 12.99,
      image: 'https://picsum.photos/seed/ks-ts-001/640/640',
      categoryId: 'c1',
      subcategoryCode: 'sc1',
      brandCode: 'kb',
      stock: 120,
      status: 'active',
      createdAt: new Date(),
    },
    {
      sku: 'KS-SH-006',
      name: 'Oxford Shirt - Blue',
      description: 'Timeless oxford shirt for casual and formal use.',
      price: 28.0,
      image: 'https://picsum.photos/seed/ks-sh-006/640/640',
      categoryId: 'c1',
      subcategoryCode: 'sc2',
      brandCode: 'ur',
      stock: 80,
      status: 'active',
      createdAt: new Date(),
    },
    {
      sku: 'KS-SN-016',
      name: 'Urban Sprint Sneaker',
      description: 'Cushioned sole with breathable mesh upper.',
      price: 49.0,
      image: 'https://picsum.photos/seed/ks-sn-016/640/640',
      categoryId: 'c3',
      subcategoryCode: 'sc3',
      brandCode: 'kb',
      stock: 65,
      status: 'active',
      createdAt: new Date(),
    },
    {
      sku: 'KS-CP-031',
      name: 'Vitamin C Brightening Serum',
      description: 'Lightweight formula for daily glow.',
      price: 17.5,
      image: 'https://picsum.photos/seed/ks-cp-031/640/640',
      categoryId: 'c4',
      subcategoryCode: 'sc4',
      brandCode: 'ur',
      stock: 105,
      status: 'active',
      createdAt: new Date(),
    },
  ];

  const productImages = [
    { sku: 'KS-TS-001', url: 'https://picsum.photos/seed/ks-ts-001-a/640/640', sortOrder: 1 },
    { sku: 'KS-TS-001', url: 'https://picsum.photos/seed/ks-ts-001-b/640/640', sortOrder: 2 },
    { sku: 'KS-SN-016', url: 'https://picsum.photos/seed/ks-sn-016-a/640/640', sortOrder: 1 },
  ];

  const productVariants = [
    { sku: 'KS-TS-001', variantSku: 'KS-TS-001-BLK-M', color: 'Black', size: 'M', price: 12.99, stock: 40 },
    { sku: 'KS-TS-001', variantSku: 'KS-TS-001-BLK-L', color: 'Black', size: 'L', price: 12.99, stock: 35 },
    { sku: 'KS-SN-016', variantSku: 'KS-SN-016-WHT-42', color: 'White', size: '42', price: 49.0, stock: 25 },
  ];

  const productRatings = [
    {
      sku: 'KS-TS-001',
      userEmail: 'dara@example.com',
      rating: 5,
      comment: 'Nice quality and very comfortable.',
      createdAt: new Date(),
    },
    {
      sku: 'KS-SN-016',
      userEmail: 'dara@example.com',
      rating: 4,
      comment: 'Good sneakers for daily walk.',
      createdAt: new Date(),
    },
  ];

  const inventory = [
    { sku: 'KS-TS-001', qtyOnHand: 120, reservedQty: 4, reorderLevel: 20, warehouse: 'PPH-WH-01' },
    { sku: 'KS-SH-006', qtyOnHand: 80, reservedQty: 2, reorderLevel: 15, warehouse: 'PPH-WH-01' },
    { sku: 'KS-SN-016', qtyOnHand: 65, reservedQty: 3, reorderLevel: 10, warehouse: 'PPH-WH-02' },
  ];

  const carts = [
    {
      cartCode: 'CART-1001',
      userEmail: 'dara@example.com',
      status: 'active',
      currency: 'USD',
      createdAt: new Date(),
    },
  ];

  const cartItems = [
    {
      cartCode: 'CART-1001',
      sku: 'KS-TS-001',
      quantity: 2,
      unitPrice: 12.99,
      addedAt: new Date(),
    },
  ];

  const orders = [
    {
      orderId: 'ORD-2026-0001',
      userEmail: 'dara@example.com',
      amount: 25.98,
      currency: 'USD',
      paymentMethod: 'khqr',
      status: 'PENDING',
      createdAt: new Date(),
    },
  ];

  const orderItems = [
    {
      orderId: 'ORD-2026-0001',
      sku: 'KS-TS-001',
      quantity: 2,
      unitPrice: 12.99,
      totalPrice: 25.98,
    },
  ];

  const orderStatusLogs = [
    {
      orderId: 'ORD-2026-0001',
      fromStatus: 'CREATED',
      toStatus: 'PENDING',
      note: 'Order created and waiting for payment.',
      changedAt: new Date(),
      changedBy: 'system',
    },
  ];

  const paymentMethods = [
    { code: 'khqr', name: 'KHQR', isActive: true },
    { code: 'cash_on_delivery', name: 'Cash on Delivery', isActive: true },
  ];

  const payments = [
    {
      paymentCode: 'PAY-2026-0001',
      orderId: 'ORD-2026-0001',
      amount: 25.98,
      currency: 'USD',
      methodCode: 'khqr',
      status: 'PENDING',
      createdAt: new Date(),
    },
  ];

  const paymentHistory = [
    {
      paymentCode: 'PAY-2026-0001',
      orderId: 'ORD-2026-0001',
      status: 'PENDING',
      message: 'KHQR generated',
      createdAt: new Date(),
    },
  ];

  const khqrRequests = [
    {
      md5: 'sample-md5-2026-0001',
      orderId: 'ORD-2026-0001',
      amount: 25.98,
      currency: 'USD',
      status: 'PENDING',
      qr: 'https://example.com/khqr/sample-md5-2026-0001',
      requestedAt: new Date(),
    },
  ];

  const shippingMethods = [
    { code: 'standard', name: 'Standard Delivery', cost: 1.5, etaDaysMin: 2, etaDaysMax: 4, isActive: true },
    { code: 'express', name: 'Express Delivery', cost: 3.5, etaDaysMin: 1, etaDaysMax: 2, isActive: true },
  ];

  const deliveryTracking = [
    {
      trackingNo: 'TRK-2026-0001',
      orderId: 'ORD-2026-0001',
      carrier: 'Nham24',
      status: 'PICKED_UP',
      currentLocation: 'Phnom Penh Hub',
      updatedAt: new Date(),
    },
  ];

  const notifications = [
    {
      userEmail: 'dara@example.com',
      type: 'order',
      title: 'Order Created',
      message: 'Your order ORD-2026-0001 has been created.',
      isRead: false,
      createdAt: new Date(),
    },
  ];

  const wishlist = [
    { userEmail: 'dara@example.com', sku: 'KS-SN-016', addedAt: new Date() },
    { userEmail: 'dara@example.com', sku: 'KS-CP-031', addedAt: new Date() },
  ];

  const coupons = [
    {
      code: 'WELCOME10',
      description: '10% off for first purchase',
      discountType: 'percentage',
      discountValue: 10,
      minOrderAmount: 20,
      startsAt: new Date(),
      expiresAt: nowPlusDays(90),
      isActive: true,
    },
  ];

  const banners = [
    {
      code: 'HOME-SALE-01',
      title: 'Open Sale',
      subtitle: 'Big discount deals on selected products.',
      imageUrl: 'https://picsum.photos/seed/banner-sale-01/1600/600',
      actionType: 'sale',
      actionValue: 'open-sale',
      isActive: true,
      sortOrder: 0,
    },
    {
      code: 'HOME-HERO-01',
      title: 'New Season Drop',
      imageUrl: 'https://picsum.photos/seed/banner-home-01/1600/600',
      actionType: 'category',
      actionValue: 'c1',
      isActive: true,
      sortOrder: 1,
    },
  ];

  const settings = [
    { key: 'store_name', value: 'KeimHean Store', type: 'string' },
    { key: 'default_currency', value: 'USD', type: 'string' },
    { key: 'support_phone', value: '+85510370044', type: 'string' },
  ];

  const auditLogs = [
    {
      actorEmail: 'admin@example.com',
      action: 'SEED_ALL_COLLECTIONS',
      targetCollection: 'system',
      details: 'Initial bootstrap seed for all ecommerce collections',
      createdAt: new Date(),
    },
  ];

  const systemLogs = [
    {
      level: 'info',
      source: 'seed-script',
      message: 'All collections seeded successfully.',
      meta: { envDb: db.databaseName },
      createdAt: new Date(),
    },
  ];

  await upsertMany(db, 'permissions', permissionDocs, ['key']);
  await upsertMany(db, 'roles', roleDocs, ['code']);
  await upsertMany(db, 'users', userDocs, ['email']);
  await upsertMany(db, 'user_profiles', userProfiles, ['userEmail']);
  await upsertMany(db, 'user_addresses', userAddresses, ['userEmail', 'label']);

  await upsertMany(db, 'categories', categories, ['code']);
  await upsertMany(db, 'subcategories', subcategories, ['code']);
  await upsertMany(db, 'brands', brands, ['code']);
  await upsertMany(db, 'products', products, ['sku']);
  await upsertMany(db, 'product_images', productImages, ['sku', 'url']);
  await upsertMany(db, 'product_variants', productVariants, ['variantSku']);
  await upsertMany(db, 'product_ratings', productRatings, ['sku', 'userEmail']);
  await upsertMany(db, 'inventory', inventory, ['sku', 'warehouse']);

  await upsertMany(db, 'carts', carts, ['cartCode']);
  await upsertMany(db, 'cart_items', cartItems, ['cartCode', 'sku']);

  await upsertMany(db, 'orders', orders, ['orderId']);
  await upsertMany(db, 'order_items', orderItems, ['orderId', 'sku']);
  await upsertMany(db, 'order_status_logs', orderStatusLogs, ['orderId', 'toStatus']);

  await upsertMany(db, 'payment_methods', paymentMethods, ['code']);
  await upsertMany(db, 'payments', payments, ['paymentCode']);
  await upsertMany(db, 'payment_history', paymentHistory, ['paymentCode', 'status']);
  await upsertMany(db, 'khqr_requests', khqrRequests, ['md5']);

  await upsertMany(db, 'shipping_methods', shippingMethods, ['code']);
  await upsertMany(db, 'delivery_tracking', deliveryTracking, ['trackingNo']);

  await upsertMany(db, 'notifications', notifications, ['userEmail', 'title']);
  await upsertMany(db, 'wishlist', wishlist, ['userEmail', 'sku']);
  await upsertMany(db, 'coupons', coupons, ['code']);
  await upsertMany(db, 'banners', banners, ['code']);

  await upsertMany(db, 'settings', settings, ['key']);
  await upsertMany(db, 'audit_logs', auditLogs, ['action', 'targetCollection']);
  await upsertMany(db, 'system_logs', systemLogs, ['source', 'message']);

  await ensureIndexes(db);

  console.log('Seed completed for collections:');
  console.log(
    [
      'users',
      'user_profiles',
      'user_addresses',
      'roles',
      'permissions',
      'products',
      'categories',
      'subcategories',
      'brands',
      'product_images',
      'product_variants',
      'product_ratings',
      'inventory',
      'carts',
      'cart_items',
      'orders',
      'order_items',
      'order_status_logs',
      'payments',
      'payment_methods',
      'payment_history',
      'khqr_requests',
      'shipping_methods',
      'delivery_tracking',
      'notifications',
      'wishlist',
      'coupons',
      'banners',
      'settings',
      'audit_logs',
      'system_logs',
    ].join(', ')
  );
}

seed()
  .then(async () => {
    await mongoose.disconnect();
    process.exit(0);
  })
  .catch(async (err) => {
    console.error('Seed failed:', err.message);
    await mongoose.disconnect();
    process.exit(1);
  });
