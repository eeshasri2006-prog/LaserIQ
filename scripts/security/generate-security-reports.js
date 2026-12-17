#!/usr/bin/env node
/**
 * Comprehensive Security Report Generator (Markdown + Excel)
 * Outputs into "Vulnerability Test Results/":
 *   - security-review.md
 *   - executive-summary.md
 *   - dependency-report.md
 *   - endpoint-inventory.xlsx (4 sheets)
 *   - findings.xlsx (4 sheets)
 */

const fs = require('fs');
const path = require('path');
let ExcelJS;
try {
  ExcelJS = require('exceljs');
} catch {
  ExcelJS = require(path.join(__dirname, '..', '..', 'selenium-tests', 'node_modules', 'exceljs'));
}

const ROOT = path.resolve(process.argv[2] || process.cwd());
const TMP_DIR = path.resolve(process.argv[3] || path.join(ROOT, '.security-tmp'));
const OUT_DIR = path.join(ROOT, 'Vulnerability Test Results');

function readJson(filePath, fallback) {
  try {
    if (!fs.existsSync(filePath)) return fallback;
    let raw = fs.readFileSync(filePath, 'utf8').replace(/^\uFEFF/, '').trim();
    if (!raw) return fallback;
    return JSON.parse(raw);
  } catch {
    return fallback;
  }
}

function normalizeSeverity(sev) {
  const s = (sev || '').toString().toLowerCase();
  if (s === 'critical') return 'Critical';
  if (s === 'high' || s === 'error') return 'High';
  if (s === 'medium' || s === 'moderate' || s === 'warning') return 'Medium';
  return 'Low';
}

function computeScore(counts) {
  const penalty =
    counts.Critical * 20 +
    counts.High * 10 +
    counts.Medium * 4 +
    counts.Low * 1;
  return Math.max(0, Math.min(100, 100 - penalty));
}

function collectDependencies() {
  const deps = [];
  const flutterOutdated = readJson(path.join(TMP_DIR, 'flutter-outdated.json'), null);
  const npmAudit = readJson(path.join(TMP_DIR, 'npm-audit.json'), null);
  const trivyJson = readJson(path.join(TMP_DIR, 'trivy.json'), null);

  if (flutterOutdated && Array.isArray(flutterOutdated.packages)) {
    for (const pkg of flutterOutdated.packages) {
      const current = pkg.current?.version || 'N/A';
      const resolvable = pkg.resolvable?.version || current;
      const latest = pkg.latest?.version || current;
      const hasAdvisory = Boolean(pkg.isCurrentAffectedByAdvisory);
      const isOutdated = current !== latest;
      if (pkg.kind === 'direct' || hasAdvisory || pkg.isDiscontinued || pkg.isCurrentRetracted) {
        deps.push({
          ecosystem: 'Dart / Flutter (pub.dev)',
          package: pkg.package,
          kind: pkg.kind || 'direct',
          currentVersion: current,
          latestVersion: latest,
          resolvableVersion: resolvable,
          severity: hasAdvisory ? 'High' : isOutdated ? 'Low' : 'Info',
          cveOrAdvisory: hasAdvisory
            ? 'Dart Advisory Flagged'
            : pkg.isDiscontinued
              ? 'Package Discontinued'
              : isOutdated
                ? 'Outdated Package'
                : 'Up to Date',
          status: hasAdvisory ? 'Vulnerable' : isOutdated ? 'Outdated' : 'Clean',
          remediation: isOutdated ? `Upgrade to ${resolvable} (latest ${latest})` : 'No action required',
        });
      }
    }
  }

  if (npmAudit && npmAudit.vulnerabilities && typeof npmAudit.vulnerabilities === 'object') {
    for (const [name, v] of Object.entries(npmAudit.vulnerabilities)) {
      const viaList = Array.isArray(v.via)
        ? v.via.map((x) => (typeof x === 'string' ? x : `${x.title || x.name || ''} (${x.url || ''})`)).join('; ')
        : '';
      deps.push({
        ecosystem: 'Node.js / npm (selenium-tests)',
        package: name,
        kind: v.isDirect ? 'direct' : 'transitive',
        currentVersion: v.range || 'Installed in lockfile',
        latestVersion: v.fixAvailable?.version || 'Check npm audit fix',
        resolvableVersion: v.fixAvailable?.version || 'N/A',
        severity: normalizeSeverity(v.severity),
        cveOrAdvisory: viaList || 'npm advisory',
        status: 'Vulnerable',
        remediation: v.fixAvailable
          ? (typeof v.fixAvailable === 'object'
              ? `Update ${v.fixAvailable.name} to ${v.fixAvailable.version} (Dev/Test tooling only)`
              : 'Run npm audit fix')
          : 'Monitor upstream fix',
      });
    }
  }

  if (trivyJson && Array.isArray(trivyJson.Results)) {
    for (const res of trivyJson.Results) {
      if (!Array.isArray(res.Vulnerabilities)) continue;
      for (const tv of res.Vulnerabilities) {
        deps.push({
          ecosystem: `Trivy (${res.Type || 'OS/Pkg'})`,
          package: tv.PkgName,
          kind: 'detected',
          currentVersion: tv.InstalledVersion || 'N/A',
          latestVersion: tv.FixedVersion || 'N/A',
          resolvableVersion: tv.FixedVersion || 'N/A',
          severity: normalizeSeverity(tv.Severity),
          cveOrAdvisory: tv.VulnerabilityID || 'CVE',
          status: 'Vulnerable',
          remediation: tv.FixedVersion ? `Upgrade to ${tv.FixedVersion}` : 'No upstream fix yet',
        });
      }
    }
  }

  return deps;
}

function ingestExternalScannerFindings(findings) {
  let nextIdx = findings.length + 1;
  const semgrep = readJson(path.join(TMP_DIR, 'semgrep.json'), null);
  if (semgrep && Array.isArray(semgrep.results)) {
    for (const r of semgrep.results) {
      findings.push({
        id: `SEC-${String(nextIdx++).padStart(3, '0')}`,
        severity: normalizeSeverity(r.extra?.severity),
        type: `Semgrep: ${r.check_id || 'Rule Match'}`,
        category: 'SAST (Semgrep)',
        filePath: r.path || 'Unknown',
        endpoint: 'N/A',
        description: r.extra?.message || 'Semgrep rule triggered.',
        exploitationScenario: 'Review matched sink/pattern for exploitability in application context.',
        impact: 'Depends on reachability of matched code path.',
        recommendedFix: r.extra?.fix || 'Apply Semgrep rule remediation guidance.',
      });
    }
  }

  const gitleaks = readJson(path.join(TMP_DIR, 'gitleaks.json'), null);
  if (Array.isArray(gitleaks)) {
    for (const g of gitleaks) {
      findings.push({
        id: `SEC-${String(nextIdx++).padStart(3, '0')}`,
        severity: 'Critical',
        type: `Gitleaks Secret: ${g.RuleID || 'Exposed Secret'}`,
        category: 'Secret Detection (Gitleaks)',
        filePath: `${g.File || 'Unknown'}:${g.StartLine || ''}`,
        endpoint: 'N/A',
        description: g.Description || 'Potential secret or credential committed to repository.',
        exploitationScenario: 'Secret extracted from repository files or Git commit history.',
        impact: 'Unauthorized access using leaked secret.',
        recommendedFix: 'Rotate the secret immediately, move to Secret Manager / CI secrets, and purge from Git history.',
      });
    }
  }
}

async function buildExcelWorkbook(filePath, findings, endpoints, dependencies, counts, score, stack) {
  const wb = new ExcelJS.Workbook();
  wb.creator = 'Laser IQ DevSecOps Pipeline';
  wb.created = new Date();

  const headerStyle = (row, argb = 'FF1565C0') => {
    row.height = 28;
    row.eachCell((cell) => {
      cell.font = { bold: true, color: { argb: 'FFFFFFFF' }, size: 11 };
      cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb } };
      cell.alignment = { vertical: 'middle', horizontal: 'center', wrapText: true };
      cell.border = {
        top: { style: 'thin', color: { argb: 'FFB0BEC5' } },
        bottom: { style: 'thin', color: { argb: 'FFB0BEC5' } },
        left: { style: 'thin', color: { argb: 'FFB0BEC5' } },
        right: { style: 'thin', color: { argb: 'FFB0BEC5' } },
      };
    });
  };

  const styleSeverity = (cell, sev) => {
    const map = {
      Critical: { bg: 'FFFFCDD2', fg: 'FFB71C1C' },
      High: { bg: 'FFFFE0B2', fg: 'FFE65100' },
      Medium: { bg: 'FFFFF9C4', fg: 'FFF57F17' },
      Low: { bg: 'FFE3F2FD', fg: 'FF1565C0' },
      Info: { bg: 'FFE8F5E9', fg: 'FF2E7D32' },
    };
    const c = map[sev] || map.Info;
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: c.bg } };
    cell.font = { bold: true, color: { argb: c.fg } };
  };

  // Sheet 1: Security Findings
  const s1 = wb.addWorksheet('Security Findings', { views: [{ state: 'frozen', ySplit: 1 }] });
  s1.columns = [
    { header: 'Finding ID', key: 'id', width: 12 },
    { header: 'Severity', key: 'severity', width: 12 },
    { header: 'Vulnerability Type', key: 'type', width: 32 },
    { header: 'Category', key: 'category', width: 24 },
    { header: 'File Path', key: 'filePath', width: 32 },
    { header: 'Endpoint', key: 'endpoint', width: 34 },
    { header: 'Description', key: 'description', width: 44 },
    { header: 'Exploitation Scenario', key: 'exploitationScenario', width: 44 },
    { header: 'Impact', key: 'impact', width: 34 },
    { header: 'Recommended Fix', key: 'recommendedFix', width: 44 },
  ];
  headerStyle(s1.getRow(1));
  findings.forEach((f, idx) => {
    const row = s1.addRow(f);
    row.height = 48;
    row.eachCell((cell, col) => {
      cell.alignment = { vertical: 'top', horizontal: col <= 2 ? 'center' : 'left', wrapText: true };
      cell.border = {
        top: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        bottom: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      };
      if (idx % 2 === 1 && col !== 2) {
        cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFF8FAFC' } };
      }
    });
    styleSeverity(row.getCell(2), f.severity);
  });
  if (findings.length > 0) {
    s1.autoFilter = { from: 'A1', to: `J${findings.length + 1}` };
  }

  // Sheet 2: Endpoint Inventory
  const s2 = wb.addWorksheet('Endpoint Inventory', { views: [{ state: 'frozen', ySplit: 1 }] });
  s2.columns = [
    { header: 'Endpoint / Resource', key: 'endpoint', width: 48 },
    { header: 'HTTP Method / Operation', key: 'method', width: 22 },
    { header: 'Authentication Required', key: 'authRequired', width: 30 },
    { header: 'Expected Roles', key: 'roles', width: 26 },
    { header: 'Controller / File Path', key: 'filePath', width: 30 },
    { header: 'Category', key: 'category', width: 24 },
  ];
  headerStyle(s2.getRow(1));
  endpoints.forEach((ep, idx) => {
    const row = s2.addRow(ep);
    row.height = 28;
    row.eachCell((cell) => {
      cell.alignment = { vertical: 'middle', wrapText: true };
      cell.border = {
        top: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        bottom: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      };
      if (idx % 2 === 1) {
        cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFF8FAFC' } };
      }
    });
  });
  if (endpoints.length > 0) {
    s2.autoFilter = { from: 'A1', to: `F${endpoints.length + 1}` };
  }

  // Sheet 3: Dependency Vulnerabilities
  const s3 = wb.addWorksheet('Dependency Vulnerabilities', { views: [{ state: 'frozen', ySplit: 1 }] });
  s3.columns = [
    { header: 'Ecosystem', key: 'ecosystem', width: 28 },
    { header: 'Package', key: 'package', width: 24 },
    { header: 'Kind', key: 'kind', width: 14 },
    { header: 'Current Version', key: 'currentVersion', width: 18 },
    { header: 'Latest Version', key: 'latestVersion', width: 18 },
    { header: 'Severity', key: 'severity', width: 13 },
    { header: 'CVE / Advisory', key: 'cveOrAdvisory', width: 36 },
    { header: 'Status', key: 'status', width: 14 },
    { header: 'Remediation', key: 'remediation', width: 38 },
  ];
  headerStyle(s3.getRow(1));
  dependencies.forEach((d, idx) => {
    const row = s3.addRow(d);
    row.height = 30;
    row.eachCell((cell, col) => {
      cell.alignment = { vertical: 'middle', horizontal: col === 6 || col === 8 ? 'center' : 'left', wrapText: true };
      cell.border = {
        top: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        bottom: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      };
      if (idx % 2 === 1 && col !== 6) {
        cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFF8FAFC' } };
      }
    });
    styleSeverity(row.getCell(6), d.severity);
  });
  if (dependencies.length > 0) {
    s3.autoFilter = { from: 'A1', to: `I${dependencies.length + 1}` };
  }

  // Sheet 4: Risk Summary
  const s4 = wb.addWorksheet('Risk Summary');
  s4.columns = [{ width: 34 }, { width: 20 }, { width: 42 }];
  s4.mergeCells('A1:C1');
  const title = s4.getCell('A1');
  title.value = 'Laser IQ — Security Assessment Risk Summary';
  title.font = { bold: true, size: 15, color: { argb: 'FFFFFFFF' } };
  title.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF1565C0' } };
  title.alignment = { vertical: 'middle', indent: 1 };
  s4.getRow(1).height = 34;

  s4.addRow(['Detected Backend Stack', (stack.frameworks || []).join(' + '), '']);
  s4.addRow(['Languages', (stack.languages || []).join(', '), '']);
  s4.addRow(['Assessment Date', new Date().toISOString(), '']);
  s4.addRow([]);

  const hdr = s4.addRow(['Severity / Metric', 'Count / Value', 'Notes']);
  headerStyle(hdr, 'FF1E88E5');

  const lastFindRow = findings.length + 1;
  const rows = [
    ['Critical', findings.length ? { formula: `COUNTIF('Security Findings'!B2:B${lastFindRow},"Critical")` } : 0, 'Immediate remediation required (blocks CI gate)'],
    ['High', findings.length ? { formula: `COUNTIF('Security Findings'!B2:B${lastFindRow},"High")` } : 0, 'Prioritize remediation before production release'],
    ['Medium', findings.length ? { formula: `COUNTIF('Security Findings'!B2:B${lastFindRow},"Medium")` } : 0, 'Defense-in-depth & hardening recommended'],
    ['Low', findings.length ? { formula: `COUNTIF('Security Findings'!B2:B${lastFindRow},"Low")` } : 0, 'Informational / hygiene improvements'],
    ['Total Security Findings', findings.length ? { formula: `COUNTA('Security Findings'!A2:A${lastFindRow})` } : 0, 'Combined SAST + DAST + Config findings'],
    ['Total Discovered Endpoints', endpoints.length ? { formula: `COUNTA('Endpoint Inventory'!A2:A${endpoints.length + 1})` } : 0, 'Auth, Firestore, Storage, and External APIs'],
    ['Dependency Entries Reviewed', dependencies.length ? { formula: `COUNTA('Dependency Vulnerabilities'!A2:A${dependencies.length + 1})` } : 0, 'Dart pub + Node npm packages'],
    ['Overall Security Score (/100)', score, 'Computed as 100 - (20*Crit + 10*High + 4*Med + 1*Low)'],
  ];
  rows.forEach((r) => {
    const added = s4.addRow(r);
    added.height = 24;
    added.getCell(1).font = { bold: true };
    added.getCell(2).alignment = { horizontal: 'center' };
    added.eachCell((cell) => {
      cell.border = {
        top: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        bottom: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      };
    });
  });

  await wb.xlsx.writeFile(filePath);
}

async function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });
  fs.mkdirSync(TMP_DIR, { recursive: true });

  const stack = readJson(path.join(TMP_DIR, 'detected-stack.json'), {
    frameworks: ['Flutter + Firebase Serverless BaaS'],
    languages: ['Dart'],
    apiArchitecture: 'Firebase BaaS + External REST APIs',
    authenticationMechanisms: ['Firebase Authentication'],
    authorizationModel: 'Firebase Security Rules',
    databases: ['Cloud Firestore'],
    ormUsage: 'Cloud Firestore SDK',
    apiDocumentation: 'None',
    fileUploadFunctionality: true,
    sessionHandling: 'Firebase Auth JWT',
    thirdPartyIntegrations: ['Google Gemini Vision REST API'],
  });
  const endpoints = readJson(path.join(TMP_DIR, 'endpoint-inventory.json'), []);
  const findings = readJson(path.join(TMP_DIR, 'sast-findings.json'), []);
  const dast = readJson(path.join(TMP_DIR, 'dast-results.json'), { executed: false, findings: [], checks: [] });

  if (Array.isArray(dast.findings)) {
    let idx = findings.length + 1;
    for (const df of dast.findings) {
      findings.push({ id: `SEC-${String(idx++).padStart(3, '0')}`, ...df });
    }
  }
  ingestExternalScannerFindings(findings);

  const counts = { Critical: 0, High: 0, Medium: 0, Low: 0 };
  for (const f of findings) {
    const s = normalizeSeverity(f.severity);
    counts[s] = (counts[s] || 0) + 1;
  }
  const score = computeScore(counts);
  const dependencies = collectDependencies();

  fs.writeFileSync(
    path.join(TMP_DIR, 'summary.json'),
    JSON.stringify({ counts, total: findings.length, score, endpointsCount: endpoints.length }, null, 2),
  );

  // 1. executive-summary.md
  const topRisks = findings
    .slice()
    .sort((a, b) => ['Critical', 'High', 'Medium', 'Low'].indexOf(a.severity) - ['Critical', 'High', 'Medium', 'Low'].indexOf(b.severity))
    .slice(0, 3);

  const execMd = `# Executive Summary

Total Findings: ${findings.length}

Critical: ${counts.Critical}
High: ${counts.High}
Medium: ${counts.Medium}
Low: ${counts.Low}

## Most Critical Risks

1. **${topRisks[0]?.type || 'None'}** (${topRisks[0]?.severity || 'N/A'}) — \`${topRisks[0]?.filePath || ''}\`: ${topRisks[0]?.description || ''}
2. **${topRisks[1]?.type || 'None'}** (${topRisks[1]?.severity || 'N/A'}) — \`${topRisks[1]?.filePath || ''}\`: ${topRisks[1]?.description || ''}
3. **${topRisks[2]?.type || 'None'}** (${topRisks[2]?.severity || 'N/A'}) — \`${topRisks[2]?.filePath || ''}\`: ${topRisks[2]?.description || ''}

## Overall Security Score

${score}/100

### Assessment Context
- **Application:** Laser IQ (\`laseriq-3a854\`, region \`asia-south1\`)
- **Detected Stack:** ${stack.frameworks.join(' + ')}
- **Endpoint / Resource Operations Inventoried:** ${endpoints.length}
- **DAST Status:** ${dast.executed ? `Executed against \`${dast.baseUrl}\`` : 'Skipped (no live API_BASE_URL supplied; static & rules audit completed)'}
`;
  fs.writeFileSync(path.join(OUT_DIR, 'executive-summary.md'), execMd);

  // 2. security-review.md
  const epRows = endpoints
    .map((e) => `| \`${e.endpoint}\` | ${e.method} | ${e.authRequired} | ${e.roles} | \`${e.filePath}\` |`)
    .join('\n');

  const findingsMd = findings
    .map(
      (f) => `### ${f.id}: ${f.type}
- **Severity:** ${f.severity}
- **Vulnerability Type:** ${f.category}
- **File Path:** \`${f.filePath}\`
- **Endpoint:** \`${f.endpoint}\`
- **Description:** ${f.description}
- **Exploitation Scenario:** ${f.exploitationScenario}
- **Impact:** ${f.impact}
- **Recommended Fix:** ${f.recommendedFix}
`,
    )
    .join('\n');

  const reviewMd = `# Laser IQ — Comprehensive Security Assessment Report

${execMd}

---

## Phase 1 — Backend Inventory Report

| Property | Detected Value |
|---|---|
| Frameworks | ${stack.frameworks.join(', ')} |
| Languages | ${stack.languages.join(', ')} |
| API Architecture | ${stack.apiArchitecture} |
| Authentication Mechanism | ${stack.authenticationMechanisms.join(', ') || 'None'} |
| Authorization Model | ${stack.authorizationModel} |
| Database Technology | ${stack.databases.join(', ') || 'None'} |
| ORM / Schema Layer | ${stack.ormUsage} |
| API Documentation | ${stack.apiDocumentation} |
| File Upload / Image Capture | ${stack.fileUploadFunctionality ? 'Yes (Camera/Gallery -> Base64 in Firestore + Storage rules)' : 'No'} |
| Session Handling | ${stack.sessionHandling} |
| Third-Party Integrations | ${stack.thirdPartyIntegrations.join(', ') || 'None'} |

---

## Phase 2 — API & Data Endpoint Inventory

| Endpoint | HTTP Method | Authentication Required | Expected Roles | Controller / File Path |
|---|---|---|---|---|
${epRows}

---

## Phase 3 & 4 — SAST, Configuration & DAST Findings

${findingsMd}

---

## Phase 4 — Live DAST Summary
${dast.executed ? `Live non-destructive checks executed against \`${dast.baseUrl}\` (${dast.checks.length} checks).` : 'No live `API_BASE_URL` was active during this run; non-destructive DAST script (`scripts/security/dast-scan.js`) is ready for staging/live URLs and automated in `.github/workflows/security-review.yml`.'}
`;
  fs.writeFileSync(path.join(OUT_DIR, 'security-review.md'), reviewMd);

  // 3. dependency-report.md
  const depRows = dependencies
    .map((d) => `| ${d.ecosystem} | \`${d.package}\` | ${d.kind} | ${d.currentVersion} | ${d.latestVersion} | **${d.severity}** | ${d.cveOrAdvisory} | ${d.remediation} |`)
    .join('\n');

  const depMd = `# Dependency & Supply-Chain Security Report

## Scanners & Coverage
- **Dart / Flutter Dependencies:** Evaluated via \`flutter pub outdated --json\` and \`pubspec.lock\`.
- **Node.js Test Automation Dependencies (\`selenium-tests/\`):** Evaluated via \`npm audit --json\`.
- **CI Scanners Configured in \`.github/workflows/security-review.yml\`:** Semgrep, Trivy, Gitleaks, GitHub Dependency Review, and OWASP Dependency-Check.

## Package Findings & Outdated Packages

| Ecosystem | Package | Kind | Current | Latest | Severity | CVE / Advisory | Remediation |
|---|---|---|---|---|---|---|---|
${depRows || '| All | No flagged items | - | - | - | Info | None | Keep dependencies updated |'}
`;
  fs.writeFileSync(path.join(OUT_DIR, 'dependency-report.md'), depMd);

  // 4. Both Excel workbooks with exact 4 sheets
  await buildExcelWorkbook(
    path.join(OUT_DIR, 'findings.xlsx'),
    findings,
    endpoints,
    dependencies,
    counts,
    score,
    stack,
  );
  await buildExcelWorkbook(
    path.join(OUT_DIR, 'endpoint-inventory.xlsx'),
    findings,
    endpoints,
    dependencies,
    counts,
    score,
    stack,
  );

  console.log(`Generated all reports in ${OUT_DIR}`);
  console.log(`Counts -> Critical: ${counts.Critical}, High: ${counts.High}, Medium: ${counts.Medium}, Low: ${counts.Low}, Score: ${score}/100`);
}

main().catch((err) => {
  console.error('Report generation failed:', err);
  process.exit(1);
});
