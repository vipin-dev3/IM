function generateSegment(str, targetLength, preferAcronym = false, extractNumber = false) {
    if (!str) return ''.padEnd(targetLength, 'X').toUpperCase();
    if (extractNumber) {
        const numbers = str.match(/\d+/g);
        if (numbers) {
            const numStr = numbers.join('');
            if (numStr.length >= targetLength) return numStr.substring(0, targetLength);
            return numStr.padStart(targetLength, '0');
        }
    }
    if (preferAcronym && str.trim().includes(' ')) {
        const acronym = str.trim().split(/\s+/).map((w) => w[0]).join('').replace(/[^a-zA-Z]/g, '');
        if (acronym.length >= targetLength) return acronym.substring(0, targetLength).toUpperCase();
    }
    const cleanStr = str.replace(/[^a-zA-Z0-9]/g, '');
    if (cleanStr.length >= targetLength) return cleanStr.substring(0, targetLength).toUpperCase();
    return cleanStr.padEnd(targetLength, 'X').toUpperCase();
}

module.exports = {
    generateSegment,
};
