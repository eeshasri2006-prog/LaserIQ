#!/usr/bin/env node
/**
 * CI Quality Gate: Fail ONLY when Critical vulnerabilities > 0.
 */

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(process.argv[2] || process.cwd());
const summaryJson = path.join(ROOT, '.security-tmp', 'summary.json');

if (!fs.existsSync(summaryJson)) {
  console.error('Security summary.json not found; failing safety gate.');
  process.exit(1);
}

const summary = JSON.parse(fs.readFileSync(summaryJson, 'utf8'));
console.log(
  `Gate Check -> Critical: ${summary.counts.Critical}, High: ${summary.counts.High}, Medium: ${summary.counts.Medium}, Low: ${summary.counts.Low}, Score: ${summary.score}/100`,
);

if (summary.counts.Critical > 0) {
  console.error(`BUILD FAILED: ${summary.counts.Critical} Critical vulnerability(ies) detected.`);
  process.exit(1);
}

console.log('PASSED: Zero Critical vulnerabilities detected (High/Medium/Low reported as warnings).');
