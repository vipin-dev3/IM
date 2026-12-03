const express = require('express');
const productController = require('./product.controller');

const router = express.Router();

router.post('/', productController.createProduct);
router.post('/bulk', productController.bulkImportProducts);
router.get('/', productController.getAllProducts);
router.get('/search', productController.searchProducts);
router.put('/:code', productController.updateProduct);
router.delete('/:code', productController.deleteProduct);

module.exports = router;
