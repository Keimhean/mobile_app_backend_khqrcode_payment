require('dotenv').config();
const express = require('express');
const bodyParser = require('body-parser');
const cors = require('cors');
const path = require('path');
const http = require('http');
const mongoose = require('mongoose');
const { Server } = require('socket.io');
const connectDB = require('./config/db');
const authRoutes = require('./routes/authRoutes');
const orderRoutes = require('./routes/orderRoutes');
const paymentRoutes = require('./routes/paymentRoutes');
const { startAutoPaymentChecker } = require('./services/autoPaymentChecker');
const categoryRoutes = require('./routes/categoryRoutes');
const userRoutes = require('./routes/userRoutes');
const bannerRoutes = require('./routes/bannerRoutes');

const app = express();
const httpServer = http.createServer(app);
const io = new Server(httpServer, {
	cors: { origin: '*' },
});
const PORT = process.env.PORT || 4001;

connectDB();
app.set('io', io);

app.use(cors());
app.use(bodyParser.json());
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));
const productRoutes = require('./routes/productRoutes');
app.use('/api/products', productRoutes);
app.use('/api/categories', categoryRoutes);
app.use('/api/banners', bannerRoutes);

app.use('/api/auth', authRoutes);
app.use('/api/users', userRoutes);
app.use('/api/orders', orderRoutes);
app.use('/api/payments', paymentRoutes);

app.get('/', (req, res) => res.json({ message: 'Backend API' }));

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

async function emitBannersUpdate() {
	if (!mongoose.connection.db) return;
	const rows = await mongoose.connection.db
		.collection('banners')
		.find({ isActive: { $ne: false } })
		.sort({ sortOrder: 1, createdAt: -1 })
		.toArray();
	io.emit('banners:update', { banners: rows.map(mapBanner) });
}

io.on('connection', () => {
	emitBannersUpdate().catch(() => {});
});

let bannerChangeStream;
mongoose.connection.once('connected', async () => {
	try {
		await emitBannersUpdate();
		bannerChangeStream = mongoose.connection.db
			.collection('banners')
			.watch([], { fullDocument: 'updateLookup' });
		bannerChangeStream.on('change', () => {
			emitBannersUpdate().catch(() => {});
		});
		bannerChangeStream.on('error', () => {
			// Keep API running even if change stream is temporarily unavailable.
		});
	} catch (_) {
		// Ignore realtime bootstrap errors; REST API still works.
	}
});

startAutoPaymentChecker({
	pythonUrl: process.env.PYTHON_PAYMENT_URL || 'http://localhost:5001',
});

httpServer.listen(PORT, () => console.log(`Server running on port ${PORT}`));
