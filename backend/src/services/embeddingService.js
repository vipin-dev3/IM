/**
 * Generates text embeddings locally using @xenova/transformers.
 * No external API calls, no per-request cost — the model runs
 * in-process. The model file is downloaded once (from Hugging Face)
 * the first time this runs and cached locally afterwards.
 */

let extractorPromise = null;

async function getExtractor() {
    if (!extractorPromise) {
        // Lazy import: @xenova/transformers is an ESM package.
        extractorPromise = import('@xenova/transformers').then(({ pipeline }) =>
            pipeline('feature-extraction', 'Xenova/all-MiniLM-L6-v2')
        );
    }
    return extractorPromise;
}

/**
 * Embeds a single string into a fixed-length float array (384-dim
 * for all-MiniLM-L6-v2), mean-pooled and normalized.
 */
async function embedText(text) {
    const extractor = await getExtractor();
    const output = await extractor(text, { pooling: 'mean', normalize: true });
    return Array.from(output.data);
}

function cosineSimilarity(a, b) {
    let dot = 0;
    for (let i = 0; i < a.length; i++) {
        dot += a[i] * b[i];
    }
    // Both vectors are already normalized by embedText, so dot product == cosine similarity.
    return dot;
}

module.exports = { embedText, cosineSimilarity };
