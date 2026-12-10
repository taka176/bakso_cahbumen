import express, { Application } from 'express';
import cors from 'cors';
import authRoutes from './routes/authRoutes';
import menuRoutes from './routes/menuRoutes';
import orderRoutes from './routes/orderRoutes';
import paymentRoutes from './routes/paymentRoutes';
import { errorHandler } from './middlewares/errorHandler';
import { menuUploadDir } from './utils/paths';

const app: Application = express();

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Folder static untuk akses gambar menu
app.use('/uploads', express.static(menuUploadDir));

// Mount API routes
app.use('/api/auth', authRoutes);
app.use('/api/menu', menuRoutes);
app.use('/api/pesanan', orderRoutes);
app.use('/api/pembayaran', paymentRoutes);

// Central error handler
app.use(errorHandler);

export default app;

