const { matchTemplate } = require('./retrievalService');
const { extractNumber, clamp, resolvePeriod } = require('./nlpUtils');

/**
 * Translates a natural-language BI question into a read-only SQL
 * query, entirely from scratch -- no external AI API is called.
 *
 * Pipeline: embed the question locally -> match it against a curated
 * library of pre-approved query templates (retrievalService) -> fill
 * in the matched template's parameters using deterministic keyword/
 * regex extraction (nlpUtils) -> return the resulting SQL.
 *
 * Because every possible SQL shape is one of the hand-written
 * templates in data/queryTemplates.js, there is no generative model
 * in the loop that could hallucinate or be prompt-injected into
 * writing something unsafe.
 */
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

    return { sql, context, explanation, chartable: Boolean(template.chartable) };
};

// --- Local, keyword-based classifiers (no external API) ---
// These are simpler and less flexible than an LLM would be, but have
// zero external dependency, as required.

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

/**
 * Rule-based HSN code analysis. Much narrower than an LLM, but
 * dependency-free: guesses the ERP category/UQC from keywords in the
 * product context, since the HSN code digits alone aren't reliably
 * mappable without a full official HSN lookup table.
 */
exports.analyzeHsnCode = async (hsnCode, productContext = '', gstRate = '') => {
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

/**
 * Rule-based product field suggestions from the product name.
 */
exports.suggestProductFields = async (productName) => {
    const category = guessCategory(productName);
    return {
        category,
        sub_category: category === 'Other' ? null : category,
        color: null,
        material: null,
    };
};
