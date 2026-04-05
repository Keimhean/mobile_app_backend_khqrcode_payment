const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
require('dotenv').config();

const User = require('../models/User');

const seedAdmin = async () => {
  try {
    console.log('Connecting to MongoDB...');
    await mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/keimhean_store');

    // Check if admin already exists
    const adminExists = await User.findOne({ email: 'admin@example.com' });
    if (adminExists) {
      console.log('✓ Admin user already exists');
      await mongoose.disconnect();
      return;
    }

    // Create admin user
    const hash = await bcrypt.hash('admin123', 10);
    const admin = await User.create({
      name: 'Admin',
      email: 'admin@example.com',
      password: hash,
      role: 'admin',
    });

    console.log('✓ Admin user created successfully!');
    console.log('Email: admin@example.com');
    console.log('Password: admin123');
    console.log('Role: admin');

    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error('✗ Error seeding admin:', err.message);
    process.exit(1);
  }
};

seedAdmin();
