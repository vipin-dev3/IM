const aiService = require('../services/aiService');
const pool = require("../db/pool");

function validateSQL(sql) {
    const forbiddenKeywords = [
        "INSERT", "UPDATE", "DELETE", "DROP", "TRUNCATE", "ALTER", "CREATE",
        "GRANT", "REVOKE", "EXEC", "EXECUTE", "MERGE", "CALL"
    ];
    const normalizedSql = sql.trim().toUpperCase();
    if (!normalizedSql.startsWith("SELECT") && !normalizedSql.startsWith("WITH")) {
        throw new Error("Security Violation: Only SELECT queries are allowed.");
    }
    for (const keyword of forbiddenKeywords) {
        const regex = new RegExp(`\\b${keyword}\\b`, "i");
        if (regex.test(sql)) {
            throw new Error(`Security Violation: Forbidden command '${keyword}' detected.`);
        }
    }
    if (sql.includes(";")) {
        throw new Error("Security Violation: Multiple statements are not allowed.");
    }
    return true;
}

exports.handleNaturalLanguageQuery = async (req, res) => {
    const { prompt } = req.body;
    const { store_id } = req.user;
    if (!prompt) return res.status(400).json({ error: "Search prompt is required." });
    if (!process.env.GROQ_API_KEY) {
        return res.status(503).json({ error: "AI Assistant is not configured. GROQ_API_KEY is missing." });
    }
    try {
        const aiResponse = await aiService.generateSqlFromNL(prompt, store_id);
        if (aiResponse.error === "INVALID_REQUEST") {
            return res.status(400).json({
                answer: "I couldn't map that to our database. Try asking about stock levels or sales performance.",
                error: "Invalid request detected."
            });
        }
        const sql = aiResponse.sql;
        try {
            validateSQL(sql);
        } catch (securityError) {
            return res.status(403).json({ error: securityError.message });
        }
        const dbResult = await pool.query(sql);
        let finalAnswer = aiResponse.explanation;
        if (dbResult.rows.length === 0) {
            finalAnswer = "No matching records were found for your request.";
        } else if (dbResult.rows.length === 1 && Object.values(dbResult.rows[0])[0] !== null) {
            const resultValue = Object.values(dbResult.rows[0])[0];
            finalAnswer = `The result is ${resultValue}. (${aiResponse.explanation})`;
        }
        res.json({
            answer: finalAnswer,
            data: dbResult.rows,
            query: sql
        });
    } catch (error) {
        console.error("AI Controller Error:", error.message);
        res.status(500).json({ error: "An error occurred while processing your request with Groq AI." });
    }
};
