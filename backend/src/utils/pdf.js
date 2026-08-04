const puppeteer = require('puppeteer');

/**
 * Generates a PDF from HTML content using Puppeteer.
 * @param {string} html - The HTML content to render.
 * @param {object} options - PDF options (e.g., format, margin).
 * @returns {Promise<Buffer>} - The generated PDF as a buffer.
 */
async function generatePdfFromHtml(html, options = {}) {
    let browser;
    try {
        browser = await puppeteer.launch({
            headless: 'new',
            args: ['--no-sandbox', '--disable-setuid-sandbox']
        });
        const page = await browser.newPage();

        // Set content and wait for it to be loaded
        await page.setContent(html, { waitUntil: 'networkidle0' });

        const pdfBuffer = await page.pdf({
            format: options.format || 'A4',
            margin: options.margin || {
                top: '20px',
                right: '20px',
                bottom: '20px',
                left: '20px'
            },
            printBackground: true,
            ...options
        });

        return pdfBuffer;
    } catch (error) {
        console.error('Error generating PDF:', error);
        throw error;
    } finally {
        if (browser) {
            await browser.close();
        }
    }
}

module.exports = {
    generatePdfFromHtml
};
