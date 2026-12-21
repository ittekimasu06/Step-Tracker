const fs = require("fs");

// participants: array of label strings (left to right)
// steps: array of either
//   ["msg", fromIdx, toIdx, "label", opts?]   opts.dashed = true for return messages
//   ["self", idx, "label"]                     self-call loop
//   ["note", idxFrom, idxTo, "text"]           note box spanning lifelines (idxFrom<=idxTo)
function seqDiagram(file, participants, steps, opts = {}) {
  const colW = opts.colW || 3.6;
  const stepH = opts.stepH || 0.95;
  const n = participants.length;
  const width = colW * (n - 1) + 2;
  // pre-compute total height: each step consumes stepH, notes consume extra for wrapped lines
  let y = 0.3;
  const positions = [];
  steps.forEach((st) => {
    if (st[0] === "note") {
      const text = st[3];
      const widthCm = (st[2] - st[1]) * colW + 2.0;
      const charsPerLine = Math.max(18, Math.floor(widthCm * 4.2));
      const lines = Math.ceil(text.length / charsPerLine);
      positions.push(0.55 + 0.42 * lines);
    } else if (st[0] === "self") {
      positions.push(stepH * 1.9);
    } else {
      positions.push(stepH);
    }
  });
  const totalH = 1.6 + positions.reduce((a, b) => a + b, 0);

  let s = `\\documentclass[border=6pt]{standalone}\n\\input{style.tex}\n\\begin{document}\n`;
  s += `\\begin{tikzpicture}[yscale=-1]\n`; // yscale=-1 so y grows downward naturally with increasing coordinates
  // participant headers + lifelines
  participants.forEach((p, i) => {
    const x = (i * colW).toFixed(2);
    s += `\\node[actorbox, minimum width=2.8cm] (p${i}) at (${x},0) {${p}};\n`;
    s += `\\draw[dashed, black!50] (${x},0.55) -- (${x},${totalH.toFixed(2)});\n`;
  });

  y = 1.5;
  steps.forEach((st, k) => {
    if (st[0] === "msg") {
      const [, fromI, toI, label, o] = st;
      const xf = (fromI * colW).toFixed(2);
      const xt = (toI * colW).toFixed(2);
      const style = o && o.dashed ? "dashed, -{Latex[length=2mm]}, black!70" : "-{Latex[length=2.2mm]}, thick";
      s += `\\draw[${style}] (${xf},${y.toFixed(2)}) -- node[arrlbl, above]{${label}} (${xt},${y.toFixed(2)});\n`;
      y += positions[k];
    } else if (st[0] === "self") {
      const [, idx, label] = st;
      const x = (idx * colW).toFixed(2);
      const x2 = (idx * colW + 1.3).toFixed(2);
      s += `\\draw[thick, -{Latex[length=2.2mm]}] (${x},${y.toFixed(2)}) -- (${x2},${y.toFixed(2)}) -- node[arrlbl, right, text width=3.2cm]{${label}} (${x2},${(y + 0.6).toFixed(2)}) -- (${x},${(y + 0.6).toFixed(2)});\n`;
      y += positions[k];
    } else if (st[0] === "note") {
      const [, fromI, toI, text] = st;
      const xf = (fromI * colW - 1.1).toFixed(2);
      const xt = (toI * colW + 1.1).toFixed(2);
      s += `\\node[note, text width=${(toI - fromI) * colW + 2.0}cm] at (${((fromI * colW + toI * colW) / 2).toFixed(2)},${(y + positions[k] / 2 - 0.1).toFixed(2)}) {${text}};\n`;
      y += positions[k];
    }
  });

  s += `\\end{tikzpicture}\n\\end{document}\n`;
  fs.writeFileSync(file, s);
}

module.exports = { seqDiagram };
