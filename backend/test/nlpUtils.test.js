const { extractNumber, clamp, resolvePeriod } = require('../src/modules/ai/nlp.utils');

describe('NLP Utils', () => {
    test('extractNumber should pull the first integer', () => {
        expect(extractNumber('Show top 5 products', 10)).toBe(5);
        expect(extractNumber('Products with stock below 20', 3)).toBe(20);
        expect(extractNumber('All products', 7)).toBe(7);
    });

    test('clamp should restrict value to range', () => {
        expect(clamp(5, 1, 10)).toBe(5);
        expect(clamp(0, 1, 10)).toBe(1);
        expect(clamp(100, 1, 10)).toBe(10);
    });

    test('resolvePeriod should identify time phrases', () => {
        expect(resolvePeriod('Sales from yesterday').label).toBe('yesterday');
        expect(resolvePeriod("What were today's sales?").label).toBe('today');
        expect(resolvePeriod('Sales for last week').label).toBe('the last 7 days');
        expect(resolvePeriod('Show everything').label).toBe('all available data');
    });
});
