const {
  Paragraph, TextRun, HeadingLevel, AlignmentType, ImageRun, Table, TableRow,
  TableCell, WidthType, BorderStyle, ShadingType, convertInchesToTwip,
  PageBreak, PageNumber, Header, Footer, TabStopType, TabStopPosition,
  VerticalAlign, LevelFormat, Bookmark, PageReference, PositionalTab,
  PositionalTabAlignment, PositionalTabRelativeTo, PositionalTabLeader,
} = require("docx");
const fs = require("fs");
const { imageSize: sizeOf } = require("image-size");

const FONT = "Times New Roman";
const CM = (n) => Math.round(n * 566.929);

// ---- basic paragraph builders ---------------------------------------------
function run(text, opts = {}) {
  const { italic, ...rest } = opts;
  return new TextRun({ text, font: FONT, size: 26, ...(italic ? { italics: true } : {}), ...rest });
}

function p(text, opts = {}) {
  const { bold, italic, align, indent, spacingAfter = 160, spacingBefore = 0, runOpts = {}, size } = opts;
  return new Paragraph({
    alignment: align || AlignmentType.JUSTIFIED,
    spacing: { line: 360, lineRule: "auto", after: spacingAfter, before: spacingBefore },
    indent: indent === true ? { firstLine: CM(1.0) } : (typeof indent === "object" ? indent : undefined),
    children: Array.isArray(text) ? text : [run(text, { bold, italic, size: size || 26, ...runOpts })],
  });
}

function pIndent(text, opts = {}) { return p(text, { ...opts, indent: true }); }

function h1Plain(text) {
  return new Paragraph({
    alignment: AlignmentType.CENTER,
    pageBreakBefore: true,
    spacing: { before: 0, after: 300 },
    children: [new TextRun({ text, font: FONT, size: 32, bold: true })],
  });
}

function h1(text, opts = {}) {
  return new Paragraph({
    heading: HeadingLevel.HEADING_1,
    pageBreakBefore: opts.pageBreakBefore !== false,
    alignment: AlignmentType.CENTER,
    spacing: { before: 0, after: 300 },
    children: [new TextRun({ text, font: FONT, size: 32, bold: true })],
  });
}

function h2(text) {
  return new Paragraph({
    heading: HeadingLevel.HEADING_2,
    spacing: { before: 320, after: 160 },
    children: [new TextRun({ text, font: FONT, size: 28, bold: true })],
  });
}

function h3(text) {
  return new Paragraph({
    heading: HeadingLevel.HEADING_3,
    spacing: { before: 240, after: 140 },
    children: [new TextRun({ text, font: FONT, size: 26, bold: true, italics: true })],
  });
}

function h4(text) {
  return new Paragraph({
    heading: HeadingLevel.HEADING_4,
    spacing: { before: 200, after: 120 },
    children: [new TextRun({ text, font: FONT, size: 26, bold: true })],
  });
}

function bullet(text, level = 0) {
  return new Paragraph({
    numbering: { reference: "bullet-list", level },
    spacing: { line: 360, lineRule: "auto", after: 100 },
    children: Array.isArray(text) ? text : [run(text)],
  });
}

function numbered(text, level = 0) {
  return new Paragraph({
    numbering: { reference: "decimal-list", level },
    spacing: { line: 360, lineRule: "auto", after: 100 },
    children: Array.isArray(text) ? text : [run(text)],
  });
}

function center(text, opts = {}) {
  return p(text, { ...opts, align: AlignmentType.CENTER });
}

function pageBreak() {
  return new Paragraph({ children: [new PageBreak()] });
}

let figCounter = 0;
let tblCounter = 0;
let bookmarkSeq = 0;
const figList = [];
const tblList = [];
function resetCounters() { figCounter = 0; tblCounter = 0; bookmarkSeq = 0; figList.length = 0; tblList.length = 0; }
function resetChapterCounters() { figCounter = 0; tblCounter = 0; }

function dotLeaderRow(labelRuns, bookmarkId) {
  return new Paragraph({
    spacing: { after: 100, line: 276, lineRule: "auto" },
    tabStops: [{ type: TabStopType.RIGHT, position: TabStopPosition.MAX }],
    children: [
      ...labelRuns,
      new TextRun({ children: [new PositionalTab({
        alignment: PositionalTabAlignment.RIGHT,
        relativeTo: PositionalTabRelativeTo.MARGIN,
        leader: PositionalTabLeader.DOT,
      })] }),
      new PageReference(bookmarkId, { font: FONT, size: 24 }),
    ],
  });
}

function figure(relPath, caption, opts = {}) {
  const abs = "E:/steptrack/_thesis/diagrams/" + relPath;
  const dims = sizeOf(fs.readFileSync(abs));
  const maxW = opts.maxWidthPx || 560;
  let w = dims.width, h = dims.height;
  if (w > maxW) { h = Math.round((h * maxW) / w); w = maxW; }
  figCounter++;
  bookmarkSeq++;
  const bmId = `fig${bookmarkSeq}`;
  const num = `${opts.chapter || ""}${opts.chapter ? "." : ""}${figCounter}`;
  figList.push({ num, caption, bmId });
  return [
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 160, after: 60 },
      children: [new ImageRun({ data: fs.readFileSync(abs), transformation: { width: w, height: h }, type: pathExt(abs) })],
    }),
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { after: 200 },
      children: [new Bookmark({
        id: bmId,
        children: [new TextRun({ text: `Hình ${num}. ${caption}`, font: FONT, size: 24, bold: true })],
      })],
    }),
  ];
}

function listOfFigures(title) {
  return [h1(title), ...figList.map((f) => dotLeaderRow(
    [new TextRun({ text: `Hình ${f.num}. ${f.caption}`, font: FONT, size: 24 })], f.bmId,
  ))];
}
function listOfTables(title) {
  return [h1(title), ...tblList.map((t) => dotLeaderRow(
    [new TextRun({ text: `Bảng ${t.num}. ${t.caption}`, font: FONT, size: 24 })], t.bmId,
  ))];
}
function pathExt(p) { return p.toLowerCase().endsWith(".jpg") || p.toLowerCase().endsWith(".jpeg") ? "jpg" : "png"; }

function cellText(text, opts = {}) {
  return new TableCell({
    width: opts.width ? { size: opts.width, type: WidthType.DXA } : undefined,
    shading: opts.header ? { type: ShadingType.CLEAR, fill: "D9E2F3" } : (opts.fill ? { type: ShadingType.CLEAR, fill: opts.fill } : undefined),
    verticalAlign: VerticalAlign.CENTER,
    margins: { top: 60, bottom: 60, left: 100, right: 100 },
    children: [new Paragraph({
      alignment: opts.align || AlignmentType.LEFT,
      children: [new TextRun({ text: String(text), font: FONT, size: opts.size || 22, bold: !!opts.header })],
    })],
  });
}

function table(headers, rows, widthsCm, caption, opts = {}) {
  const totalCm = widthsCm.reduce((a, b) => a + b, 0);
  const widths = widthsCm.map(CM);
  const headerRow = new TableRow({
    tableHeader: true,
    children: headers.map((hh, i) => cellText(hh, { header: true, width: widths[i], align: AlignmentType.CENTER })),
  });
  const bodyRows = rows.map((r) => new TableRow({
    children: r.map((c, i) => cellText(c, { width: widths[i] })),
  }));
  const out = [];
  if (caption) {
    tblCounter++;
    bookmarkSeq++;
    const bmId = `tbl${bookmarkSeq}`;
    const num = `${opts.chapter || ""}${opts.chapter ? "." : ""}${tblCounter}`;
    tblList.push({ num, caption, bmId });
    out.push(new Paragraph({
      spacing: { before: 160, after: 60 },
      children: [new Bookmark({
        id: bmId,
        children: [new TextRun({ text: `Bảng ${num}. ${caption}`, font: FONT, size: 24, bold: true })],
      })],
    }));
  }
  out.push(new Table({
    width: { size: CM(totalCm), type: WidthType.DXA },
    columnWidths: widths,
    rows: [headerRow, ...bodyRows],
  }));
  out.push(new Paragraph({ spacing: { after: 200 }, children: [] }));
  return out;
}

module.exports = {
  FONT, CM, run, p, pIndent, h1, h1Plain, h2, h3, h4, bullet, numbered, center, pageBreak,
  figure, table, resetCounters, resetChapterCounters, figList, tblList, listOfFigures, listOfTables, dotLeaderRow,
  Paragraph, TextRun, HeadingLevel, AlignmentType, ImageRun, Table, TableRow, TableCell,
  WidthType, BorderStyle, ShadingType, PageBreak, PageNumber, Header, Footer,
  TabStopType, TabStopPosition, VerticalAlign, LevelFormat, Bookmark, PageReference,
};
