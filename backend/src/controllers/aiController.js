const aiService = require('../services/aiService');
const pool = require("../db/readonlyPool");
const { validateSQL } = require("../middleware/sqlValidator");
const fs = require('fs');
const path = require('path');

const logDir = path.join(__dirname, '../../logs');
if (!fs.existsSync(logDir)) {
    fs.mkdirSync(logDir, { recursive: true });
}

const logFilePath = path.join(logDir, 'ai_queries.log');

function logAIQuery(prompt, sql, store_id) {
    const logEntry = `[${new Date().toISOString()}] Store: ${store_id} | Prompt: ${prompt} | SQL: ${sql}\n`;
    fs.appendFile(logFilePath, logEntry, (err) => {
        if (err) console.error("Failed to log AI query:", err);
    });
}

exports.handleNaturalLanguageQuery = async (req, res) => {
    const { prompt } = req.body;
    const { store_id, role } = req.user;

    if (!prompt) return res.status(400).json({ error: "Search prompt is required." });

    try {
        const aiResponse = await aiService.generateSqlFromNL(prompt, store_id, role);

        if (aiResponse.error === "INVALID_REQUEST") {
            return res.status(400).json({
                answer: "I couldn't quite map that to our database. Try rephrasing your question to look for specific metrics like 'sales last week' or 'current stock level'.",
                error: "Invalid request detected."
            });
        }

        const sql = aiResponse.sql;

        // Security Validation
        try {
            validateSQL(sql);
        } catch (securityError) {
            console.error("SQL Security Violation:", securityError.message, "SQL:", sql);
            return res.status(403).json({ error: "The generated query failed security validation." });
        }

        logAIQuery(prompt, sql, store_id);

        // Execution
        const client = await pool.connect();
        try {
            await client.query("SET statement_timeout = 5000");
            const dbResult = await client.query(sql);

            let finalAnswer = aiResponse.answer;
            if (dbResult.rows.length === 0) {
                finalAnswer = "No matching records were found for your request.";
            }

            res.json({
                answer: finalAnswer,
                context: aiResponse.context || null,
                visualType: aiResponse.visualType || (Boolean(aiResponse.chartable) ? 'chart' : 'table'),
                chartable: Boolean(aiResponse.chartable) && dbResult.rows.length > 1,
                data: dbResult.rows,
                query: sql
            });
        } catch (dbError) {
            console.error("AI Database Query Error:", dbError.message);
            if (dbError.code === '57014') {
                return res.status(504).json({ error: "The query took too long to execute." });
            }
            res.status(500).json({ error: "Database execution failed for the generated query." });
        } finally {
            client.release();
        }

    } catch (error) {
        console.error("AI Controller Error:", error.message);
        res.status(500).json({
            error: "An error occurred while processing your request with the AI engine.",
            detail: error.message,
        });
    }
};

exports.handleProductSuggestion = async (req, res) => {
    const { productName } = req.body;
    if (!productName) return res.status(400).json({ error: "Product name is required." });

    try {
        const suggestion = await aiService.suggestProductFields(productName);
        res.json(suggestion);
    } catch (error) {
        console.error("AI Suggestion Error:", error.message);
        res.status(500).json({ error: "Failed to get product suggestions from the AI engine." });
    }
};

