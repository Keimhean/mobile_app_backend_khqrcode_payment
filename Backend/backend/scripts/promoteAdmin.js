const mongoose = require('mongoose');
require('dotenv').config();

const User = require('../models/User');

const makeAdmin = async () => {
  try {
    console.log('Connecting to MongoDB...');
    await mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/keimhean_store');

    const user = await User.findOneAndUpdate(
      { email: 'admin@example.com' },
      { role: 'admin' },
      { new: true }
    );

    if (user) {
      console.log('✓ User promoted to admin!');
      console.log('Admin Details:');
      console.log('  Name:', user.name);
      console.log('  Email:', user.email);
      console.log('  Role:', user.role);
    } else {
      console.log('✗ User not found');
    }

    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error('✗ Error:', err.message);
    process.exit(1);
  }
};

makeAdmin();
