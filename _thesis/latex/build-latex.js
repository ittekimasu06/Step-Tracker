const fs = require("fs");
const H = require("./helpers_latex");
const { renderBlocks } = require("./render");

// NOTE: content_latex/*.js build their block arrays eagerly at require() time
// (top-level `const x = [...]` literals), which means figure()/table() calls
// run immediately when each module is first required - BEFORE any wrapper
// call around the returned array. So resetChapterCounters() must run right
// before each require(), in final document order, not after.
H.resetCounters();

const front = require("./content_latex/front");

H.resetChapterCounters();
const { moDau, chuong1 } = require("./content_latex/ch1");

H.resetChapterCounters();
const ch2 = require("./content_latex/ch2");

H.resetChapterCounters();
const ch3 = require("./content_latex/ch3");

H.resetChapterCounters();
const { kiemDinh } = require("./content_latex/ch4");

H.resetChapterCounters();
const { chuong6 } = require("./content_latex/ch6");

const { tailieu } = require("./content_latex/refs");
const { thuatNgu } = require("./content_latex/glossary");

function chapterBlocks(blocks) {
  return blocks;
}

// ---- Section 1: cover pages (no page numbers) ----
const coverTex = renderBlocks([
  ...front.coverPage(),
  { k: "pagebreak" },
  ...front.coverPage(),
]);

// ---- Section 2: front matter (roman numerals) ----
const frontMatterTex = renderBlocks([
  ...front.camDoan, { k: "pagebreak" },
  ...front.camOn, { k: "pagebreak" },
  ...front.tomTat, { k: "pagebreak" },
  { k: "tocplaceholder" },
  ...H.listOfFigures("DANH MỤC HÌNH ẢNH"),
  ...H.listOfTables("DANH MỤC BẢNG BIỂU"),
  ...thuatNgu,
]);

// ---- Section 3: main body (arabic numerals) ----
const bodyTex = renderBlocks([
  ...moDau,
  ...chuong1,
  ...chapterBlocks([...ch2.s21, ...ch2.s22, ...ch2.uc, ...ch2.quyTrinh, ...ch2.bieuDoLop, ...ch2.kienTruc, ...ch2.csdl, ...ch2.baoMat, ...ch2.thuatToan]),
  ...chapterBlocks([...ch3.congNghe, ...ch3.moiTruong, ...ch3.giaoDien, ...ch3.ketQua]),
  ...chapterBlocks(kiemDinh),
  ...chapterBlocks(chuong6),
  ...tailieu,
]);

fs.writeFileSync("generated/cover.tex", coverTex);
fs.writeFileSync("generated/frontmatter.tex", frontMatterTex);
fs.writeFileSync("generated/body.tex", bodyTex);
console.log("wrote generated/{cover,frontmatter,body}.tex");
console.log("figures:", H.figList.length, "tables:", H.tblList.length);
