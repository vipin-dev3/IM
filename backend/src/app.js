const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const helmet = require('helmet');
const path = require('path');
const fs = require('fs');

const { authenticateToken } = require('./shared/middleware/auth');

const authRoutes = require('./modules/auth/auth.routes');
const storeRoutes = require('./modules/store/store.routes');
const hsnRoutes = require('./modules/inventory/hsn.routes');
const inventoryRoutes = require('./modules/inventory/inventory.routes');
const productRoutes = require('./modules/inventory/product.routes');
const invoiceRoutes = require('./modules/invoices/invoice.routes');
const posRoutes = require('./modules/pos/pos.routes');
const suppliersRoutes = require('./modules/suppliers/supplier.routes');
const customersRoutes = require('./modules/customers/customer.routes');
const analyticsRoutes = require('./modules/analytics/analytics.routes');
const aiRoutes = require('./modules/ai/ai.routes');

const app = express();

// Security Middleware (Configured to allow Flutter Web CanvasKit and Web Fonts)
app.use(helmet({
    contentSecurityPolicy: false,
    crossOriginEmbedderPolicy: false,
}));

app.use(cors({
    origin: '*',
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
}));

app.use(bodyParser.json({ limit: '5mb' }));

// Public Auth Routes
app.use('/api/auth', authRoutes);

// Protected Feature Module Routes
app.use('/api', authenticateToken);
app.use('/api/store', storeRoutes);
app.use('/api/products', productRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/hsn', hsnRoutes);
app.use('/api/invoices', invoiceRoutes);
app.use('/api/pos', posRoutes);
app.use('/api/suppliers', suppliersRoutes);
app.use('/api/customers', customersRoutes);
app.use('/api/analytics', analyticsRoutes);
app.use('/api/ai', aiRoutes);

// Static Web Hosting (Serve Flutter Web Application)
const webBuildPath = path.join(__dirname, '../../frontend/build/web');
if (fs.existsSync(webBuildPath)) {
    app.use(express.static(webBuildPath));
    app.use((req, res, next) => {
        if (req.method === 'GET' && !req.path.startsWith('/api')) {
            return res.sendFile(path.join(webBuildPath, 'index.html'));
        }
        next();
    });
}

// Global Error Handler
app.use((err, req, res, next) => {
    err.statusCode = err.statusCode || 500;
    err.status = err.status || 'error';

    res.status(err.statusCode).json({
        success: false,
        message: err.message,
        code: err.code || 'ERR500',
        stack: process.env.NODE_ENV === 'development' ? err.stack : undefined,
    });
});

module.exports = app;
