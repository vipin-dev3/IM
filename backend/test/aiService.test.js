const aiService = require('../src/modules/ai/ai.service');

jest.mock('../src/modules/ai/retrieval.service', () => ({
    matchTemplate: jest.fn().mockResolvedValue({
        template: {
            buildSql: () => 'SELECT * FROM products',
            buildContext: () => 'Showing all products',
            chartable: false,
        },
    }),
}));

describe('AI Service (Rule-based)', () => {
    test('generateSqlFromNL returns valid structure for simple prompt', async () => {
        const response = await aiService.generateSqlFromNL('show products', 1);

        expect(response).toHaveProperty('sql');
        expect(response).toHaveProperty('explanation');
        expect(response).toHaveProperty('answer', 'Showing all products');
        expect(response).toHaveProperty('chartable');
    });

    test('analyzeHsnCode correctly guesses categories', async () => {
        const res1 = await aiService.analyzeHsnCode('1234', 'soda drink');
        expect(res1.category).toBe('Beverages');
        expect(res1.uqc).toBe('KGS');

        const res2 = await aiService.analyzeHsnCode('5678', 'laptop charger');
        expect(res2.category).toBe('Electronics');
        expect(res2.uqc).toBe('PCS');
    });

    test('suggestProductFields from product name', async () => {
        const fields = await aiService.suggestProductFields('cotton shirt');
        expect(fields.category).toBe('Apparel & Clothing');
    });
});
