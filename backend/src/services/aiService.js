const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../../.env') });
const Groq = require('groq-sdk');

const groq = new Groq({ apiKey: process.env.GROQ_API_KEY });

/**
 * Service to interact with Groq LLM (Llama 3.3 70B)
 */

/**
 * Generates SQL from natural language based on ERP schema.
 */
exports.generateSqlFromNL = async (prompt, storeId) => {
    const schemaContext = `
    Tables and precise column names:
    1. products (product_code, product_name, brand, category_id, sub_category_id, gtin, material, color, size, power, uom, sku, cost, mrp, store_id, timestamp)
    2. inventory (inventory_id, product_code, quantity, tray_id, location_id, store_id, timestamp)
    3. sales_header (invoice_id, store_id, customer_id, customer_address, total_amount, payment_method, created_at)
    4. sales_line_items (line_id, invoice_id, product_code, sku, category, sub_category, power, qty, mrp, discount, applied_vat_rate, tax_value, sales_value)
    5. hsn_master (hsnid, category, product_sub_type, hsn_code, uqc, description, gst_rate, status, created_at, store_id)

    CRITICAL SCHEMA RULES:
    - sales_line_items DOES NOT have store_id or created_at. You MUST JOIN with sales_header (sh) ON sli.invoice_id = sh.invoice_id to filter by store_id or created_at.
    - inventory and products tables use 'timestamp' for date, NOT 'created_at'.
    - sales_header uses 'created_at' for date.
    - To calculate "selling items", use sales_line_items (sli) JOIN sales_header (sh) ON sli.invoice_id = sh.invoice_id WHERE sh.store_id = ${storeId}.
    - ALWAYS filter by store_id in every query using the appropriate table.
    `;

    try {
        const completion = await groq.chat.completions.create({
            messages: [
                {
                    role: "system",
                    content: `You are a PostgreSQL expert for an ERP Inventory system.
                    Current Tenant Context: store_id = ${storeId}

                    ${schemaContext}

                    Rules:
                    - You MUST only return a JSON object: { "sql": "string", "explanation": "string" }.
                    - The "sql" MUST be a valid PostgreSQL SELECT statement.
                    - The "explanation" MUST be a plain-English conversational summary for a business owner.
                    - DO NOT mention technical details like "joins", "table names", "columns", "SQL", or "store_id" in the explanation.
                    - ALWAYS filter by store_id = ${storeId} in every query or join using the correct column from the schema provided.
                    - Do NOT perform any destructive operations (DROP, DELETE, UPDATE, INSERT).
                    - Use CURRENT_DATE for relative date filters.`
                },
                {
                    role: "user",
                    content: prompt,
                },
            ],
            model: "llama-3.3-70b-versatile",
            response_format: { type: "json_object" },
            temperature: 0.1,
        });

        const content = completion.choices[0]?.message?.content;
        return JSON.parse(content);
    } catch (error) {
        console.error("Groq AI Service Error (SQL):", error.message);
        throw new Error("Failed to generate query through Groq Engine.");
    }
};

/**
 * Analyzes an unknown HSN code to provide category/subcategory suggestions.
 * Optionally uses product context (name/brand) and GST rate for better accuracy.
 */
exports.analyzeHsnCode = async (hsnCode, productContext = "", gstRate = "") => {
    try {
        const completion = await groq.chat.completions.create({
            messages: [
                {
                    role: "system",
                    content: `You are an Indian GST and HSN code expert for a Retail ERP system.
                    Identify the Category, Sub Type, and UQC for the given HSN code.

                    Available ERP Categories (ONLY use these): Beverages, Groceries & Food, Apparel & Clothing, Electronics, Stationery, Personal Care, Hardware & Tools.

                    ${productContext ? `Product Context (User is registering this specific item): ${productContext}` : ""}
                    ${gstRate ? `Requested GST Rate: ${gstRate}%` : ""}

                    Rules:
                    - You MUST return a JSON object: { "category": "string", "product_sub_type": "string", "uqc": "string" }.
                    - CATEGORY RULE: You MUST ONLY choose from the 'Available ERP Categories' list.
                    - FOOTWEAR RULE: If the product is "Shoes", "Footwear", "Sneakers", etc., the category MUST be "Apparel & Clothing".
                    - UQC RULE: Use PRS for footwear/shoes, PCS for electronics/hardware, KGS/LTR/PAC/BTL for food/beverages.
                    - If the HSN code (e.g., 444) is ambiguous, use the Product Context and GST Rate to determine the mapping.
                    - If no context is provided, give your best guess based on the HSN digits, but still map to one of the 7 allowed categories.`
                },
                {
                    role: "user",
                    content: `HSN Code: ${hsnCode}${productContext ? ` | Primary Product: ${productContext}` : ""}${gstRate ? ` | GST: ${gstRate}%` : ""}`,
                },
            ],
            model: "llama-3.3-70b-versatile",
            response_format: { type: "json_object" },
            temperature: 0.1,
        });

        const content = completion.choices[0]?.message?.content;
        return JSON.parse(content);
    } catch (error) {
        console.error("Groq AI Service Error (HSN):", error.message);
        return null;
    }
};

/**
 * Suggests product fields based on a product name.
 */
exports.suggestProductFields = async (productName) => {
    try {
        const completion = await groq.chat.completions.create({
            messages: [
                {
                    role: "system",
                    content: `You are a retail inventory assistant.
                    Given a product name, suggest the category, sub-category, color, and material.

                    Available Categories: Beverages, Groceries & Food, Apparel & Clothing, Electronics, Stationery, Personal Care, Hardware & Tools.

                    Rules:
                    - You MUST only return a JSON object: { "category": "string", "sub_category": "string", "color": "string", "material": "string" }.
                    - Choose the most relevant Category from the provided list.
                    - Suggest a specific sub-category, color, and material based on common knowledge.
                    - If unsure, return "Other" or leave it as null.`
                },
                {
                    role: "user",
                    content: `Product Name: ${productName}`,
                },
            ],
            model: "llama-3.3-70b-versatile",
            response_format: { type: "json_object" },
            temperature: 0.2,
        });

        const content = completion.choices[0]?.message?.content;
        return JSON.parse(content);
    } catch (error) {
        console.error("Groq AI Service Error (Product Suggestion):", error.message);
        throw new Error("Failed to get product suggestions.");
    }
};
