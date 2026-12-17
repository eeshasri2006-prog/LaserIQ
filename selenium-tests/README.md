# Laser IQ — Selenium E2E Tests & Excel Report

## Structure
- `tests/login-tests.js` — Selenium WebDriver E2E test suite for the Laser IQ Flutter Web frontend (Login, Password Reset, Sign Up, Responsive Shell, and optional authenticated Dashboard flow).
- `test-cases-catalog.js` — Master catalog of **320** Laser IQ functional, clinical, security, and UI test cases.
- `generate-test-report.js` — Generates `reports/LaserIQ_E2E_Test_Report.xlsx` with a **Summary** sheet (formula-driven totals, module breakdown, priority breakdown) and a **Test Details** sheet.

## Run

1. Install dependencies (if not already installed):
   ```powershell
   cd selenium-tests
   npm install
   ```

2. Generate the 320-case Excel workbook:
   ```powershell
   npm run report
   ```

3. Start the Laser IQ Flutter Web app on port 8080 (in another terminal):
   ```powershell
   flutter run -d chrome --web-port=8080 --dart-define=GEMINI_API_KEY=YOUR_GEMINI_API_KEY
   ```
   *(Or serve `build/web` on `http://localhost:8080`.)*

4. Run the Selenium E2E suite (updates `reports/LaserIQ_E2E_Test_Report.xlsx` with live Pass/Fail results):
   ```powershell
   npm test
   ```
   To also execute the authenticated Dashboard login test:
   ```powershell
   $env:LASERIQ_TEST_EMAIL="doctor@example.com"
   $env:LASERIQ_TEST_PASSWORD="YourPassword"
   npm test
   ```
