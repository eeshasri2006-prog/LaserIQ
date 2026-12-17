# Security Assessment & DevSecOps Automation (`scripts/security/`)

Automated, stack-agnostic security scanning and report generation suite for backend and BaaS repositories.

## Scripts
- `detect-stack.js` — Auto-detects backend frameworks (Spring Boot, Express/NestJS, Django/Flask/FastAPI, Laravel, ASP.NET, Go, Rails, Firebase/Flutter BaaS), auth, ORM, DB, and integrations.
- `discover-endpoints.js` — Extracts REST routes, OpenAPI/GraphQL paths, Firebase Auth/Firestore/Storage resources, and outbound APIs.
- `sast-scan.js` — Scans for hardcoded secrets, injection sinks, insecure mobile/web config, Firebase rules gaps, and ingests Semgrep/Gitleaks outputs.
- `dast-scan.js` — Non-destructive, detection-only live API scanner (headers, CORS, unauthenticated/tampered JWT checks, error leakage).
- `generate-security-reports.js` — Produces `Vulnerability Test Results/security-review.md`, `executive-summary.md`, `dependency-report.md`, `endpoint-inventory.xlsx`, and `findings.xlsx` (4 sheets each).
- `check-critical-gate.js` — CI gate exiting with code `1` only when `Critical > 0`.

## Local Execution

```powershell
cd scripts\security
npm install
cd ..\..

mkdir .security-tmp -Force
node scripts\security\detect-stack.js . .security-tmp
node scripts\security\discover-endpoints.js . .security-tmp
node scripts\security\sast-scan.js . .security-tmp
node scripts\security\dast-scan.js "" .security-tmp
node scripts\security\generate-security-reports.js . .security-tmp
```

To run optional live non-destructive DAST checks:
```powershell
$env:API_BASE_URL="https://your-staging-url.example"
node scripts\security\dast-scan.js $env:API_BASE_URL .security-tmp
```
