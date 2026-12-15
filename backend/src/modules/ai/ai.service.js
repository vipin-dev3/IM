const { matchTemplate } = require('./retrieval.service');
const { extractNumber, clamp, resolvePeriod } = require('./nlp.utils');

exports.generateSqlFromNL = async (prompt, storeId, role = 'store_manager') => {
    const { template } = await matchTemplate(prompt, role);

    if (!template) {
        return { error: 'INVALID_REQUEST' };
    }

    const limit = clamp(extractNumber(prompt, 3), 1, 50);
    const threshold = clamp(extractNumber(prompt, 10), 1, 500);
    const period = resolvePeriod(prompt);

    const params = { storeId, limit, threshold, period };
    const sql = template.buildSql(params);
    const context = template.buildContext(params);
    const explanation = context.replace(/^Showing\s+/i, '');

    return { sql, context, explanation, answer: context, chartable: Boolean(template.chartable) };
};

const CATEGORY_KEYWORDS = {
    'Beverages': ['juice', 'soda', 'water', 'tea', 'coffee', 'drink', 'cola', 'beverage'],
    'Groceries & Food': ['rice', 'flour', 'snack', 'biscuit', 'oil', 'spice', 'food', 'grocery', 'grain'],
    'Apparel & Clothing': ['shirt', 'pant', 'shoe', 'sneaker', 'jacket', 'dress', 'footwear', 'trouser', 'apparel', 'clothing'],
    'Electronics': ['phone', 'charger', 'cable', 'laptop', 'tv', 'speaker', 'electronic', 'earphone', 'headphone'],
    'Stationery': ['pen', 'pencil', 'notebook', 'paper', 'stationery', 'marker', 'eraser'],
    'Personal Care': ['soap', 'shampoo', 'lotion', 'cream', 'toothpaste', 'cosmetic', 'perfume'],
    'Hardware & Tools': ['hammer', 'screwdriver', 'tool', 'nail', 'wrench', 'drill', 'hardware'],
};

function guessCategory(text) {
    const lower = (text || '').toLowerCase();
    for (const [category, keywords] of Object.entries(CATEGORY_KEYWORDS)) {
        if (keywords.some((kw) => lower.includes(kw))) return category;
    }
    return 'Other';
}

exports.analyzeHsnCode = async (hsnCode, productContext = '', _gstRate = '') => {
    const category = guessCategory(productContext);
    const lowerContext = (productContext || '').toLowerCase();

    let uqc = 'PCS';
    if (/shoe|sneaker|footwear/.test(lowerContext)) uqc = 'PRS';
    else if (['Groceries & Food', 'Beverages'].includes(category)) uqc = 'KGS';

    return {
        category,
        product_sub_type: category === 'Other' ? 'General' : category,
        uqc,
    };
};

exports.suggestProductFields = async (productName) => {
    const category = guessCategory(productName);
    return {
        category,
        sub_category: category === 'Other' ? null : category,
        color: null,
        material: null,
    };
};
