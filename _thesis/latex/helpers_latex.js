// Mirrors the public API of ../helpers.js (docx) but emits LaTeX block objects instead.
// Content files in content_latex/ require this module as `H` and call the same
// function names (p, h1, h2, h3, h4, bullet, numbered, center, pageBreak, figure,
// table, run, pIndent, resetCounters, resetChapterCounters, listOfFigures, listOfTables).

const FONT = "Times New Roman"; // unused, kept for API compatibility
const CM = (n) => n; // unused, kept for API compatibility (docx used twips; latex blocks carry cm directly)

function escapeLatex(str) {
  return String(str)
    .replace(/\\/g, "\\textbackslash{}")
    .replace(/([#$%&_{}])/g, "\\$1")
    .replace(/~/g, "\\textasciitilde{}")
    .replace(/\^/g, "\\textasciicircum{}")
    .replace(/ {3,}/g, " \\hspace{1cm} ")
    .replace(/\n/g, "\\newline ")
    .replace(/\\_/g, "\\_\\allowbreak ")
    .replace(/\//g, "/\\allowbreak ");
}

function run(text, opts = {}) {
  let t = escapeLatex(text);
  if (opts.bold) t = `\\textbf{${t}}`;
  if (opts.italic) t = `\\textit{${t}}`;
  if (opts.size && opts.size !== 26) {
    const pt = opts.size / 2;
    t = `{\\fontsize{${pt}pt}{${Math.round(pt * 1.3)}pt}\\selectfont ${t}}`;
  }
  return t;
}

function joinText(text, opts = {}) {
  if (Array.isArray(text)) return text.join("");
  return run(text, opts);
}

const ALIGN = { LEFT: "left", RIGHT: "right", CENTER: "center", JUSTIFIED: "justify" };

function p(text, opts = {}) {
  const { bold, italic, align, indent, spacingAfter, spacingBefore, size } = opts;
  const leftIndentCm = (indent && typeof indent === "object" && indent.left) ? indent.left : undefined;
  return {
    k: "par",
    text: joinText(text, { bold, italic, size }),
    align: align || "justify",
    indent: indent === true,
    leftIndentCm,
    before: spacingBefore,
    after: spacingAfter,
  };
}

function pIndent(text, opts = {}) { return p(text, { ...opts, indent: true }); }

function hanging(text, opts = {}) {
  return { k: "hanging", text: joinText(text, opts) };
}

function h1Plain(text) {
  return { k: "heading", level: 1, text: escapeLatex(text), toc: false };
}
function h1(text) {
  return { k: "heading", level: 1, text: escapeLatex(text), toc: true };
}
function h2(text) {
  return { k: "heading", level: 2, text: escapeLatex(text), toc: true };
}
function h3(text) {
  return { k: "heading", level: 3, text: escapeLatex(text), toc: true };
}
function h4(text) {
  return { k: "heading", level: 4, text: escapeLatex(text), toc: true };
}

function bullet(text, level = 0) {
  return { k: "item", kind: "bullet", level, text: joinText(text) };
}
function numbered(text, level = 0) {
  return { k: "item", kind: "numbered", level, text: joinText(text) };
}

function center(text, opts = {}) {
  return p(text, { ...opts, align: "center" });
}

function pageBreak() {
  return { k: "pagebreak" };
}

function sideBySide(leftLines, rightLines) {
  return { k: "sidebyside", left: leftLines, right: rightLines };
}

let figCounter = 0, tblCounter = 0, labelSeq = 0;
const figList = [], tblList = [];
function resetCounters() { figCounter = 0; tblCounter = 0; labelSeq = 0; figList.length = 0; tblList.length = 0; }
function resetChapterCounters() { figCounter = 0; tblCounter = 0; }

function figure(relPath, caption, opts = {}) {
  figCounter++;
  labelSeq++;
  const base = relPath.replace(/\.(png|jpg|jpeg)$/i, "");
  const label = `fig${labelSeq}`;
  const num = `${opts.chapter || ""}${opts.chapter ? "." : ""}${figCounter}`;
  figList.push({ num, caption, label });
  return [{
    k: "figure",
    base,
    num,
    caption: escapeLatex(caption),
    label,
    widthFrac: opts.maxWidthPx ? Math.min(opts.maxWidthPx / 560, 1) : 1,
  }];
}

function table(headers, rows, widthsCm, caption, opts = {}) {
  const out = [];
  let num = null, label = null;
  if (caption) {
    tblCounter++;
    labelSeq++;
    label = `tbl${labelSeq}`;
    num = `${opts.chapter || ""}${opts.chapter ? "." : ""}${tblCounter}`;
    tblList.push({ num, caption, label });
  }
  out.push({
    k: "table",
    headers: headers.map((h) => escapeLatex(h)),
    rows: rows.map((r) => r.map((c) => escapeLatex(c))),
    widthsCm,
    caption: caption ? escapeLatex(caption) : null,
    num, label,
  });
  return out;
}

function listOfFigures(title) {
  return [h1(title), ...figList.map((f) => ({ k: "dotleader", text: `Hình ${f.num}. ${escapeLatex(f.caption)}`, label: f.label }))];
}
function listOfTables(title) {
  return [h1(title), ...tblList.map((t) => ({ k: "dotleader", text: `Bảng ${t.num}. ${escapeLatex(t.caption)}`, label: t.label }))];
}

module.exports = {
  FONT, CM, run, p, pIndent, hanging, h1, h1Plain, h2, h3, h4, bullet, numbered, center, pageBreak,
  sideBySide, figure, table, resetCounters, resetChapterCounters, figList, tblList,
  listOfFigures, listOfTables, escapeLatex,
  // compatibility no-ops for the two raw-docx call sites (front.js, refs.js) after patching:
  AlignmentType: ALIGN,
};
