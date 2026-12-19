import { chromium } from 'playwright';
import { mkdir } from 'fs/promises';

const ARTIFACTS_DIR = '/opt/cursor/artifacts';
const BASE_URL = 'http://localhost:3000';

async function captureScreenshots() {
  await mkdir(ARTIFACTS_DIR, { recursive: true });
  
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    deviceScaleFactor: 2,
  });
  const page = await context.newPage();

  // Landing page
  console.log('Capturing landing page...');
  await page.goto(BASE_URL);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(1000);
  await page.screenshot({ 
    path: `${ARTIFACTS_DIR}/notchi-website-hero.png`,
    fullPage: false
  });

  // Scroll to real screenshots section
  console.log('Capturing real screenshots section...');
  await page.evaluate(() => window.scrollBy(0, 900));
  await page.waitForTimeout(500);
  await page.screenshot({ 
    path: `${ARTIFACTS_DIR}/notchi-website-real-screenshots.png`,
    fullPage: false
  });

  // Scroll to features grid
  console.log('Capturing features grid...');
  await page.evaluate(() => window.scrollBy(0, 800));
  await page.waitForTimeout(500);
  await page.screenshot({ 
    path: `${ARTIFACTS_DIR}/notchi-website-features-grid.png`,
    fullPage: false
  });

  // Corner gestures section
  console.log('Capturing corner gestures section...');
  await page.evaluate(() => window.scrollBy(0, 800));
  await page.waitForTimeout(500);
  await page.screenshot({ 
    path: `${ARTIFACTS_DIR}/notchi-website-gestures-section.png`,
    fullPage: false
  });

  // Media & EQ section
  console.log('Capturing media section...');
  await page.evaluate(() => window.scrollBy(0, 1200));
  await page.waitForTimeout(500);
  await page.screenshot({ 
    path: `${ARTIFACTS_DIR}/notchi-website-media-section.png`,
    fullPage: false
  });

  // Features page
  console.log('Capturing features page...');
  await page.goto(`${BASE_URL}/features`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(1000);
  await page.screenshot({ 
    path: `${ARTIFACTS_DIR}/notchi-website-features-page.png`,
    fullPage: false
  });

  // How it works page
  console.log('Capturing how-it-works page...');
  await page.goto(`${BASE_URL}/how-it-works`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(500);
  await page.screenshot({ 
    path: `${ARTIFACTS_DIR}/notchi-website-how-it-works.png`,
    fullPage: false
  });

  // Docs page
  console.log('Capturing docs page...');
  await page.goto(`${BASE_URL}/docs`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(500);
  await page.screenshot({ 
    path: `${ARTIFACTS_DIR}/notchi-website-docs.png`,
    fullPage: false
  });

  await browser.close();
  console.log('Screenshots captured successfully!');
}

captureScreenshots().catch(console.error);
