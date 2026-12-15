#!/usr/bin/env node
/**
 * Reproducible screenshot generator for IM (Inventory Management).
 *
 * Serves the built Flutter Web bundle (`build/web`) on a local HTTP port,
 * launches headless Chromium via `backend/node_modules/puppeteer`, enables
 * Flutter Web semantics, dispatches real mouse clicks at element bounds,
 * and saves PNG screenshots to `docs/screenshots/`.
 *
 * Usage:
 *   flutter build web --release --base-href "/"
 *   node docs/generate_screenshots.mjs
 */

import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const require = createRequire(import.meta.url);

const ROOT_DIR = path.resolve(__dirname, '..');
const BUILD_DIR = path.join(ROOT_DIR, 'build', 'web');
const OUT_DIR = path.join(ROOT_DIR, 'docs', 'screenshots');
const PUPPETEER_PATH = path.join(ROOT_DIR, 'backend', 'node_modules', 'puppeteer');

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.wasm': 'application/wasm',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
};

function startStaticServer() {
  return new Promise((resolve, reject) => {
    const server = http.createServer((req, res) => {
      const reqPath = decodeURIComponent((req.url || '/').split('?')[0]);
      const safeRel = reqPath === '/' ? 'index.html' : reqPath.replace(/^\/+/, '');
      let filePath = path.join(BUILD_DIR, safeRel);
      if (!filePath.startsWith(BUILD_DIR) || !fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
        filePath = path.join(BUILD_DIR, 'index.html');
      }
      const ext = path.extname(filePath).toLowerCase();
      res.writeHead(200, { 'Content-Type': MIME_TYPES[ext] || 'application/octet-stream' });
      fs.createReadStream(filePath).pipe(res);
    });
    server.on('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      resolve({ server, port: addr.port });
    });
  });
}

const delay = (ms) => new Promise((r) => setTimeout(r, ms));

async function enableFlutterSemantics(page) {
  await page.evaluate(() => {
    const placeholder = document.querySelector('flt-semantics-placeholder');
    if (placeholder) placeholder.click();
  });
  await delay(1500);
}

async function clickInteractiveByLabel(page, exactOrSubstring, { exact = false } = {}) {
  const target = await page.evaluate((query, useExact) => {
    const nodes = Array.from(
      document.querySelectorAll('[role="button"], button, flt-semantics[role="button"], [aria-label]')
    );
    for (const el of nodes) {
      const label = (el.getAttribute('aria-label') || el.textContent || '').trim();
      const matched = useExact
        ? label.toLowerCase() === query.toLowerCase()
        : label.toLowerCase().includes(query.toLowerCase());
      if (matched) {
        const rect = el.getBoundingClientRect();
        if (rect.width > 0 && rect.height > 0) {
          return { label, x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 };
        }
      }
    }
    return null;
  }, exactOrSubstring, exact);

  if (!target) {
    throw new Error(`Could not find interactive element matching "${exactOrSubstring}"`);
  }
  await page.mouse.click(target.x, target.y);
  await delay(1800);
  return target.label;
}

async function waitForSemanticText(page, substring, timeoutMs = 15000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    const found = await page.evaluate((text) => {
      const bodyText = Array.from(document.querySelectorAll('flt-semantics'))
        .map((n) => n.getAttribute('aria-label') || n.textContent || '')
        .join(' ');
      return bodyText.toLowerCase().includes(text.toLowerCase());
    }, substring);
    if (found) return true;
    await delay(400);
  }
  throw new Error(`Timed out waiting for semantic text "${substring}"`);
}

async function main() {
  if (!fs.existsSync(path.join(BUILD_DIR, 'index.html'))) {
    console.error(`Missing Flutter web build at ${BUILD_DIR}. Run: flutter build web --release --base-href "/"`);
    process.exit(1);
  }
  if (!fs.existsSync(PUPPETEER_PATH)) {
    console.error(`Missing puppeteer at ${PUPPETEER_PATH}. Run: npm --prefix backend ci`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const puppeteer = require(PUPPETEER_PATH);
  const { server, port } = await startStaticServer();
  const url = `http://127.0.0.1:${port}/`;

  let browser;
  try {
    browser = await puppeteer.launch({
      headless: true,
      args: ['--no-sandbox', '--disable-setuid-sandbox'],
    });
    const page = await browser.newPage();
    await page.setViewport({ width: 1440, height: 900, deviceScaleFactor: 1 });

    await page.goto(url, { waitUntil: 'networkidle2', timeout: 60000 });
    await delay(3500);
    await enableFlutterSemantics(page);
    await waitForSemanticText(page, 'Explore Live Demo');

    await page.screenshot({ path: path.join(OUT_DIR, 'landing_light.png') });
    console.log('Saved docs/screenshots/landing_light.png');

    await clickInteractiveByLabel(page, 'Explore Live Demo');
    await waitForSemanticText(page, 'Executive Command Center');
    await delay(1000);
    await page.screenshot({ path: path.join(OUT_DIR, 'dashboard_light.png') });
    console.log('Saved docs/screenshots/dashboard_light.png');

    await clickInteractiveByLabel(page, 'Billing Desk');
    await delay(1200);
    await page.screenshot({ path: path.join(OUT_DIR, 'billing_desk_light.png') });
    console.log('Saved docs/screenshots/billing_desk_light.png');

    await clickInteractiveByLabel(page, 'Product Catalog');
    await delay(1200);
    await page.screenshot({ path: path.join(OUT_DIR, 'catalog_light.png') });
    console.log('Saved docs/screenshots/catalog_light.png');
  } finally {
    if (browser) await browser.close();
    server.close();
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
