const mongoose = require('mongoose');

const connectDB = async () => {
  const uri = process.env.MONGO_URI || 'mongodb://localhost:27017/backend_dev';
  const dbName = process.env.MONGO_DB_NAME || undefined;
  const connectOptions = {
    useNewUrlParser: true,
    useUnifiedTopology: true,
  };
  if (dbName) connectOptions.dbName = dbName;

  try {
    await mongoose.connect(uri, connectOptions);
    console.log('Connected to MongoDB');
  } catch (err) {
    console.error('MongoDB connection error:', err.message);
    process.exit(1);
  }
};

module.exports = connectDB;
