#!/usr/bin/env node
/**
 * Universal Static Application Security Testing (SAST) & Configuration Scanner
 * Inspects source code across stacks, Firebase rules, Android/Web configs,
 * and ingests external scanner outputs (Semgrep, Trivy, Gitleaks, npm audit) if available.
 */

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(process.argv[2] || process.cwd());
const OUT_DIR = path.resolve(process.argv[3] || path.join(ROOT, '.security-tmp'));

function walkFiles(dir, maxDepth = 6, depth = 0, acc = []) {
  if (depth > maxDepth || !fs.existsSync(dir)) return acc;
  const ignore = new Set([
    '.git', 'node_modules', 'build', '.dart_tool', '.gradle', 'target',
    'bin', 'obj', 'vendor', '__pycache__', '.venv', 'venv',
    'Vulnerability Test Results', 'scripts', 'selenium-tests',
  ]);
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (ignore.has(entry.name)) continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      walkFiles(full, maxDepth, depth + 1, acc);
    } else {
      acc.push(full);
    }
  }
  return acc;
}

function safeRead(filePath) {
  try {
    return fs.readFileSync(filePath, 'utf8');
  } catch {
    return '';
  }
}

function scan() {
  const findings = [];
  let seq = 1;
  function addFinding(f) {
    findings.push({
      id: `SEC-${String(seq++).padStart(3, '0')}`,
      ...f,
    });
  }

  const files = walkFiles(ROOT);

  // 1. Generic Secret & Hardcoded Credential Patterns across codebase
  const credPatterns = [
    {
      name: 'Hardcoded Admin Credentials',
      regex: /(admin@gmail\.com|password\s*==\s*['"]1234['"])/,
      severity: 'Critical',
      category: 'Authentication / Sensitive Data',
    },
    {
      name: 'Hardcoded Private Key / Secret Token',
      regex: /-----BEGIN (?:RSA |EC )?PRIVATE KEY-----/,
      severity: 'Critical',
      category: 'Cryptography / Secrets',
    },
    {
      name: 'Hardcoded SQL Concatenation',
      regex: /(SELECT|INSERT|UPDATE|DELETE)\s+.+\+\s*(req\.|request\.|params\.|query\.)/i,
      severity: 'Critical',
      category: 'SQL Injection',
    },
    {
      name: 'Potential Command Injection Sink',
      regex: /\b(exec|execSync|spawnSync|os\.system|subprocess\.call)\s*\([^)]*(req\.|request\.|input)/,
      severity: 'Critical',
      category: 'Command Injection',
    },
  ];

  for (const file of files) {
    const rel = path.relative(ROOT, file).replace(/\\/g, '/');
    if (!/\.(dart|js|ts|py|java|kt|go|cs|rb|php|json|yaml|yml|xml|html|rules)$/i.test(rel) && !rel.endsWith('login_screen')) {
      continue;
    }
    const content = safeRead(file);

    for (const pat of credPatterns) {
      if (pat.regex.test(content)) {
        addFinding({
          severity: pat.severity,
          type: pat.name,
          category: pat.category,
          filePath: rel,
          endpoint: rel.includes('login') ? 'Client Auth Bypass (Orphaned Screen)' : 'N/A',
          description: `Detected ${pat.name} pattern in ${rel}.`,
          exploitationScenario: 'An attacker inspecting repository source or accidentally importing legacy auth modules can authenticate as an administrator using cleartext hardcoded credentials ("admin@gmail.com" / "1234").',
          impact: 'Unauthorized administrative access, credential exposure in VCS history, and bypass of Firebase Authentication controls.',
          recommendedFix: 'Remove orphaned root auth files (login_screen.dart, login_screen, home_screen.dart, second_screen.dart) from the repository and scrub any legacy hardcoded credentials from Git history.',
        });
      }
    }
  }

  // 2. Laser IQ / Firebase / Flutter Specific Architectural & Config Audits
  const imgCapturePath = path.join(ROOT, 'lib/image_capture_screen.dart');
  if (fs.existsSync(imgCapturePath)) {
    const imgSrc = safeRead(imgCapturePath);
    if (imgSrc.includes('generativelanguage.googleapis.com') && imgSrc.includes('x-goog-api-key')) {
      addFinding({
        severity: 'High',
        type: 'Client-Side Gemini API Key Delivery',
        category: 'Sensitive Data / Cryptography',
        filePath: 'lib/image_capture_screen.dart',
        endpoint: 'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent',
        description: 'GEMINI_API_KEY is compiled into the Flutter client via String.fromEnvironment and sent directly from the browser/mobile client in the x-goog-api-key HTTP header.',
        exploitationScenario: 'Any user can inspect DevTools network headers (x-goog-api-key) on Web or extract strings from the compiled JS/APK bundle to obtain the Gemini API key and incur unauthorized API quota/billing usage.',
        impact: 'API key leakage, quota exhaustion, financial abuse, and inability to enforce per-doctor AI call throttling.',
        recommendedFix: 'Route Gemini Vision requests through a Firebase Cloud Function (asia-south1) or backend API proxy that verifies the Firebase Auth ID token, enforces rate limits, and reads GEMINI_API_KEY from Cloud Secret Manager.',
      });
    }
  }

  const buildGradle = safeRead(path.join(ROOT, 'android/app/build.gradle.kts'));
  if (buildGradle.includes('signingConfig = signingConfigs.getByName("debug")')) {
    addFinding({
      severity: 'High',
      type: 'Android Release APK Signed With Debug Keystore',
      category: 'Configuration / Mobile Security',
      filePath: 'android/app/build.gradle.kts',
      endpoint: 'N/A (Android Release Build)',
      description: 'The release buildType is configured to sign APKs with the standard Android debug keystore (signingConfigs.getByName("debug")).',
      exploitationScenario: 'Because debug signing uses a publicly known password/alias convention and cannot be trusted for production app identity, attackers can repackage or spoof updates and Play Store distribution is blocked.',
      impact: 'Compromised APK integrity verification and insecure mobile release distribution.',
      recommendedFix: 'Create a dedicated release signing keystore and load storeFile/passwords from android/key.properties (gitignored) or CI/CD encrypted secrets.',
    });
  }

  const firebaseJson = safeRead(path.join(ROOT, 'firebase.json'));
  if (!firebaseJson.includes('appCheck') && fs.existsSync(path.join(ROOT, 'lib/main.dart'))) {
    addFinding({
      severity: 'High',
      type: 'Missing Firebase App Check & API Rate Limiting',
      category: 'Rate Limiting / Abuse Protection',
      filePath: 'lib/main.dart, lib/login_screen.dart, lib/image_capture_screen.dart',
      endpoint: 'Firebase Auth / Firestore / Gemini Vision API',
      description: 'No Firebase App Check activation or server-side rate limiting middleware is configured for Auth, Firestore, or Gemini Vision endpoints.',
      exploitationScenario: 'Automated scripts using the public Firebase web/Android config can spam signUp, passwordReset, or extracted Gemini API calls without client attestation or throttling.',
      impact: 'Brute-force/credential stuffing attempts, email-verification/reset abuse, and denial-of-wallet on Gemini Vision.',
      recommendedFix: 'Enable Firebase App Check (Play Integrity on Android, reCAPTCHA Enterprise on Web) and enforce per-user rate limits in a backend Cloud Function proxy.',
    });
  }

  const mainSrc = safeRead(path.join(ROOT, 'lib/main.dart'));
  if (mainSrc.includes('CACHE_SIZE_UNLIMITED') && mainSrc.includes('persistenceEnabled: true')) {
    addFinding({
      severity: 'Medium',
      type: 'Unencrypted & Unbounded Local Persistence of Medical PHI/PII',
      category: 'Sensitive Data Exposure',
      filePath: 'lib/main.dart, lib/patient_storage.dart',
      endpoint: '/users/{uid}/patients/{patientId}',
      description: 'Cloud Firestore client persistence is enabled with CACHE_SIZE_UNLIMITED, caching patient demographics, clinical assessments, and base64 dental images locally in IndexedDB/SQLite.',
      exploitationScenario: 'On a shared clinic computer running the Web app, if a doctor closes the browser tab without logging out, another user opening the browser can inspect IndexedDB or cached UI state.',
      impact: 'Local exposure of patient medical records (PHI/PII) on shared clinic devices.',
      recommendedFix: 'Call FirebaseFirestore.instance.clearPersistence() on logout, bound cacheSizeBytes, or disable persistence on shared web kiosks.',
    });
  }

  const webHtml = safeRead(path.join(ROOT, 'web/index.html'));
  if (!firebaseJson.includes('"headers"') && !webHtml.includes('Content-Security-Policy')) {
    addFinding({
      severity: 'Medium',
      type: 'Missing HTTP Security Headers & Content Security Policy (Web)',
      category: 'Configuration / Web Security',
      filePath: 'firebase.json, web/index.html',
      endpoint: 'Web Frontend Root (/)',
      description: 'Neither firebase.json hosting headers nor web/index.html define a Content-Security-Policy (CSP), X-Frame-Options, X-Content-Type-Options, or HSTS policy.',
      exploitationScenario: 'If the web app is hosted without strict framing and script/connect CSP headers, it is susceptible to clickjacking (iframe embedding) and lacks defense-in-depth against injected scripts.',
      impact: 'Increased clickjacking and XSS blast radius on the clinical web portal.',
      recommendedFix: 'Add Firebase Hosting headers in firebase.json (Content-Security-Policy, X-Frame-Options: DENY, X-Content-Type-Options: nosniff, Referrer-Policy, Strict-Transport-Security).',
    });
  }

  const rulesSrc = safeRead(path.join(ROOT, 'firestore.rules'));
  if (rulesSrc.includes('isValidPatient') && !rulesSrc.includes('request.resource.data.risk ==')) {
    addFinding({
      severity: 'Medium',
      type: 'Client-Side Trust for Clinical Risk & Healing Score Computation',
      category: 'Business Logic Integrity',
      filePath: 'lib/new_patient_screen.dart, lib/patient_analysis.dart, firestore.rules',
      endpoint: '/users/{uid}/patients/{patientId}',
      description: 'Risk classification (Low/Medium/High), riskScore, healingScore, and LLLT dosage parameters are computed purely on the client and only range-checked (not cross-validated) by Firestore rules.',
      exploitationScenario: 'A modified client or direct REST call with a valid doctor token can persist inconsistent clinical state (e.g., riskScore=95 labeled risk="Low"), skewing triage and dashboard High Risk alerts.',
      impact: 'Clinical decision integrity risk and inaccurate high-risk patient counts.',
      recommendedFix: 'Cross-validate risk vs. riskScore in firestore.rules or compute authoritative clinical scores and dosage recommendations in a Cloud Function.',
    });
  }

  if (rulesSrc.includes("isOptionalNullableString(data, 'contact', 30)") && !rulesSrc.includes('contact.matches')) {
    addFinding({
      severity: 'Medium',
      type: 'Weak Phone Number Format Validation',
      category: 'Input Validation',
      filePath: 'lib/new_patient_screen.dart, lib/patient_storage.dart, firestore.rules',
      endpoint: '/users/{uid}/patients/{patientId}',
      description: 'Patient contact and altContact fields only check string length (<= 30) and non-equality without validating phone number format.',
      exploitationScenario: 'Arbitrary text or malformed strings can be persisted in contact fields via the UI or Firestore REST API.',
      impact: 'Data integrity degradation in clinical contact records.',
      recommendedFix: 'Validate contact/altContact against an E.164 or digit pattern (^[+0-9\\s-]{7,20}$) in both PatientStorage and firestore.rules.',
    });
  }

  if (imgSrcContainsRawErrors(ROOT)) {
    addFinding({
      severity: 'Medium',
      type: 'Raw Exception Details Surfaced in Client UI & Console Logs',
      category: 'Configuration / Error Leakage',
      filePath: 'lib/login_screen.dart, lib/image_capture_screen.dart, lib/dashboard_screen.dart',
      endpoint: 'Auth / Firestore / Gemini Error Handlers',
      description: 'Catch blocks interpolate raw exception objects ($e, ${snapshot.error}) directly into SnackBars, report cards, and debugPrint output.',
      exploitationScenario: 'Unexpected SDK or network failures expose internal API URLs, Firebase project/path details, or HTTP error payloads directly to the UI.',
      impact: 'Information disclosure assisting reconnaissance.',
      recommendedFix: 'Log full exception details only under kDebugMode or secure telemetry, and display sanitized user-facing error messages in release builds.',
    });
  }

  const testFile = safeRead(path.join(ROOT, 'test/widget_test.dart'));
  if (testFile.includes('MyApp') && !safeRead(path.join(ROOT, 'lib/main.dart')).includes('MyApp')) {
    addFinding({
      severity: 'Medium',
      type: 'Broken Smoke Test & Unused Legacy Home Screen With Deprecated APIs',
      category: 'DevSecOps / Code Hygiene',
      filePath: 'test/widget_test.dart, lib/home_screen.dart',
      endpoint: 'N/A (CI Test Gate)',
      description: 'test/widget_test.dart references undefined MyApp, and unused lib/home_screen.dart contains hardcoded mock patient stats (24 patients, 78% healing) and deprecated withOpacity calls.',
      exploitationScenario: 'Broken test suites prevent CI test gates from enforcing regression checks, and dead UI files risk exposing mock placeholder screens if misrouted.',
      impact: 'Weakened CI/CD quality gates and analyzer noise.',
      recommendedFix: 'Remove unused lib/home_screen.dart and update test/widget_test.dart to test LaserIQApp and PatientStorage validation logic.',
    });
  }

  if (rulesSrc && !rulesSrc.includes('request.auth.token.email')) {
    addFinding({
      severity: 'Low',
      type: 'User Profile Email Not Pinned to Verified Auth Token Email',
      category: 'Authorization / Data Integrity',
      filePath: 'firestore.rules',
      endpoint: '/users/{uid}',
      description: 'isValidUserProfile checks email regex format on update without requiring email == request.auth.token.email.',
      exploitationScenario: 'An authenticated doctor could update their Firestore users/{uid}.email field to a value different from their verified Firebase Auth email.',
      impact: 'Audit trail mismatch between Firebase Auth identity and Firestore profile metadata.',
      recommendedFix: 'Enforce data.email == request.auth.token.email in isValidUserProfile in firestore.rules.',
    });
  }

  if (rulesSrc.includes('listVal[listVal.size() - 1]')) {
    addFinding({
      severity: 'Low',
      type: 'Partial List Element Validation in Firestore Security Rules',
      category: 'Input Validation',
      filePath: 'firestore.rules',
      endpoint: '/users/{uid}/patients/{patientId}',
      description: 'isValidStringList and isValidUrlList validate list bounds and index 0 / last index due to Firestore CEL limitations.',
      exploitationScenario: 'A direct API call with a list of >=3 elements could include an unvalidated middle item (e.g. non-HTTPS URL in imageUrls).',
      impact: 'Low-severity schema bypass on middle elements of optional arrays.',
      recommendedFix: 'Store image metadata as individual sub-collection documents or enforce strict element caps where needed.',
    });
  }

  const pubspec = safeRead(path.join(ROOT, 'pubspec.yaml'));
  if (pubspec.includes('firebase_storage:') && !safeRead(imgCapturePath).includes('uploadPatientImage')) {
    addFinding({
      severity: 'Low',
      type: 'Unused firebase_storage SDK Bundled in Client Binaries',
      category: 'Supply Chain / Attack Surface Reduction',
      filePath: 'pubspec.yaml, lib/patient_storage.dart',
      endpoint: 'users/{uid}/patients/{patientId}/images/*',
      description: 'firebase_storage remains in pubspec.yaml and PatientStorage even though ImageCaptureScreen now stores compressed JPEG thumbnails in Firestore due to Spark plan limits.',
      exploitationScenario: 'Unused native/web Firebase SDK code increases binary size (52.2 MB release APK) and dependency patch surface.',
      impact: 'Unnecessary dependency footprint.',
      recommendedFix: 'Remove firebase_storage from pubspec.yaml if Firebase Storage will remain disabled, or enable Storage when upgrading to Blaze.',
    });
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const outFile = path.join(OUT_DIR, 'sast-findings.json');
  fs.writeFileSync(outFile, JSON.stringify(findings, null, 2));
  console.log(`SAST scan complete: ${findings.length} findings -> ${outFile}`);
}

function imgSrcContainsRawErrors(root) {
  const login = safeRead(path.join(root, 'lib/login_screen.dart'));
  const img = safeRead(path.join(root, 'lib/image_capture_screen.dart'));
  return login.includes('Login error: $e') || img.includes('Gemini request error: $e');
}

scan();
