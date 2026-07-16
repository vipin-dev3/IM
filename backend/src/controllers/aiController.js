const { GoogleGenerativeAI } = require("@google/generative-ai");
const pool = require("../db/pool");

// Initialize Gemini API
const genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY || "");

/**
 * Validates that the generated SQL is read-only and safe.
 * Principle of Least Privilege: Blocks all DML/DDL operations at the app level.
 */
function validateSQL(sql) {
    const forbiddenKeywords = [
        "INSERT", "UPDATE", "DELETE", "DROP", "TRUNCATE", "ALTER", "CREATE",
        "GRANT", "REVOKE", "EXEC", "EXECUTE", "MERGE", "CALL"
    ];

    const normalizedSql = sql.trim().toUpperCase();

    // 1. Must start with SELECT or WITH
    if (!normalizedSql.startsWith("SELECT") && !normalizedSql.startsWith("WITH")) {
        throw new Error("Security Violation: Only SELECT queries are allowed.");
    }

    // 2. Check for forbidden keywords as whole words to avoid false positives (e.g., 'updated_at')
    for (const keyword of forbiddenKeywords) {
        const regex = new RegExp(`\\b${keyword}\\b`, "i");
        if (regex.test(sql)) {
            throw new Error(`Security Violation: Forbidden keyword '${keyword}' detected.`);
        }
    }

    // 3. Block multiple statements to prevent SQL Injection
    if (sql.includes(";")) {
        throw new Error("Security Violation: Multiple statements or semi-colons are not allowed.");
    }

    return true;
}

/**
 * Optimized Handle for Natural Language Query.
 * Uses JSON mode for efficiency (one LLM call for SQL and explanation).
 */
exports.handleNaturalLanguageQuery = async (req, res) => {
    const { prompt } = req.body;
    const { store_id } = req.user;

    if (!prompt) {
        return res.status(400).json({ error: "Query prompt is required." });
    }

    if (!process.env.GEMINI_API_KEY || process.env.GEMINI_API_KEY === "") {
        return res.status(503).json({ error: "AI Assistant is not configured. GEMINI_API_KEY is missing." });
    }

    try {
        // Optimized for the latest Gemini 1.5 Flash model
        const model = genAI.getGenerativeModel({
            model: "gemini-1.5-flash",
            generationConfig: { responseMimeType: "application/json" }
        });

        const systemContext = `
        You are a PostgreSQL expert for an ERP Inventory Management System.
        Current Tenant Context: store_id = ${store_id}

        Database Schema:
        1. products (product_code, product_name, brand, category_id, sku, mrp, store_id)
        2. inventory (inventory_id, product_code, quantity, location_id, store_id)
        3. sales_header (invoice_id, total_amount, created_at, store_id)
        4. sales_line_items (line_id, invoice_id, product_code, qty, mrp, sales_value)
        5. hsn_master (hsnid, category, hsn_code, gst_rate, store_id)

        Constraints:
        - Return ONLY JSON: { "sql": "string", "explanation": "string" }
        - ALWAYS filter by store_id = ${store_id} in every query or join.
        - The "sql" must be a valid PostgreSQL SELECT statement.
        - The "explanation" should be a brief human-readable summary of what the query is looking for.
        - For relative dates (e.g. 'last week'), use CURRENT_DATE and INTERVAL.
        - If the user asks for anything destructive or unrelated, return { "error": "INVALID_REQUEST" }.

        User Question: "${prompt}"
        `;

        const result = await model.generateContent(systemContext);

        let aiResponse;
        try {
            const responseText = result.response.text();
            aiResponse = JSON.parse(responseText);
        } catch (jsonError) {
            console.error("Gemini failed to return valid JSON. Raw output:", result.response.text());
            return res.status(500).json({ error: "AI Assistant failed to generate a valid response structure. Try again." });
        }

        if (aiResponse.error === "INVALID_REQUEST") {
            return res.status(400).json({
                answer: "I couldn't map that to our database. Try asking about sales, stock levels, or product performance.",
                error: "Invalid request detected by AI."
            });
        }

        const sql = aiResponse.sql;

        // Apply Security Guardrails
        try {
            validateSQL(sql);
        } catch (securityError) {
            console.error("SQL Security Blocked:", securityError.message);
            return res.status(403).json({ error: securityError.message });
        }

        // Execute the safe query
        let dbResult;
        try {
            dbResult = await pool.query(sql);
        } catch (dbError) {
            console.error("AI-Generated SQL execution failed. Query:", sql);
            console.error("Database error message:", dbError.message);
            return res.status(500).json({ error: `Database failed to execute AI query: ${dbError.message}` });
        }

        // Efficiency Tip: We could do a second summary call based on DATA,
        // but for cost-effectiveness, we'll use the AI's initial explanation
        // combined with the data count for a fast response.

        let answer = aiResponse.explanation;
        if (dbResult.rows.length === 0) {
            answer = "I found no records matching your request.";
        } else if (dbResult.rows.length === 1 && Object.values(dbResult.rows[0])[0] !== null) {
            // If it's a single value (like a count or sum), use it in the answer
            const val = Object.values(dbResult.rows[0])[0];
            answer = `The result is ${val}. (${aiResponse.explanation})`;
        }

        res.json({
            answer,
            data: dbResult.rows,
            query: sql
        });

    } catch (error) {
        // Log detailed error for the developer to see in terminal
        console.error("AI Assistant refined error:", error);

        let userErrorMessage = "An unexpected error occurred in the AI Engine.";

        if (error.message.includes("API key")) {
            userErrorMessage = "The provided GEMINI_API_KEY is invalid. Please double check the key in your .env file.";
        } else if (error.message.includes("404") || error.message.includes("not found")) {
            userErrorMessage = "Model Error: The model 'gemini-1.5-flash' was not found. If your key is new, it may take a few minutes to activate, or you may need to enable the 'Generative Language API' in Google Cloud Console.";
        } else if (error.message.includes("fetch failed") || error.message.includes("ENOTFOUND")) {
            userErrorMessage = "Backend could not connect to Google AI services. Please check server internet connection.";
        } else {
            userErrorMessage = `AI Error Details: ${error.message}`;
        }

        res.status(500).json({ error: userErrorMessage });
    }
};
