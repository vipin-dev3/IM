const aiService = require('../services/aiService');
const pool = require("../db/pool");
const { validateSQL } = require("../middleware/sqlValidator");
const fs = require('fs');
const path = require('path');

// Ensure log directory exists (handled by task runner, but good to have)
const logDir = path.join(__dirname, '../../logs');
if (!fs.existsSync(logDir)) {
    fs.mkdirSync(logDir, { recursive: true });
}

const logFilePath = path.join(logDir, 'ai_queries.log');

/**
 * Logs AI generated SQL queries to a file.
 */
function logAIQuery(prompt, sql, store_id) {
    const logEntry = `[${new Date().toISOString()}] Store: ${store_id} | Prompt: ${prompt} | SQL: ${sql}\n`;
    fs.appendFile(logFilePath, logEntry, (err) => {
        if (err) console.error("Failed to log AI query:", err);
    });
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
                answer: "I couldn't quite map that to our database. Try rephrasing your question to look for specific metrics like 'sales last week' or 'current stock level'.",
                error: "Invalid request detected."
            });
        }

        const sql = aiResponse.sql;

        // Security Guardrail: Validate SQL
        try {
            validateSQL(sql);
        } catch (securityError) {
            console.error("SQL Security Violation:", securityError.message, "SQL:", sql);
            return res.status(403).json({ error: securityError.message });
        }

        // Log the query
        logAIQuery(prompt, sql, store_id);

        // Execution with Timeout Guardrail
        const client = await pool.connect();
        try {
            // Set a 5 second timeout for this session/statement
            await client.query("SET statement_timeout = 5000");
            const dbResult = await client.query(sql);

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
        } catch (dbError) {
            console.error("AI Database Query Error:", dbError.message);
            if (dbError.code === '57014') { // PostgreSQL query_canceled (timeout)
                return res.status(504).json({ error: "The query took too long to execute. Try a more specific question." });
            }
            throw dbError;
        } finally {
            client.release();
        }

    } catch (error) {
        console.error("AI Controller Error:", error.message);
        res.status(500).json({ error: "An error occurred while processing your request with Groq AI." });
    }
};

exports.handleProductSuggestion = async (req, res) => {
    const { productName } = req.body;
    if (!productName) return res.status(400).json({ error: "Product name is required for suggestion." });

    if (!process.env.GROQ_API_KEY) {
        return res.status(503).json({ error: "AI Assistant is not configured." });
    }

    try {
        const suggestion = await aiService.suggestProductFields(productName);
        res.json(suggestion);
    } catch (error) {
        console.error("AI Suggestion Error:", error.message);
        res.status(500).json({ error: "Failed to get product suggestions from Groq AI." });
    }
};
