const { embedText, cosineSimilarity } = require('./embeddingService');
const queryTemplates = require('../data/queryTemplates');

// Roles broader than store_manager can also match store_manager-scoped templates.
const ROLE_VISIBILITY = {
    owner: ['owner', 'store_manager'],
    store_manager: ['store_manager'],
};

// Below this similarity score, no template is a confident match --
// trigger graceful degradation instead of guessing.
const MIN_CONFIDENCE = 0.45;

// Cache of embedded example phrases, computed once and reused across
// requests (no external API, so this is just local compute done once).
let exampleEmbeddingsCache = null;

async function getExampleEmbeddings() {
    if (exampleEmbeddingsCache) return exampleEmbeddingsCache;

    const entries = [];
    for (const template of queryTemplates) {
        for (const example of template.examples) {
            entries.push({ template, example, embedding: await embedText(example) });
        }
    }
    exampleEmbeddingsCache = entries;
    return entries;
}

/**
 * Finds the best-matching query template for a question, restricted
 * to templates the requesting user's role is allowed to see.
 * Returns { template, score } or { template: null, score: 0 } if
 * nothing matches confidently.
 */
async function matchTemplate(question, role = 'store_manager') {
    const allowedScopes = ROLE_VISIBILITY[role] || ROLE_VISIBILITY.store_manager;
    const entries = await getExampleEmbeddings();
    const questionEmbedding = await embedText(question);

    let best = { template: null, score: 0 };

    for (const entry of entries) {
        if (!allowedScopes.includes(entry.template.roleScope)) continue;
        const score = cosineSimilarity(questionEmbedding, entry.embedding);
        if (score > best.score) {
            best = { template: entry.template, score };
        }
    }

    if (best.score < MIN_CONFIDENCE) {
        return { template: null, score: best.score };
    }

    return best;
}

module.exports = { matchTemplate };
