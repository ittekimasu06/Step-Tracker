const fs = require("fs");
const {
  Document, Packer, Paragraph, TextRun, AlignmentType, Footer, PageNumber,
  TableOfContents, SectionType, NumberFormat, LevelFormat,
} = require("docx");
const H = require("./helpers");
const { CM } = H;

H.resetCounters();

const front = require("./content/front");
const { moDau, chuong1 } = require("./content/ch1");
const ch2 = require("./content/ch2");
const ch3 = require("./content/ch3");
const { kiemDinh } = require("./content/ch4");
const { chuong5 } = require("./content/ch5");
const { chuong6 } = require("./content/ch6");
const { tailieu } = require("./content/refs");
const { thuatNgu } = require("./content/glossary");
const appA = require("./content/appendix");
const appBCDE = require("./content/appendix2");

const PAGE = { width: CM(21), height: CM(29.7) };
const MARGIN = { top: CM(2.5), bottom: CM(2.5), left: CM(3.5), right: CM(2.5) };

function footer() {
  return new Footer({
    children: [new Paragraph({
      alignment: AlignmentType.CENTER,
      children: [new TextRun({ children: [PageNumber.CURRENT], font: H.FONT, size: 24 })],
    })],
  });
}

// ---- Chapter 2 pieces need figure/table counters reset between chapters --
function chapter(num, blocks) {
  H.resetChapterCounters();
  return blocks;
}

const doc = new Document({
  creator: front.STUDENT,
  title: front.TITLE_1 + " " + front.TITLE_2,
  styles: {
    default: {
      document: { run: { font: H.FONT, size: 26 } },
      heading1: { run: { font: H.FONT, size: 32, bold: true }, paragraph: { spacing: { before: 0, after: 300 }, keepNext: true } },
      heading2: { run: { font: H.FONT, size: 28, bold: true }, paragraph: { spacing: { before: 320, after: 160 }, keepNext: true } },
      heading3: { run: { font: H.FONT, size: 26, bold: true, italics: true }, paragraph: { spacing: { before: 240, after: 140 }, keepNext: true } },
      heading4: { run: { font: H.FONT, size: 26, bold: true }, paragraph: { spacing: { before: 200, after: 120 }, keepNext: true } },
    },
  },
  numbering: {
    config: [
      { reference: "bullet-list", levels: [{ level: 0, format: LevelFormat.BULLET, text: "-", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: CM(0.8), hanging: CM(0.4) } } } }] },
      { reference: "decimal-list", levels: [{ level: 0, format: LevelFormat.DECIMAL, text: "%1.", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: CM(0.8), hanging: CM(0.4) } } } }] },
    ],
  },
  sections: [
    // ---- Section 1: bìa ngoài + bìa phụ, không đánh số trang ----
    {
      properties: { page: { size: PAGE, margin: MARGIN }, type: SectionType.NEXT_PAGE },
      children: [...front.coverPage(), H.pageBreak(), ...front.coverPage()],
    },
    // ---- Section 2: front matter, số La Mã thường ----
    {
      properties: {
        page: { size: PAGE, margin: MARGIN, pageNumbers: { start: 1, formatType: NumberFormat.LOWER_ROMAN } },
        type: SectionType.NEXT_PAGE,
      },
      footers: { default: footer() },
      children: [
        ...front.camDoan, H.pageBreak(),
        ...front.camOn, H.pageBreak(),
        ...front.tomTat, H.pageBreak(),
        H.h1Plain("MỤC LỤC"),
        new TableOfContents("Mục lục", { hyperlink: true, headingStyleRange: "1-4" }),
        ...H.listOfFigures("DANH MỤC HÌNH ẢNH"),
        ...H.listOfTables("DANH MỤC BẢNG BIỂU"),
        ...thuatNgu,
      ],
    },
    // ---- Section 3: nội dung chính, số Ả Rập ----
    {
      properties: {
        page: { size: PAGE, margin: MARGIN, pageNumbers: { start: 1, formatType: NumberFormat.DECIMAL } },
        type: SectionType.NEXT_PAGE,
      },
      footers: { default: footer() },
      children: [
        ...moDau,
        ...chuong1,
        ...chapter(2, [
          ...ch2.s21, ...ch2.s22, ...ch2.uc, ...ch2.quyTrinh, ...ch2.bieuDoLop, ...ch2.kienTruc, ...ch2.csdl, ...ch2.baoMat,
        ]),
        ...chapter(3, [...ch3.congNghe, ...ch3.moiTruong, ...ch3.giaoDien]),
        ...chapter(4, kiemDinh),
        ...chapter(5, chuong5),
        ...chapter(6, chuong6),
        ...tailieu,
        ...chapter("A", appA.A),
        ...chapter("B", appBCDE.B),
        ...chapter("C", appBCDE.C),
        ...chapter("D", appBCDE.D),
        ...chapter("E", appBCDE.E),
      ],
    },
  ],
});

Packer.toBuffer(doc).then((buf) => {
  fs.writeFileSync("E:/steptrack/_thesis/build/DoAnTotNghiep_NguyenDucDoanh.docx", buf);
  console.log("wrote docx,", buf.length, "bytes");
});
