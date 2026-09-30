const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const helmet = require('helmet');
const path = require('path');
const fs = require('fs');

const storeRoutes = require('./routes/storeRoutes');
const hsnRoutes = require('./routes/hsnRoutes');
const inventoryRoutes = require('./routes/inventoryRoutes');
const invoiceRoutes = require('./routes/invoiceRoutes');
const posRoutes = require('./routes/posRoutes');
const productRoutes = require('./routes/productRoutes');
const aiRoutes = require('./routes/aiRoutes');
const { authenticateToken } = require('./middleware/auth');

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

app.use(bodyParser.json());

// Auth Routes
app.use('/api/auth', require('./routes/authRoutes'));

// Protected Routes
app.use('/api', authenticateToken);
app.use('/api/store', storeRoutes);
app.use('/api/products', productRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/hsn', hsnRoutes);
app.use('/api/invoices', invoiceRoutes);
app.use('/api/pos', posRoutes);
app.use('/api/ai', aiRoutes);

// Static Web Hosting (Serve Flutter Web Application)
const webBuildPath = path.join(__dirname, '../../frontend/build/web');
if (fs.existsSync(webBuildPath)) {
    app.use(express.static(webBuildPath));
    // SPA fallback without path-to-regexp collision (Compatible with Express 4 and 5)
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
        stack: process.env.NODE_ENV === 'development' ? err.stack : undefined
    });
});

module.exports = app;
