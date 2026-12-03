const { embedText, cosineSimilarity } = require('./embedding.service');
const queryTemplates = require('./queryTemplates');

const ROLE_VISIBILITY = {
    owner: ['owner', 'store_manager'],
    store_manager: ['store_manager'],
};

const MIN_CONFIDENCE = 0.45;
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
