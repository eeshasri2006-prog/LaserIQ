const fs = require('fs');
const path = require('path');
const ExcelJS = require('exceljs');
const { buildTestCatalog } = require('./test-cases-catalog');

async function generateExcelReport(executionOverrides = new Map(), meta = {}) {
  const catalog = buildTestCatalog();

  for (const tc of catalog) {
    if (tc.testKey && executionOverrides.has(tc.testKey)) {
      const result = executionOverrides.get(tc.testKey);
      tc.status = result.status;
      tc.actualResult = result.actualResult;
      tc.durationMs = result.durationMs ?? '';
    }
  }

  const workbook = new ExcelJS.Workbook();
  workbook.creator = 'Laser IQ QA Automation';
  workbook.created = new Date();

  const summarySheet = workbook.addWorksheet('Summary', {
    views: [{ showGridLines: true }],
  });
  const detailsSheet = workbook.addWorksheet('Test Details', {
    views: [{ state: 'frozen', ySplit: 1 }],
  });

  // ─────────────────────────────────────────────────────────────
  // SHEET 2: TEST DETAILS (populate first so row count is exact)
  // ─────────────────────────────────────────────────────────────
  detailsSheet.columns = [
    { header: 'Test ID', key: 'id', width: 11 },
    { header: 'Module', key: 'module', width: 24 },
    { header: 'Screen / Component', key: 'screen', width: 28 },
    { header: 'Test Case Title', key: 'title', width: 46 },
    { header: 'Preconditions', key: 'preconditions', width: 28 },
    { header: 'Test Steps', key: 'steps', width: 38 },
    { header: 'Test Data', key: 'testData', width: 28 },
    { header: 'Expected Result', key: 'expected', width: 44 },
    { header: 'Status', key: 'status', width: 13 },
    { header: 'Actual Result', key: 'actualResult', width: 38 },
    { header: 'Priority', key: 'priority', width: 12 },
    { header: 'Execution Type', key: 'automation', width: 22 },
    { header: 'Duration (ms)', key: 'durationMs', width: 14 },
  ];

  const headerRow = detailsSheet.getRow(1);
  headerRow.height = 28;
  headerRow.eachCell((cell) => {
    cell.font = { bold: true, color: { argb: 'FFFFFFFF' }, size: 11 };
    cell.fill = {
      type: 'pattern',
      pattern: 'solid',
      fgColor: { argb: 'FF1565C0' },
    };
    cell.alignment = { vertical: 'middle', horizontal: 'center', wrapText: true };
    cell.border = {
      top: { style: 'thin', color: { argb: 'FFB0BEC5' } },
      bottom: { style: 'thin', color: { argb: 'FFB0BEC5' } },
      left: { style: 'thin', color: { argb: 'FFB0BEC5' } },
      right: { style: 'thin', color: { argb: 'FFB0BEC5' } },
    };
  });

  catalog.forEach((tc, idx) => {
    const row = detailsSheet.addRow(tc);
    row.height = 34;
    const isAlt = idx % 2 === 1;
    row.eachCell((cell, colNumber) => {
      cell.alignment = {
        vertical: 'top',
        horizontal: colNumber === 1 || colNumber === 9 || colNumber === 11 || colNumber === 13 ? 'center' : 'left',
        wrapText: true,
      };
      cell.border = {
        top: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        bottom: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      };
      if (isAlt && colNumber !== 9) {
        cell.fill = {
          type: 'pattern',
          pattern: 'solid',
          fgColor: { argb: 'FFF8FAFC' },
        };
      }
    });

    const statusCell = row.getCell(9);
    if (tc.status === 'Pass') {
      statusCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFE8F5E9' } };
      statusCell.font = { bold: true, color: { argb: 'FF2E7D32' } };
    } else if (tc.status === 'Fail') {
      statusCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFFFEBEE' } };
      statusCell.font = { bold: true, color: { argb: 'FFC62828' } };
    } else {
      statusCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFFFF8E1' } };
      statusCell.font = { bold: true, color: { argb: 'FFEF6C00' } };
    }
  });

  const lastDetailRow = catalog.length + 1;
  detailsSheet.autoFilter = {
    from: 'A1',
    to: `M${lastDetailRow}`,
  };

  // ─────────────────────────────────────────────────────────────
  // SHEET 1: SUMMARY
  // ─────────────────────────────────────────────────────────────
  summarySheet.columns = [
    { width: 34 },
    { width: 16 },
    { width: 14 },
    { width: 14 },
    { width: 14 },
    { width: 16 },
  ];

  summarySheet.mergeCells('A1:F1');
  const titleCell = summarySheet.getCell('A1');
  titleCell.value = 'Laser IQ Web Application — Selenium E2E Test Summary & Report';
  titleCell.font = { bold: true, size: 16, color: { argb: 'FFFFFFFF' } };
  titleCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF1565C0' } };
  titleCell.alignment = { vertical: 'middle', horizontal: 'left', indent: 1 };
  summarySheet.getRow(1).height = 36;

  const metaRows = [
    ['Project / Firebase ID', 'Laser IQ (laseriq-3a854, region asia-south1)'],
    ['Target Frontend URL', meta.baseUrl || 'http://localhost:8080'],
    ['Test Framework', 'Selenium WebDriver (Node.js) + ChromeDriver + ExcelJS'],
    ['Report Generated At', new Date().toISOString()],
  ];
  metaRows.forEach((m, i) => {
    const r = summarySheet.getRow(i + 2);
    r.height = 22;
    r.getCell(1).value = m[0];
    r.getCell(1).font = { bold: true, color: { argb: 'FF334155' } };
    summarySheet.mergeCells(`B${i + 2}:F${i + 2}`);
    r.getCell(2).value = m[1];
    r.getCell(2).font = { color: { argb: 'FF0F172A' } };
  });

  // Overall Metrics Header
  const overallHeaderRow = summarySheet.getRow(7);
  overallHeaderRow.height = 26;
  summarySheet.mergeCells('A7:B7');
  overallHeaderRow.getCell(1).value = 'Overall Execution Summary';
  overallHeaderRow.getCell(1).font = { bold: true, size: 12, color: { argb: 'FFFFFFFF' } };
  overallHeaderRow.getCell(1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF1E88E5' } };
  overallHeaderRow.getCell(1).alignment = { vertical: 'middle', indent: 1 };

  const overallMetrics = [
    ['Total Test Cases', { formula: `COUNTA('Test Details'!A2:A${lastDetailRow})` }],
    ['Passed', { formula: `COUNTIF('Test Details'!I2:I${lastDetailRow},"Pass")` }],
    ['Failed', { formula: `COUNTIF('Test Details'!I2:I${lastDetailRow},"Fail")` }],
    ['Not Run / Pending Live Env', { formula: `COUNTIF('Test Details'!I2:I${lastDetailRow},"Not Run")` }],
    ['Pass Rate (%)', { formula: 'IF(B8=0,0,B9/B8)' }],
  ];
  overallMetrics.forEach((om, i) => {
    const rowIdx = 8 + i;
    const r = summarySheet.getRow(rowIdx);
    r.height = 22;
    r.getCell(1).value = om[0];
    r.getCell(1).font = { bold: true };
    r.getCell(2).value = om[1];
    r.getCell(2).alignment = { horizontal: 'center' };
    if (om[0] === 'Pass Rate (%)') {
      r.getCell(2).numFmt = '0.0%';
    }
    for (let c = 1; c <= 2; c++) {
      r.getCell(c).border = {
        top: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        bottom: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      };
    }
  });

  // Module Breakdown Table
  const modTitleRow = summarySheet.getRow(14);
  modTitleRow.height = 26;
  const modHeaders = ['Module', 'Total Cases', 'Passed', 'Failed', 'Not Run', 'Pass Rate'];
  modHeaders.forEach((h, idx) => {
    const cell = modTitleRow.getCell(idx + 1);
    cell.value = h;
    cell.font = { bold: true, color: { argb: 'FFFFFFFF' } };
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF1565C0' } };
    cell.alignment = { vertical: 'middle', horizontal: idx === 0 ? 'left' : 'center' };
  });

  const modules = [...new Set(catalog.map((c) => c.module))];
  modules.forEach((modName, idx) => {
    const rowIdx = 15 + idx;
    const r = summarySheet.getRow(rowIdx);
    r.height = 22;
    r.getCell(1).value = modName;
    r.getCell(2).value = { formula: `COUNTIF('Test Details'!B2:B${lastDetailRow},A${rowIdx})` };
    r.getCell(3).value = { formula: `COUNTIFS('Test Details'!B2:B${lastDetailRow},A${rowIdx},'Test Details'!I2:I${lastDetailRow},"Pass")` };
    r.getCell(4).value = { formula: `COUNTIFS('Test Details'!B2:B${lastDetailRow},A${rowIdx},'Test Details'!I2:I${lastDetailRow},"Fail")` };
    r.getCell(5).value = { formula: `COUNTIFS('Test Details'!B2:B${lastDetailRow},A${rowIdx},'Test Details'!I2:I${lastDetailRow},"Not Run")` };
    r.getCell(6).value = { formula: `IF(B${rowIdx}=0,0,C${rowIdx}/B${rowIdx})` };
    r.getCell(6).numFmt = '0.0%';

    for (let c = 1; c <= 6; c++) {
      const cell = r.getCell(c);
      cell.alignment = { vertical: 'middle', horizontal: c === 1 ? 'left' : 'center' };
      cell.border = {
        top: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        bottom: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      };
    }
  });

  const modTotalRowIdx = 15 + modules.length;
  const modTotalRow = summarySheet.getRow(modTotalRowIdx);
  modTotalRow.height = 24;
  modTotalRow.getCell(1).value = 'Total';
  modTotalRow.getCell(2).value = { formula: `SUM(B15:B${modTotalRowIdx - 1})` };
  modTotalRow.getCell(3).value = { formula: `SUM(C15:C${modTotalRowIdx - 1})` };
  modTotalRow.getCell(4).value = { formula: `SUM(D15:D${modTotalRowIdx - 1})` };
  modTotalRow.getCell(5).value = { formula: `SUM(E15:E${modTotalRowIdx - 1})` };
  modTotalRow.getCell(6).value = { formula: `IF(B${modTotalRowIdx}=0,0,C${modTotalRowIdx}/B${modTotalRowIdx})` };
  modTotalRow.getCell(6).numFmt = '0.0%';
  for (let c = 1; c <= 6; c++) {
    const cell = modTotalRow.getCell(c);
    cell.font = { bold: true };
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFEFF6FF' } };
    cell.alignment = { vertical: 'middle', horizontal: c === 1 ? 'left' : 'center' };
    cell.border = {
      top: { style: 'medium', color: { argb: 'FF1565C0' } },
      bottom: { style: 'medium', color: { argb: 'FF1565C0' } },
      left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
    };
  }

  // Priority Breakdown Table
  const prioStart = modTotalRowIdx + 2;
  const prioHeader = summarySheet.getRow(prioStart);
  prioHeader.height = 24;
  ['Priority', 'Total Cases', 'Passed', 'Failed', 'Not Run', 'Pass Rate'].forEach((h, idx) => {
    const cell = prioHeader.getCell(idx + 1);
    cell.value = h;
    cell.font = { bold: true, color: { argb: 'FFFFFFFF' } };
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF0284C7' } };
    cell.alignment = { vertical: 'middle', horizontal: idx === 0 ? 'left' : 'center' };
  });

  ['Critical', 'High', 'Medium', 'Low'].forEach((prio, idx) => {
    const rowIdx = prioStart + 1 + idx;
    const r = summarySheet.getRow(rowIdx);
    r.height = 22;
    r.getCell(1).value = prio;
    r.getCell(2).value = { formula: `COUNTIF('Test Details'!K2:K${lastDetailRow},A${rowIdx})` };
    r.getCell(3).value = { formula: `COUNTIFS('Test Details'!K2:K${lastDetailRow},A${rowIdx},'Test Details'!I2:I${lastDetailRow},"Pass")` };
    r.getCell(4).value = { formula: `COUNTIFS('Test Details'!K2:K${lastDetailRow},A${rowIdx},'Test Details'!I2:I${lastDetailRow},"Fail")` };
    r.getCell(5).value = { formula: `COUNTIFS('Test Details'!K2:K${lastDetailRow},A${rowIdx},'Test Details'!I2:I${lastDetailRow},"Not Run")` };
    r.getCell(6).value = { formula: `IF(B${rowIdx}=0,0,C${rowIdx}/B${rowIdx})` };
    r.getCell(6).numFmt = '0.0%';
    for (let c = 1; c <= 6; c++) {
      const cell = r.getCell(c);
      cell.alignment = { vertical: 'middle', horizontal: c === 1 ? 'left' : 'center' };
      cell.border = {
        top: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        bottom: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        left: { style: 'thin', color: { argb: 'FFE2E8F0' } },
        right: { style: 'thin', color: { argb: 'FFE2E8F0' } },
      };
    }
  });

  const reportsDir = path.join(__dirname, 'reports');
  fs.mkdirSync(reportsDir, { recursive: true });
  const outputPath = path.join(reportsDir, 'LaserIQ_E2E_Test_Report.xlsx');
  await workbook.xlsx.writeFile(outputPath);

  return { outputPath, totalCases: catalog.length };
}

if (require.main === module) {
  generateExcelReport()
    .then(({ outputPath, totalCases }) => {
      console.log(`Generated Excel report (${totalCases} test cases): ${outputPath}`);
    })
    .catch((err) => {
      console.error('Failed to generate Excel report:', err);
      process.exit(1);
    });
}

module.exports = { generateExcelReport };
