#!/usr/bin/env node
/**
 * Universal Backend Stack Detector
 * Detects Java Spring Boot, Node/Express/NestJS, Python Django/Flask/FastAPI,
 * PHP Laravel, ASP.NET, Go, Ruby on Rails, and Firebase + Flutter BaaS.
 */

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(process.argv[2] || process.cwd());
const OUT_DIR = path.resolve(process.argv[3] || path.join(ROOT, '.security-tmp'));

function walkFiles(dir, maxDepth = 5, depth = 0, acc = []) {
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

function safeRead(filePath) {
  try {
    return fs.readFileSync(filePath, 'utf8');
  } catch {
    return '';
  }
}

function detectStack() {
  const files = walkFiles(ROOT);
  const relFiles = files.map((f) => path.relative(ROOT, f).replace(/\\/g, '/'));
  const hasFile = (name) => relFiles.some((f) => f === name || f.endsWith(`/${name}`));
  const hasExt = (ext) => relFiles.some((f) => f.endsWith(ext));

  const frameworks = new Set();
  const languages = new Set();
  const databases = new Set();
  const authMechanisms = new Set();
  const thirdPartyIntegrations = new Set();
  let apiArchitecture = 'REST / HTTP';
  let ormUsage = 'None detected';
  let fileUploadDetected = false;
  let apiDocs = 'None detected';

  // Flutter + Firebase BaaS detection
  if (hasFile('pubspec.yaml')) {
    languages.add('Dart');
    const pubspec = safeRead(path.join(ROOT, 'pubspec.yaml'));
    if (pubspec.includes('flutter:')) frameworks.add('Flutter (Client + Firebase BaaS)');
    if (pubspec.includes('firebase_auth')) authMechanisms.add('Firebase Authentication (Email/Password + Email Verification + JWT ID Tokens)');
    if (pubspec.includes('cloud_firestore')) {
      databases.add('Cloud Firestore (NoSQL Document DB)');
      ormUsage = 'Cloud Firestore SDK + Security Rules Schema';
    }
    if (pubspec.includes('firebase_storage')) thirdPartyIntegrations.add('Firebase Storage');
    if (pubspec.includes('image_picker') || pubspec.includes('camera')) fileUploadDetected = true;
    if (pubspec.includes('http:')) thirdPartyIntegrations.add('REST HTTP Client (http package)');
  }

  if (hasFile('firestore.rules') || hasFile('firebase.json')) {
    frameworks.add('Firebase Serverless Backend (Auth + Firestore + Storage Rules)');
    apiArchitecture = 'Firebase BaaS SDK + Cloud Security Rules + External REST APIs';
  }

  // Node.js / Express / NestJS
  for (const pkgRel of relFiles.filter((f) => f.endsWith('package.json'))) {
    const pkg = safeRead(path.join(ROOT, pkgRel));
    languages.add('JavaScript / TypeScript');
    if (pkg.includes('"@nestjs/core"')) frameworks.add('NestJS');
    if (pkg.includes('"express"')) frameworks.add('Node.js / Express');
    if (pkg.includes('"fastify"')) frameworks.add('Fastify');
    if (pkg.includes('"mongoose"')) { databases.add('MongoDB'); ormUsage = 'Mongoose'; }
    if (pkg.includes('"prisma"') || pkg.includes('"@prisma/client"')) ormUsage = 'Prisma';
    if (pkg.includes('"typeorm"')) ormUsage = 'TypeORM';
    if (pkg.includes('"sequelize"')) ormUsage = 'Sequelize';
    if (pkg.includes('"multer"')) fileUploadDetected = true;
    if (pkg.includes('"jsonwebtoken"')) authMechanisms.add('JWT');
    if (pkg.includes('"swagger-ui"') || pkg.includes('"@nestjs/swagger"')) apiDocs = 'Swagger / OpenAPI';
  }

  // Java Spring Boot
  if (hasFile('pom.xml') || hasFile('build.gradle') || hasFile('build.gradle.kts')) {
    const gradleFiles = relFiles.filter((f) => f.endsWith('pom.xml') || f.endsWith('build.gradle') || f.endsWith('build.gradle.kts'));
    for (const g of gradleFiles) {
      const content = safeRead(path.join(ROOT, g));
      if (content.includes('spring-boot')) {
        languages.add('Java / Kotlin');
        frameworks.add('Spring Boot');
        if (content.includes('spring-boot-starter-data-jpa')) ormUsage = 'Spring Data JPA / Hibernate';
        if (content.includes('spring-boot-starter-security')) authMechanisms.add('Spring Security');
        if (content.includes('springdoc-openapi')) apiDocs = 'OpenAPI / Swagger';
      }
    }
  }

  // Python Django / Flask / FastAPI
  const pyFiles = relFiles.filter((f) => f.endsWith('requirements.txt') || f.endsWith('pyproject.toml') || f.endsWith('Pipfile'));
  for (const pf of pyFiles) {
    languages.add('Python');
    const content = safeRead(path.join(ROOT, pf)).toLowerCase();
    if (content.includes('django')) { frameworks.add('Django'); ormUsage = 'Django ORM'; }
    if (content.includes('fastapi')) { frameworks.add('FastAPI'); apiDocs = 'FastAPI OpenAPI (/docs)'; }
    if (content.includes('flask')) frameworks.add('Flask');
    if (content.includes('sqlalchemy')) ormUsage = 'SQLAlchemy';
  }

  // Go / Laravel / ASP.NET / Rails
  if (hasFile('go.mod')) {
    languages.add('Go');
    const gomod = safeRead(path.join(ROOT, 'go.mod'));
    if (gomod.includes('gin-gonic/gin')) frameworks.add('Go Gin');
    if (gomod.includes('labstack/echo')) frameworks.add('Go Echo');
    if (gomod.includes('gorm.io/gorm')) ormUsage = 'GORM';
  }
  if (hasFile('composer.json')) {
    languages.add('PHP');
    if (safeRead(path.join(ROOT, 'composer.json')).includes('laravel/framework')) {
      frameworks.add('Laravel');
      ormUsage = 'Eloquent ORM';
    }
  }
  if (hasExt('.csproj')) {
    languages.add('C#');
    frameworks.add('ASP.NET Core');
    ormUsage = 'Entity Framework Core';
  }
  if (hasFile('Gemfile')) {
    languages.add('Ruby');
    if (safeRead(path.join(ROOT, 'Gemfile')).includes('rails')) {
      frameworks.add('Ruby on Rails');
      ormUsage = 'ActiveRecord';
    }
  }

  // Scan source files for Gemini / external integrations
  for (const rf of relFiles.filter((f) => /\.(dart|js|ts|py|java|kt|go|cs|rb|php)$/i.test(f))) {
    const content = safeRead(path.join(ROOT, rf));
    if (content.includes('generativelanguage.googleapis.com')) {
      thirdPartyIntegrations.add('Google Gemini Vision REST API (generativelanguage.googleapis.com)');
    }
    if (content.includes('uploadBytes') || content.includes('putData') || content.includes('putFile') || content.includes('multipart')) {
      fileUploadDetected = true;
    }
  }

  if (hasFile('openapi.yaml') || hasFile('openapi.json') || hasFile('swagger.json')) {
    apiDocs = 'OpenAPI / Swagger spec file';
  }

  const inventory = {
    detectedAt: new Date().toISOString(),
    rootPath: ROOT,
    frameworks: frameworks.size ? [...frameworks] : ['Custom / Unknown'],
    languages: [...languages],
    apiArchitecture,
    authenticationMechanisms: [...authMechanisms],
    authorizationModel: hasFile('firestore.rules')
      ? 'Firebase Security Rules (UID ownership + verified email + schema validation)'
      : 'Middleware / Controller / Custom RBAC',
    databases: [...databases],
    ormUsage,
    apiDocumentation: apiDocs,
    fileUploadFunctionality: fileUploadDetected,
    sessionHandling: authMechanisms.has('Firebase Authentication (Email/Password + Email Verification + JWT ID Tokens)')
      ? 'Firebase Auth ID Token (1h JWT) + Refresh Token + Local Firestore Persistence Cache'
      : 'Framework / Cookie / Token Session',
    thirdPartyIntegrations: [...thirdPartyIntegrations],
    hasFirestoreRules: hasFile('firestore.rules'),
    hasStorageRules: hasFile('storage.rules'),
    hasPubspec: hasFile('pubspec.yaml'),
    nodePackageFiles: relFiles.filter((f) => f.endsWith('package.json')),
  };

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const outFile = path.join(OUT_DIR, 'detected-stack.json');
  fs.writeFileSync(outFile, JSON.stringify(inventory, null, 2));
  console.log(`Backend inventory written to ${outFile}`);
  console.log(JSON.stringify(inventory, null, 2));
}

detectStack();
