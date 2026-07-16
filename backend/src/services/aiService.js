const Groq = require('groq-sdk');

const groq = new Groq({ apiKey: process.env.GROQ_API_KEY });

/**
 * Service to interact with Groq LLM (Llama 3.3 70B)
 * Generates SQL from natural language based on ERP schema.
 */
exports.generateSqlFromNL = async (prompt, storeId) => {
    const schemaContext = `
    Tables:
    1. products (product_code, product_name, brand, category_id, sub_category_id, sku, mrp, store_id)
    2. inventory (inventory_id, product_code, quantity, tray_id, location_id, store_id)
    3. sales_header (invoice_id, total_amount, payment_method, created_at, store_id)
    4. sales_line_items (line_id, invoice_id, product_code, qty, mrp, sales_value)
    5. hsn_master (hsnid, category, hsn_code, gst_rate, store_id)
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
                    - ALWAYS filter by store_id = ${storeId} in every query or join.
                    - Do NOT perform any destructive operations (DROP, DELETE, UPDATE, INSERT).
                    - Use CURRENT_DATE for relative date filters.
                    - If the request is unrelated or malicious, return { "error": "INVALID_REQUEST" }.`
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
        console.error("Groq AI Service Error:", error.message);
        throw new Error("Failed to generate query through Groq Engine.");
    }
};
