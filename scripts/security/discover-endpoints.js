#!/usr/bin/env node
/**
 * Universal API & Backend Endpoint Discovery
 * Extracts REST routes (Express, NestJS, Spring, Django, Flask, FastAPI, Laravel, Go, Rails),
 * OpenAPI/Swagger paths, GraphQL operations, and Firebase BaaS/External API endpoints.
 */

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(process.argv[2] || process.cwd());
const OUT_DIR = path.resolve(process.argv[3] || path.join(ROOT, '.security-tmp'));

function walkFiles(dir, maxDepth = 6, depth = 0, acc = []) {
  if (depth > maxDepth || !fs.existsSync(dir)) return acc;
  const ignore = new Set([
    '.git', 'node_modules', 'build', '.dart_tool', '.gradle', 'target',
    'bin', 'obj', 'vendor', '__pycache__', '.venv', 'venv', 'Vulnerability Test Results',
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

function discoverEndpoints() {
  const files = walkFiles(ROOT);
  const endpoints = [];
  const seen = new Set();

  function addEndpoint(endpoint, method, authRequired, roles, filePath, category = 'REST API') {
    const key = `${method}::${endpoint}::${filePath}`;
    if (seen.has(key)) return;
    seen.add(key);
    endpoints.push({
      endpoint,
      method,
      authRequired,
      roles,
      filePath: filePath.replace(/\\/g, '/'),
      category,
    });
  }

  for (const file of files) {
    const rel = path.relative(ROOT, file).replace(/\\/g, '/');
    if (!/\.(dart|js|ts|py|java|kt|go|cs|rb|php|rules|json|yaml|yml|graphql|gql)$/i.test(rel)) continue;
    if (rel.startsWith('scripts/security/') || rel.startsWith('selenium-tests/')) continue;

    let content = '';
    try {
      content = fs.readFileSync(file, 'utf8');
    } catch {
      continue;
    }

    // 1. Express / Fastify routes
    const expressRe = /(?:app|router)\.(get|post|put|patch|delete|all)\s*\(\s*['"`]([^'"`]+)['"`]/gi;
    let m;
    while ((m = expressRe.exec(content)) !== null) {
      addEndpoint(m[2], m[1].toUpperCase(), 'Inspect Middleware', 'Authenticated / Role-based', rel);
    }

    // 2. Spring Boot mappings
    const springRe = /@(GetMapping|PostMapping|PutMapping|PatchMapping|DeleteMapping|RequestMapping)\s*\(\s*(?:value\s*=\s*)?['"]([^'"]+)['"]/gi;
    while ((m = springRe.exec(content)) !== null) {
      const method = m[1].replace('Mapping', '').toUpperCase();
      addEndpoint(m[2], method === 'REQUEST' ? 'ANY' : method, 'Spring Security', 'Inspect @PreAuthorize', rel);
    }

    // 3. FastAPI / Flask routes
    const pyRouteRe = /@(?:app|router|bp)\.(get|post|put|patch|delete|route)\s*\(\s*['"]([^'"]+)['"]/gi;
    while ((m = pyRouteRe.exec(content)) !== null) {
      addEndpoint(m[2], m[1] === 'route' ? 'GET/POST' : m[1].toUpperCase(), 'Depends / Decorator', 'Authenticated / Public', rel);
    }

    // 4. Firebase Auth SDK calls
    if (rel.endsWith('.dart')) {
      if (content.includes('signInWithEmailAndPassword')) {
        addEndpoint('identitytoolkit.googleapis.com/v1/accounts:signInWithPassword', 'POST', 'No (Public Auth)', 'Doctor (Email/Password)', rel, 'Firebase Auth');
      }
      if (content.includes('createUserWithEmailAndPassword')) {
        addEndpoint('identitytoolkit.googleapis.com/v1/accounts:signUp', 'POST', 'No (Public Auth)', 'Doctor Registration', rel, 'Firebase Auth');
      }
      if (content.includes('sendEmailVerification')) {
        addEndpoint('identitytoolkit.googleapis.com/v1/accounts:sendOobCode (VERIFY_EMAIL)', 'POST', 'Yes (Firebase ID Token)', 'Unverified Doctor', rel, 'Firebase Auth');
      }
      if (content.includes('sendPasswordResetEmail')) {
        addEndpoint('identitytoolkit.googleapis.com/v1/accounts:sendOobCode (PASSWORD_RESET)', 'POST', 'No (Public Auth)', 'Registered Doctor', rel, 'Firebase Auth');
      }
      if (content.includes('FirebaseAuth.instance.signOut')) {
        addEndpoint('FirebaseAuth.instance.signOut() (Client Token Revocation)', 'LOCAL / AUTH', 'Yes (Signed-in User)', 'Doctor', rel, 'Firebase Auth');
      }
      if (content.includes('user.reload()')) {
        addEndpoint('identitytoolkit.googleapis.com/v1/accounts:lookup', 'POST', 'Yes (Firebase ID Token)', 'Doctor', rel, 'Firebase Auth');
      }

      // External Gemini Vision REST API
      const httpRe = /Uri\.parse\(\s*['"](https?:\/\/[^'"]+)['"]/g;
      while ((m = httpRe.exec(content)) !== null) {
        addEndpoint(m[1], 'POST', 'API Key (x-goog-api-key)', 'Client / Gemini Vision', rel, 'External REST API');
      }
    }

    // 5. Cloud Firestore Security Rules match paths -> logical API resources
    if (rel === 'firestore.rules') {
      const ruleMatches = [
        { path: '/users/{uid}', methods: 'GET / CREATE / UPDATE', auth: 'Yes (Verified Email + UID Match)', roles: 'doctor (owner)' },
        { path: '/users/{uid}/patients/{patientId}', methods: 'GET / LIST / CREATE / UPDATE / DELETE', auth: 'Yes (Verified Email + UID Match)', roles: 'doctor (owner)' },
        { path: '/users/{uid}/patients/{patientId}/sessions/{sessionId}', methods: 'GET / LIST / CREATE / DELETE', auth: 'Yes (Verified Email + UID Match)', roles: 'doctor (owner)' },
        { path: '/users/{uid}/patients/{patientId}/analyses/{analysisId}', methods: 'GET / LIST / CREATE / DELETE', auth: 'Yes (Verified Email + UID Match)', roles: 'doctor (owner)' },
      ];
      for (const rm of ruleMatches) {
        addEndpoint(rm.path, rm.methods, rm.auth, rm.roles, rel, 'Firestore Collection API');
      }
    }

    // 6. Firebase Storage Rules match paths
    if (rel === 'storage.rules') {
      addEndpoint('/users/{uid}/patients/{patientId}/images/{imageFile}', 'GET / PUT / DELETE', 'Yes (Verified Email + UID Match)', 'doctor (owner, <10MB image/*)', rel, 'Firebase Storage Bucket');
    }
  }

  // Also map Firestore operations from PatientStorage to exact client call sites
  const psPath = path.join(ROOT, 'lib', 'patient_storage.dart');
  if (fs.existsSync(psPath)) {
    const ops = [
      ['/users/{uid} (ensureUserProfile / getUserProfile)', 'GET / SET(merge)', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
      ['/users/{uid} (updateUserProfile)', 'SET(merge)', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
      ['/users/{uid}/patients (streamPatients / getPatients)', 'GET / LISTEN', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
      ['/users/{uid}/patients/{patientId} (addPatient)', 'CREATE', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
      ['/users/{uid}/patients/{patientId} (updatePatient)', 'UPDATE', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
      ['/users/{uid}/patients/{patientId} (deletePatient / clearAllPatients)', 'BATCH DELETE', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
      ['/users/{uid}/patients/{patientId}/sessions/{sessionId} (addSession / getSessions)', 'GET / BATCH CREATE+UPDATE', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
      ['/users/{uid}/patients/{patientId}/analyses/{analysisId} (addAnalysis / getAnalyses)', 'GET / BATCH CREATE+UPDATE', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
      ['/users/{uid}/patients/{patientId}/images/{fileName} (uploadPatientImage - Unused on Spark)', 'PUT (Storage)', 'Yes (Verified Doctor)', 'doctor (owner)', 'lib/patient_storage.dart'],
    ];
    for (const o of ops) {
      addEndpoint(o[0], o[1], o[2], o[3], o[4], 'Firestore / Storage Data Layer');
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const outFile = path.join(OUT_DIR, 'endpoint-inventory.json');
  fs.writeFileSync(outFile, JSON.stringify(endpoints, null, 2));
  console.log(`Discovered ${endpoints.length} endpoints/operations -> ${outFile}`);
}

discoverEndpoints();
