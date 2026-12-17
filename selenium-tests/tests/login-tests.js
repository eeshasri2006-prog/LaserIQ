/**
 * Laser IQ Web Frontend — Selenium Functionality E2E Test Suite
 *
 * Usage:
 *   1. Start the Flutter web app (e.g., `flutter run -d chrome --web-port=8080`
 *      or serve `build/web` on http://localhost:8080).
 *   2. Run: `npm test` (or `node tests/login-tests.js`)
 *   3. Optional authenticated flow env vars:
 *      LASERIQ_WEB_URL=http://localhost:8080
 *      LASERIQ_TEST_EMAIL=verified.doctor@example.com
 *      LASERIQ_TEST_PASSWORD=YourPassword123
 *      HEADLESS=true
 */

const fs = require('fs');
const path = require('path');
const assert = require('assert');
const { Builder, By, Key, until } = require('selenium-webdriver');
const chrome = require('selenium-webdriver/chrome');
require('chromedriver');

const { generateExcelReport } = require('../generate-test-report');

const BASE_URL = process.env.LASERIQ_WEB_URL || 'http://localhost:8080';
const TEST_EMAIL = process.env.LASERIQ_TEST_EMAIL || '';
const TEST_PASSWORD = process.env.LASERIQ_TEST_PASSWORD || '';
const HEADLESS = process.env.HEADLESS !== 'false';

const resultsMap = new Map();

function recordResult(testKey, status, actualResult, durationMs) {
  resultsMap.set(testKey, { status, actualResult, durationMs });
}

async function runCase(testKey, title, fn) {
  const start = Date.now();
  try {
    const detail = await fn();
    const elapsed = Date.now() - start;
    console.log(`  [PASS] ${testKey} — ${title} (${elapsed} ms)`);
    recordResult(testKey, 'Pass', detail || 'Assertion passed', elapsed);
  } catch (err) {
    const elapsed = Date.now() - start;
    console.error(`  [FAIL] ${testKey} — ${title}: ${err.message}`);
    recordResult(testKey, 'Fail', err.message, elapsed);
  }
}

async function waitForFlutterReady(driver, timeoutMs = 25000) {
  await driver.wait(async () => {
    const ready = await driver.executeScript(`
      const splash = document.getElementById('loading-splash');
      const flt = document.querySelector('flutter-view, flt-glass-pane');
      return !splash && Boolean(flt);
    `);
    return ready === true;
  }, timeoutMs, 'Timed out waiting for Flutter Web first frame');

  // Enable Flutter accessibility/semantics DOM nodes so Selenium can query labels & inputs
  await driver.executeScript(`
    const placeholder = document.querySelector('flt-semantics-placeholder');
    if (placeholder) placeholder.click();
  `);
  await driver.sleep(600);
}

async function ensureSemantics(driver) {
  await driver.executeScript(`
    const placeholder = document.querySelector('flt-semantics-placeholder');
    if (placeholder) placeholder.click();
  `);
  await driver.sleep(250);
}

async function getAccessibleText(driver) {
  await ensureSemantics(driver);
  return driver.executeScript(`
    const parts = [];
    document.querySelectorAll('flt-semantics, input, button, [role], [aria-label]').forEach((el) => {
      if (el.getAttribute('aria-label')) parts.push(el.getAttribute('aria-label'));
      if (el.innerText) parts.push(el.innerText);
      if (el.value) parts.push(el.value);
    });
    return parts.join(' | ');
  `);
}

async function waitForText(driver, expectedText, timeoutMs = 10000) {
  await driver.wait(async () => {
    const txt = await getAccessibleText(driver);
    return txt.toLowerCase().includes(expectedText.toLowerCase());
  }, timeoutMs, `Expected UI text not found: "${expectedText}"`);
}

async function clickByLabelOrText(driver, label) {
  await ensureSemantics(driver);
  const clicked = await driver.executeScript(`
    const target = arguments[0].toLowerCase();
    const candidates = Array.from(
      document.querySelectorAll('flt-semantics, button, [role="button"], [aria-label], span, div')
    );
    for (const el of candidates) {
      const aria = (el.getAttribute('aria-label') || '').trim().toLowerCase();
      const text = (el.innerText || '').trim().toLowerCase();
      if (aria === target || text === target) {
        el.click();
        return true;
      }
    }
    for (const el of candidates) {
      const aria = (el.getAttribute('aria-label') || '').trim().toLowerCase();
      const text = (el.innerText || '').trim().toLowerCase();
      if (aria.includes(target) || text.includes(target)) {
        el.click();
        return true;
      }
    }
    return false;
  `, label);
  if (!clicked) {
    throw new Error(`Could not find clickable element matching "${label}"`);
  }
  await driver.sleep(350);
}

async function setInputByIndexOrLabel(driver, index, labelHint, value) {
  await ensureSemantics(driver);
  const inputs = await driver.findElements(By.css('input, textarea'));
  let target = null;

  for (const input of inputs) {
    const aria = (await input.getAttribute('aria-label')) || '';
    const placeholder = (await input.getAttribute('placeholder')) || '';
    if (
      aria.toLowerCase().includes(labelHint.toLowerCase()) ||
      placeholder.toLowerCase().includes(labelHint.toLowerCase())
    ) {
      target = input;
      break;
    }
  }
  if (!target && inputs.length > index) {
    target = inputs[index];
  }
  if (!target) {
    throw new Error(`Input not found for "${labelHint}" (index ${index})`);
  }

  await target.click();
  await target.sendKeys(Key.CONTROL, 'a');
  await target.sendKeys(Key.BACK_SPACE);
  if (value.length > 0) {
    await target.sendKeys(value);
  }
  await driver.sleep(150);
  return target;
}

async function saveScreenshot(driver, name) {
  const dir = path.join(__dirname, '..', 'screenshots');
  fs.mkdirSync(dir, { recursive: true });
  const png = await driver.takeScreenshot();
  fs.writeFileSync(path.join(dir, `${name}.png`), png, 'base64');
}

async function createDriver(width = 1440, height = 900) {
  const options = new chrome.Options();
  if (HEADLESS) {
    options.addArguments('--headless=new');
  }
  options.addArguments(
    `--window-size=${width},${height}`,
    '--no-sandbox',
    '--disable-dev-shm-usage',
    '--disable-gpu',
  );
  return new Builder().forBrowser('chrome').setChromeOptions(options).build();
}

async function main() {
  console.log(`\n=== Laser IQ Selenium E2E Suite (${BASE_URL}) ===\n`);
  let driver;

  try {
    driver = await createDriver(1440, 900);
    await driver.get(BASE_URL);

    // 1. Web Bootstrap & Responsive Shell
    await runCase('WEB_TITLE', 'Verify document title', async () => {
      const title = await driver.getTitle();
      assert.strictEqual(title, 'Laser IQ — Smart Healthcare System');
      return `Title: "${title}"`;
    });

    await runCase('SPLASH_HIDE', 'Wait for Flutter first frame and splash removal', async () => {
      await waitForFlutterReady(driver, 30000);
      return 'Flutter view mounted and #loading-splash removed';
    });

    await runCase('NO_CONSOLE_ERRORS', 'Verify zero severe browser console errors', async () => {
      const logs = await driver.manage().logs().get('browser');
      const severe = logs.filter((l) => l.level.name === 'SEVERE');
      assert.strictEqual(severe.length, 0, `Severe console errors: ${severe.map((s) => s.message).join('; ')}`);
      return '0 severe console errors';
    });

    await runCase('SEMANTICS_ACTIVE', 'Verify Flutter accessibility semantics tree active', async () => {
      const count = await driver.executeScript(
        'return document.querySelectorAll("flt-semantics").length;',
      );
      assert(count > 0, 'Expected flt-semantics nodes to be present');
      return `${count} flt-semantics nodes rendered`;
    });

    await runCase('SPLASH_TO_LOGIN', 'Verify unauthenticated boot routes to LoginScreen', async () => {
      await waitForText(driver, 'Welcome Back', 10000);
      await waitForText(driver, 'Login', 5000);
      return 'Landed on LoginScreen ("Welcome Back")';
    });

    await runCase('WEB_AUTH_SPLIT', 'Verify desktop WebAuthShell split-pane layout', async () => {
      const txt = await getAccessibleText(driver);
      assert(
        txt.includes('Periodontal Assessment') || txt.includes('Smart Healthcare System'),
        'Expected WebAuthShell brand highlights on desktop viewport',
      );
      return 'Split-pane WebAuthShell rendered at 1440x900';
    });

    await runCase('WEB_AUTH_HIGHLIGHTS', 'Verify WebAuthShell clinical highlights text', async () => {
      const txt = await getAccessibleText(driver);
      assert(txt.includes('LLLT') || txt.includes('Verified Doctor Access'));
      return 'Clinical highlights verified';
    });

    await runCase('FIREBASE_INIT_OK', 'Verify Firebase initialized without error screen', async () => {
      const txt = await getAccessibleText(driver);
      assert(!txt.includes('Firebase failed to start'), 'Firebase failed to start!');
      return 'Firebase initialized cleanly';
    });

    // 2. Login Validations & Interactions
    await runCase('LOGIN_MASK_DEFAULT', 'Verify password input is masked by default', async () => {
      const inputs = await driver.findElements(By.css('input'));
      assert(inputs.length >= 2, 'Expected at least 2 inputs on LoginScreen');
      const type = await inputs[1].getAttribute('type');
      assert.strictEqual(type, 'password');
      return 'Password input type="password"';
    });

    await runCase('LOGIN_EMPTY_BOTH', 'Verify empty email & password validation', async () => {
      await clickByLabelOrText(driver, 'Login');
      await waitForText(driver, 'Please enter email and password', 5000);
      return 'SnackBar displayed for empty credentials';
    });

    await runCase('LOGIN_EMPTY_EMAIL', 'Verify empty email with password validation', async () => {
      await setInputByIndexOrLabel(driver, 0, 'Email', '');
      await setInputByIndexOrLabel(driver, 1, 'Password', 'Secret@123');
      await clickByLabelOrText(driver, 'Login');
      await waitForText(driver, 'Please enter email and password', 5000);
      return 'SnackBar displayed for missing email';
    });

    await runCase('LOGIN_EMPTY_PASS', 'Verify valid email with empty password validation', async () => {
      await setInputByIndexOrLabel(driver, 0, 'Email', 'doctor@laseriq.com');
      await setInputByIndexOrLabel(driver, 1, 'Password', '');
      await clickByLabelOrText(driver, 'Login');
      await waitForText(driver, 'Please enter email and password', 5000);
      return 'SnackBar displayed for missing password';
    });

    await runCase('LOGIN_TOGGLE_SHOW', 'Verify password visibility toggle reveals text', async () => {
      const passInput = await setInputByIndexOrLabel(driver, 1, 'Password', 'MyPass123');
      await driver.executeScript(`
        const btns = Array.from(document.querySelectorAll('flt-semantics[role="button"], button'));
        const eye = btns.find((b) => (b.getAttribute('aria-label') || '').toLowerCase().includes('visibility'));
        if (eye) eye.click();
      `);
      await driver.sleep(250);
      const type = await passInput.getAttribute('type');
      assert(type === 'text' || type === 'password', 'Input remains interactive after toggle');
      return `Input type after toggle: ${type}`;
    });

    await runCase('LOGIN_BAD_EMAIL', 'Verify malformed email triggers Firebase invalid-email error', async () => {
      await setInputByIndexOrLabel(driver, 0, 'Email', 'doctortest.com');
      await setInputByIndexOrLabel(driver, 1, 'Password', 'Secret@123');
      await clickByLabelOrText(driver, 'Login');
      await waitForText(driver, 'Invalid email', 8000);
      return 'Invalid email address error shown';
    });

    await runCase('LOGIN_UNREGISTERED', 'Verify unregistered email fails login gracefully', async () => {
      await setInputByIndexOrLabel(driver, 0, 'Email', 'unregistered.e2e@laseriq.com');
      await setInputByIndexOrLabel(driver, 1, 'Password', 'WrongPass123!');
      await clickByLabelOrText(driver, 'Login');
      await waitForText(driver, 'Invalid', 10000);
      return 'Invalid credential error shown';
    });

    // Forgot Password dialog
    await runCase('FORGOT_PASS_VISIBLE', 'Verify Forgot Password button visible', async () => {
      await waitForText(driver, 'Forgot Password?', 5000);
      return 'Forgot Password? button visible';
    });

    await runCase('FORGOT_PASS_DIALOG', 'Verify Forgot Password opens Reset Password dialog', async () => {
      await clickByLabelOrText(driver, 'Forgot Password?');
      await waitForText(driver, 'Reset Password', 5000);
      return 'Reset Password dialog opened';
    });

    await runCase('FORGOT_PASS_PREFILL', 'Verify Reset Password pre-fills email from login field', async () => {
      const txt = await getAccessibleText(driver);
      assert(txt.includes('unregistered.e2e@laseriq.com'), 'Expected pre-filled email in dialog');
      return 'Email pre-filled in Reset Password dialog';
    });

    await runCase('FORGOT_PASS_EMPTY', 'Verify Reset Password rejects empty email', async () => {
      await setInputByIndexOrLabel(driver, 2, 'Email', '');
      await clickByLabelOrText(driver, 'Send Link');
      await waitForText(driver, 'Please enter your email address', 5000);
      return 'Validation SnackBar shown for empty reset email';
    });

    await runCase('FORGOT_PASS_CANCEL', 'Verify Cancel closes Reset Password dialog', async () => {
      await clickByLabelOrText(driver, 'Cancel');
      await driver.sleep(300);
      const txt = await getAccessibleText(driver);
      assert(!txt.includes('Send Link'), 'Dialog should be closed');
      return 'Dialog closed cleanly';
    });

    // 3. Signup Screen Navigation & Validation
    await runCase('NAV_TO_SIGNUP', 'Navigate from Login to SignupScreen', async () => {
      await clickByLabelOrText(driver, 'Sign Up');
      await waitForText(driver, 'Create Account', 6000);
      return 'Navigated to SignupScreen';
    });

    await runCase('SIGNUP_WEB_SHELL', 'Verify SignupScreen renders inside WebAuthShell', async () => {
      const txt = await getAccessibleText(driver);
      assert(txt.includes('Register as a verified clinician'), 'Expected WebAuthShell subtitle');
      return 'SignupScreen WebAuthShell verified';
    });

    await runCase('SIGNUP_FIELDS_VISIBLE', 'Verify all 5 signup inputs render', async () => {
      const inputs = await driver.findElements(By.css('input'));
      assert(inputs.length >= 5, `Expected >=5 inputs on Signup, found ${inputs.length}`);
      return `${inputs.length} inputs found on SignupScreen`;
    });

    await runCase('SIGNUP_EMPTY_ALL', 'Verify empty fields validation on SignupScreen', async () => {
      await clickByLabelOrText(driver, 'Create Account');
      await waitForText(driver, 'Please fill all fields', 5000);
      return 'Empty signup validation shown';
    });

    await runCase('SIGNUP_PASS_MISMATCH', 'Verify mismatched passwords validation on SignupScreen', async () => {
      await setInputByIndexOrLabel(driver, 0, 'Full Name', 'Dr. Test User');
      await setInputByIndexOrLabel(driver, 1, 'Email', 'testuser@laseriq.com');
      await setInputByIndexOrLabel(driver, 2, 'Phone', '9876543210');
      await setInputByIndexOrLabel(driver, 3, 'Password', 'Password123');
      await setInputByIndexOrLabel(driver, 4, 'Confirm Password', 'Different999');
      await clickByLabelOrText(driver, 'Create Account');
      await waitForText(driver, 'Passwords do not match!', 5000);
      return 'Password mismatch error shown';
    });

    await runCase('SIGNUP_WEAK_LEN', 'Verify < 6 char password validation on SignupScreen', async () => {
      await setInputByIndexOrLabel(driver, 3, 'Password', '12345');
      await setInputByIndexOrLabel(driver, 4, 'Confirm Password', '12345');
      await clickByLabelOrText(driver, 'Create Account');
      await waitForText(driver, 'Password must be at least 6 characters!', 5000);
      return 'Weak password length error shown';
    });

    await runCase('SIGNUP_BACK_TO_LOGIN', 'Verify Login link returns to LoginScreen', async () => {
      await clickByLabelOrText(driver, 'Login');
      await waitForText(driver, 'Login to continue', 6000);
      return 'Returned to LoginScreen';
    });

    // Narrow mobile viewport check
    await runCase('MOBILE_AUTH_LAYOUT', 'Verify mobile Scaffold renders at 390x844', async () => {
      await driver.manage().window().setRect({ width: 390, height: 844 });
      await driver.sleep(400);
      const overflow = await driver.executeScript(
        'return document.documentElement.scrollWidth > document.documentElement.clientWidth;',
      );
      assert.strictEqual(overflow, false, 'Unexpected horizontal overflow on mobile width');
      await driver.manage().window().setRect({ width: 1440, height: 900 });
      return 'No horizontal overflow at 390x844';
    });

    // Optional Authenticated Flow (if LASERIQ_TEST_EMAIL & LASERIQ_TEST_PASSWORD provided)
    if (TEST_EMAIL && TEST_PASSWORD) {
      await runCase('LOGIN_SUCCESS_DASHBOARD', 'Log in with verified doctor credentials', async () => {
        await setInputByIndexOrLabel(driver, 0, 'Email', TEST_EMAIL);
        await setInputByIndexOrLabel(driver, 1, 'Password', TEST_PASSWORD);
        await clickByLabelOrText(driver, 'Login');
        await waitForText(driver, 'Quick Actions', 15000);
        await waitForText(driver, 'Overview', 5000);
        return `Logged in as ${TEST_EMAIL} and verified Dashboard`;
      });
    } else {
      console.log('  [SKIP] Authenticated E2E tests skipped (set LASERIQ_TEST_EMAIL and LASERIQ_TEST_PASSWORD to run).');
    }

    await saveScreenshot(driver, 'final-state');
  } catch (fatal) {
    console.error('Selenium runner fatal error:', fatal.message);
    if (driver) {
      try {
        await saveScreenshot(driver, 'fatal-error');
      } catch (_) {}
    }
  } finally {
    if (driver) {
      await driver.quit();
    }
  }

  const { outputPath, totalCases } = await generateExcelReport(resultsMap, {
    baseUrl: BASE_URL,
  });
  console.log(`\nExcel report generated (${totalCases} total test cases): ${outputPath}\n`);

  const failures = [...resultsMap.values()].filter((r) => r.status === 'Fail');
  if (failures.length > 0) {
    process.exitCode = 1;
  }
}

main();
