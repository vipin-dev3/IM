const pool = require('../db/pool');
const aiService = require('../services/aiService');

/**
 * A more intelligent HSN Lookup that provides default mappings
 * for common HSN codes in the Retail/ERP industry if not found in DB.
 */
const HSN_MASTER_DEFAULTS = {
    // Electronics & Accessories
    "8517": { category: "Electronics", product_sub_type: "Mobile Phones", uqc: "PCS" },
    "8518": { category: "Electronics", product_sub_type: "Audio/Earphones", uqc: "PCS" },
    "8504": { category: "Electronics", product_sub_type: "Chargers/Adapters", uqc: "PCS" },
    "9102": { category: "Electronics", product_sub_type: "Smartwatches", uqc: "PCS" },

    // Apparel & Clothing
    "6109": { category: "Apparel", product_sub_type: "T-Shirts", uqc: "PCS" },
    "6203": { category: "Apparel", product_sub_type: "Mens Suits/Pants", uqc: "PCS" },
    "6403": { category: "Apparel", product_sub_type: "Footwear (Leather)", uqc: "PRS" },

    // Food & Beverages
    "2202": { category: "Beverages", product_sub_type: "Soft Drinks/Water", uqc: "BTL" },
    "1905": { category: "Groceries", product_sub_type: "Biscuits/Cakes", uqc: "PAC" },
    "0902": { category: "Beverages", product_sub_type: "Tea", uqc: "KGS" },

    // Personal Care
    "3304": { category: "Personal Care", product_sub_type: "Skincare/Cosmetics", uqc: "PCS" },
    "3401": { category: "Personal Care", product_sub_type: "Soaps", uqc: "PCS" },
};

exports.lookupHsn = async (req, res) => {
    let { code, productName, gstRate } = req.query;
    if (!code) return res.status(400).json({ error: 'HSN code is required.' });

    code = code.trim();

    try {
        // 1. First, search for existing user-defined entries across all stores (Global System Catalog)
        // We prioritize ACTIVE entries and EXACT matches for both HSN and GST if provided.
        let query = `SELECT category, product_sub_type, uqc, gst_rate FROM hsn_master WHERE hsn_code = $1`;
        let params = [code];

        if (gstRate && gstRate !== "") {
            query += ` AND gst_rate = $2`;
            params.push(parseFloat(gstRate));
        }

        query += ` ORDER BY status = 'ACTIVE' DESC, created_at DESC LIMIT 1`;

        const { rows } = await pool.query(query, params);

        if (rows.length > 0) {
            return res.json(rows[0]);
        }

        // 2. Second, fallback to industry-standard defaults (Hardcoded Lookup Table)
        const prefix = code.substring(0, 4);
        const suggestion = HSN_MASTER_DEFAULTS[code] || HSN_MASTER_DEFAULTS[prefix];

        if (suggestion) {
            return res.json({
                ...suggestion,
                is_suggestion: true
            });
        }

        // 3. Third, use Groq AI for intelligent analysis if API key is present
        if (process.env.GROQ_API_KEY) {
            const aiSuggestion = await aiService.analyzeHsnCode(code, productName, gstRate);
            if (aiSuggestion) {
                return res.json({
                    ...aiSuggestion,
                    is_suggestion: true,
                    is_ai: true
                });
            }
        }

        // 4. Last Resort: Generic Category if code starts with certain digits
        if (code.startsWith("85")) return res.json({ category: "Electrical/Electronics", product_sub_type: "", uqc: "PCS" });
        if (code.startsWith("61") || code.startsWith("62")) return res.json({ category: "Clothing/Apparel", product_sub_type: "", uqc: "PCS" });
        if (code.startsWith("22")) return res.json({ category: "Beverages", product_sub_type: "", uqc: "BTL" });

        res.status(404).json({ error: 'HSN code details not found in system. Please enter manually.' });
    } catch (err) {
        console.error("HSN Lookup Error:", err.message);
        res.status(500).json({ error: "An internal error occurred during HSN lookup." });
    }
};
