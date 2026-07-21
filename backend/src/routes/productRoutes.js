const express = require('express');
const productController = require('../controllers/productController');

const router = express.Router();

router.post('/', productController.createProduct);
router.get('/', productController.getAllProducts);
router.get('/search', productController.searchProducts);
router.put('/:code', productController.updateProduct);
router.delete('/:code', productController.deleteProduct);

module.exports = router;
