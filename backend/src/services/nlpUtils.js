/**
 * Lightweight, deterministic natural-language helpers used to fill in
 * query template parameters -- no external API, no ML model, just
 * plain string/regex logic.
 */

/** Pulls the first integer out of the question, or returns a fallback. */
function extractNumber(question, fallback) {
    const match = question.match(/\d+/);
    if (!match) return fallback;
    const n = parseInt(match[0], 10);
    return Number.isFinite(n) ? n : fallback;
}

function clamp(n, min, max) {
    return Math.max(min, Math.min(max, n));
}

/**
 * Resolves relative-date phrases in the question into a SQL condition
 * generator (parameterized by column name) plus a human-readable label
 * for the "context applied" statement.
 */
function resolvePeriod(question) {
    const q = question.toLowerCase();

    if (q.includes('yesterday')) {
        return { label: 'yesterday', condition: (col) => `${col}::date = CURRENT_DATE - INTERVAL '1 day'` };
    }
    if (q.includes('today')) {
        return { label: 'today', condition: (col) => `${col}::date = CURRENT_DATE` };
    }
    if (q.includes('last week')) {
        return {
            label: 'the last 7 days',
            condition: (col) => `${col} >= CURRENT_DATE - INTERVAL '7 day' AND ${col} < CURRENT_DATE + INTERVAL '1 day'`,
        };
    }
    if (q.includes('this week')) {
        return { label: 'this week', condition: (col) => `${col} >= date_trunc('week', CURRENT_DATE)` };
    }
    if (q.includes('last month')) {
        return {
            label: 'last month',
            condition: (col) =>
                `${col} >= date_trunc('month', CURRENT_DATE - INTERVAL '1 month') AND ${col} < date_trunc('month', CURRENT_DATE)`,
        };
    }
    if (q.includes('this month')) {
        return { label: 'this month', condition: (col) => `${col} >= date_trunc('month', CURRENT_DATE)` };
    }

    return { label: 'all available data', condition: () => '1=1' };
}

module.exports = { extractNumber, clamp, resolvePeriod };
