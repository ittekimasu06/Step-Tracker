const TEXTWIDTH_CM = 21 - 3.5 - 2.5; // a4 width minus left/right margins

function pt(docxUnits) {
  return (docxUnits / 20).toFixed(1);
}

function renderOne(b) {
  switch (b.k) {
    case "par": {
      let prefix = b.before ? `\\vspace{${pt(b.before)}pt}\n` : "";
      let body = b.text;
      if (b.leftIndentCm) body = `\\hspace*{${b.leftIndentCm}cm}${body}`;
      if (b.align === "center") body = `\\begin{center}\n${body}\n\\end{center}`;
      else if (b.align === "right") body = `\\begin{flushright}\n${body}\n\\end{flushright}`;
      else body = (b.indent ? "" : "\\noindent ") + body + "\\par";
      let suffix = b.after ? `\n\\vspace{${pt(b.after)}pt}` : "";
      return prefix + body + suffix;
    }
    case "hanging":
      return `\\noindent\\hangindent=1.2cm\\hangafter=1 ${b.text}\\par`;
    case "heading": {
      const cmd = ["", "chapter", "section", "subsection", "subsubsection"][b.level];
      let s = `\\${cmd}*{${b.text}}`;
      if (b.toc) s += `\n\\addcontentsline{toc}{${cmd}}{${b.text}}`;
      return s;
    }
    case "pagebreak":
      return "\\clearpage";
    case "tocplaceholder":
      return "\\renewcommand{\\contentsname}{MỤC LỤC}\n\\tableofcontents";
    case "figure": {
      const w = Math.max(0.3, Math.min(b.widthFrac, 1) * 0.85).toFixed(2);
      return `\\begin{figure}[H]\n\\centering\n\\includegraphics[width=${w}\\textwidth]{diagrams_tikz/${b.base}.pdf}\n\\par\\vspace{4pt}\n\\label{${b.label}}\\textbf{Hình ${b.num}. ${b.caption}}\n\\end{figure}`;
    }
    case "table":
      return renderTable(b);
    case "dotleader":
      return `\\noindent ${b.text}\\dotfill\\pageref{${b.label}}\\par`;
    case "sidebyside":
      return renderSideBySide(b);
    default:
      return "";
  }
}

const TABCOLSEP_CM = (3 / 72.27) * 2.54; // matches \setlength{\tabcolsep}{3pt} in preamble

function renderTable(b) {
  const total = b.widthsCm.reduce((a, c) => a + c, 0);
  const ncols = b.widthsCm.length;
  const overheadCm = ncols * 2 * TABCOLSEP_CM + 0.15; // cell padding + rule/fudge
  const scale = (TEXTWIDTH_CM - overheadCm) / total;
  const cols = b.widthsCm.map((w) => `p{${(w * scale).toFixed(2)}cm}`).join("|");
  let s = "";
  if (b.caption) {
    s += `\\label{${b.label}}\\noindent\\textbf{Bảng ${b.num}. ${b.caption}}\\par\\vspace{4pt}\n`;
  }
  s += `{\\footnotesize\n\\begin{longtable}{|${cols}|}\n\\hline\n`;
  s += `\\rowcolor[HTML]{D9E2F3}` + b.headers.map((h) => `\\textbf{${h}}`).join(" & ") + " \\\\\n\\hline\n\\endhead\n";
  s += b.rows.map((r) => r.join(" & ") + " \\\\\n\\hline\n").join("");
  s += `\\end{longtable}}`;
  return s;
}

function renderSideBySide(b) {
  const L = b.left.join("\\\\ ");
  const R = b.right.join("\\\\ ");
  return `\\noindent\n\\begin{minipage}[t]{0.5\\textwidth}\\centering ${L}\\end{minipage}%\n\\begin{minipage}[t]{0.5\\textwidth}\\centering ${R}\\end{minipage}\\par`;
}

function renderBlocks(blocks) {
  const out = [];
  let i = 0;
  while (i < blocks.length) {
    const b = blocks[i];
    if (b.k === "item") {
      const kind = b.kind;
      const items = [];
      while (i < blocks.length && blocks[i].k === "item" && blocks[i].kind === kind) {
        items.push(blocks[i].text);
        i++;
      }
      const env = kind === "bullet" ? "itemize" : "enumerate";
      out.push(`\\begin{${env}}\n` + items.map((t) => `  \\item ${t}`).join("\n") + `\n\\end{${env}}`);
      continue;
    }
    out.push(renderOne(b));
    i++;
  }
  return out.join("\n\n");
}

module.exports = { renderBlocks };
