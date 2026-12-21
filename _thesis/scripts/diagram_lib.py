# -*- coding: utf-8 -*-
"""Reusable primitives for hand-drawn-style UML diagrams (matplotlib backend).
Used to generate every figure embedded in the thesis docx."""
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch, Ellipse, Circle, Rectangle, PathPatch
from matplotlib.path import Path
import textwrap

FONT = "DejaVu Sans"
INK = "#1a1a1a"
BOX_EDGE = "#2b2b2b"
BOX_FACE = "#f4f6f8"
HEAD_FACE = "#dbe7f5"
ACCENT = "#c0392b"
MUTED = "#5a5a5a"

plt.rcParams["font.family"] = FONT
plt.rcParams["svg.fonttype"] = "none"


def new_fig(w, h):
    fig, ax = plt.subplots(figsize=(w, h))
    ax.set_xlim(0, w)
    ax.set_ylim(h, 0)  # (0,0) at top-left, y grows downward -- easier to reason about layout
    ax.axis("off")
    return fig, ax


def save(fig, path, pad=0.12):
    fig.savefig(path, dpi=170, bbox_inches="tight", pad_inches=pad, facecolor="white")
    plt.close(fig)


def wrap(s, width):
    return "\n".join(textwrap.wrap(s, width)) if s else ""


# ---------------------------------------------------------------- boxes ----
def box(ax, x, y, w, h, title=None, lines=None, face=BOX_FACE, edge=BOX_EDGE,
        title_face=None, fontsize=10.5, title_fontsize=11.5, radius=0.06,
        align="center", lw=1.3, title_bold=True, header_h=None):
    """A rounded rectangle, optionally with a shaded title header and a list
    of body lines (used for class-diagram attribute/method boxes)."""
    r = FancyBboxPatch((x, y), w, h, boxstyle=f"round,pad=0,rounding_size={radius}",
                        linewidth=lw, edgecolor=edge, facecolor=face, zorder=2)
    ax.add_patch(r)
    cy = y
    if title is not None:
        th = header_h if header_h else (0.42 if lines else h)
        if lines and title_face:
            head = FancyBboxPatch((x, y), w, th, boxstyle=f"round,pad=0,rounding_size={radius}",
                                   linewidth=0, facecolor=title_face, zorder=3)
            ax.add_patch(head)
            # square off the bottom corners of the header so it reads as a divider
            ax.add_patch(Rectangle((x, y + th - radius), w, radius, facecolor=title_face,
                                    edgecolor="none", zorder=3))
        ax.text(x + w / 2, y + (th / 2 if lines else h / 2), title, ha="center", va="center",
                fontsize=title_fontsize, fontweight="bold" if title_bold else "normal",
                color=INK, zorder=4, family=FONT)
        if lines:
            ax.plot([x, x + w], [y + th, y + th], color=edge, lw=lw, zorder=4)
            cy = y + th
    if lines:
        pad = 0.10
        n = len(lines)
        avail = (y + h) - cy
        step = avail / max(n, 1)
        for i, ln in enumerate(lines):
            ax.text(x + pad, cy + step * i + step / 2, ln, ha="left", va="center",
                    fontsize=fontsize, color=INK, zorder=4, family=FONT)
    return (x, y, w, h)


def actor(ax, x, y, label, scale=1.0, fontsize=10.5):
    """Simple UML stick-figure actor, head centred at (x,y)."""
    s = 0.33 * scale
    head = Circle((x, y - 1.55 * s), s * 0.55, facecolor="white", edgecolor=INK, lw=1.4, zorder=5)
    ax.add_patch(head)
    ax.plot([x, x], [y - s, y + 0.9 * s], color=INK, lw=1.4, zorder=5)
    ax.plot([x - s * 1.1, x + s * 1.1], [y - 0.55 * s, y - 0.55 * s], color=INK, lw=1.4, zorder=5)
    ax.plot([x, x - s * 0.95], [y + 0.9 * s, y + 1.75 * s], color=INK, lw=1.4, zorder=5)
    ax.plot([x, x + s * 0.95], [y + 0.9 * s, y + 1.75 * s], color=INK, lw=1.4, zorder=5)
    ax.text(x, y + 2.15 * s, label, ha="center", va="top", fontsize=fontsize,
            fontweight="bold", family=FONT, color=INK, zorder=5)


def ellipse_uc(ax, x, y, w, h, label, fontsize=9.6, face="white"):
    e = Ellipse((x, y), w, h, facecolor=face, edgecolor=BOX_EDGE, lw=1.3, zorder=3)
    ax.add_patch(e)
    ax.text(x, y, wrap(label, 20), ha="center", va="center", fontsize=fontsize,
            family=FONT, color=INK, zorder=4)
    return (x, y, w, h)


def arrow(ax, p1, p2, style="-|>", lw=1.3, color=INK, ls="solid", rad=0.0, zorder=3):
    a = FancyArrowPatch(p1, p2, arrowstyle=style, mutation_scale=13, lw=lw,
                         color=color, linestyle=ls, shrinkA=0, shrinkB=0,
                         connectionstyle=f"arc3,rad={rad}", zorder=zorder)
    ax.add_patch(a)
    return a


def labeled_arrow(ax, p1, p2, label, style="-|>", lw=1.3, color=INK, ls="solid",
                   rad=0.0, fontsize=9, dy=-0.1, dx=0.0, ha="center"):
    arrow(ax, p1, p2, style=style, lw=lw, color=color, ls=ls, rad=rad)
    mx, my = (p1[0] + p2[0]) / 2 + dx, (p1[1] + p2[1]) / 2 + dy
    ax.text(mx, my, label, ha=ha, va="center", fontsize=fontsize, family=FONT,
            color=INK, zorder=6,
            bbox=dict(boxstyle="round,pad=0.12", facecolor="white", edgecolor="none", alpha=0.92))


def dep_label(ax, p1, p2, text, dy=-0.12):
    mx, my = (p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2 + dy
    ax.text(mx, my, text, ha="center", va="center", fontsize=8.6, style="italic",
            family=FONT, color=MUTED, zorder=6,
            bbox=dict(boxstyle="round,pad=0.1", facecolor="white", edgecolor="none", alpha=0.9))


# ---------------------------------------------------------- sequence diag --
def sequence_diagram(path, title, actors, messages, width=11.5, box_w=1.9, box_h=0.5, top=1.0):
    """actors: list[str]; messages: list of dict(from,to,text,kind,note,self).
    kind in {sync,return}; 'return' draws a dashed arrow. 'self' draws a small
    self-loop. 'note' (optional str) adds a note box spanning from/to right after
    this message. Simplified (no activation bars) for robustness."""
    n = len(actors)
    margin = box_w / 2 + 0.15
    gap = (width - 2 * margin) / max(n - 1, 1)
    xs = [margin + i * gap for i in range(n)]
    row_h = 0.6
    note_rows = sum(1 for m in messages if m.get("note"))
    h = top + box_h + 0.55 + row_h * len(messages) + 0.5 * note_rows + box_h + 0.55
    fig, ax = new_fig(width, h)
    ax.text(width / 2, 0.42, title, ha="center", va="center", fontsize=13.5,
            fontweight="bold", family=FONT, color=INK)
    for x, name in zip(xs, actors):
        box(ax, x - box_w / 2, top, box_w, box_h, title=wrap(name, 16), fontsize=9.6,
            title_fontsize=9.6, face=HEAD_FACE)
    y = top + box_h + 0.55
    for m in messages:
        fi, ti = actors.index(m["from"]), actors.index(m["to"])
        fx, tx = xs[fi], xs[ti]
        kind = m.get("kind", "sync")
        ls = "solid" if kind != "return" else (0, (5, 3))
        if fi == ti:
            ax.plot([fx, fx + 0.8], [y, y], color=INK, lw=1.3, zorder=3)
            ax.plot([fx + 0.8, fx + 0.8], [y, y + 0.3], color=INK, lw=1.3, zorder=3)
            arrow(ax, (fx + 0.8, y + 0.3), (fx + 0.02, y + 0.3), lw=1.3, ls=ls)
            ax.text(fx + 0.9, y + 0.1, wrap(m["text"], 28), ha="left", va="center",
                    fontsize=8.6, family=FONT, color=INK, zorder=6,
                    bbox=dict(boxstyle="round,pad=0.12", facecolor="white", edgecolor="none", alpha=0.92))
            y += 0.32  # extra room for the self-loop's downward leg
        else:
            arrow(ax, (fx, y), (tx, y), lw=1.3, ls=ls)
            ax.text((fx + tx) / 2, y - 0.1, wrap(m["text"], 34), ha="center", va="center",
                    fontsize=8.8, family=FONT, color=INK, zorder=6,
                    bbox=dict(boxstyle="round,pad=0.12", facecolor="white", edgecolor="none", alpha=0.92))
        y += row_h
        if m.get("note"):
            nx0, nx1 = margin - 0.3, width - margin + 0.3
            box_w_in = nx1 - nx0
            chars_per_line = max(int(box_w_in * 11.5), 20)
            wrapped = wrap(m["note"], chars_per_line)
            n_lines = wrapped.count("\n") + 1
            nh = 0.22 + 0.24 * n_lines
            r = mpatches.FancyBboxPatch((nx0, y - 0.05), nx1 - nx0, nh,
                                         boxstyle="round,pad=0.02,rounding_size=0.04",
                                         linewidth=1.0, edgecolor="#8a6d1d", facecolor="#fff6d8", zorder=4)
            ax.add_patch(r)
            ax.text((nx0 + nx1) / 2, y - 0.05 + nh / 2, wrapped, ha="center", va="center",
                    fontsize=8.2, family=FONT, color="#5a4717", zorder=5)
            y += nh + 0.22
    for x in xs:
        ax.plot([x, x], [top + box_h, y - row_h + 0.15], color="#8a8a8a", lw=1.1,
                 linestyle=(0, (4, 3)), zorder=1)
    for x, name in zip(xs, actors):
        box(ax, x - box_w / 2, y + 0.1, box_w, box_h, title=wrap(name, 16), fontsize=9.6,
            title_fontsize=9.6, face=HEAD_FACE)
    total_h = y + box_h + 0.4
    fig.set_size_inches(width, total_h)
    ax.set_ylim(total_h, 0)
    save(fig, path)


# ---------------------------------------------------------- activity diag --
def activity_diagram(path, title, width, flow):
    """flow: list of nodes placed by caller with explicit (x,y); caller supplies
    a `draw(ax)` callback list instead -- kept generic, see individual scripts."""
    raise NotImplementedError("use the primitives directly per-diagram for full layout control")


def start_node(ax, x, y, r=0.14):
    ax.add_patch(Circle((x, y), r, facecolor=INK, edgecolor=INK, zorder=5))


def end_node(ax, x, y, r=0.17):
    ax.add_patch(Circle((x, y), r, facecolor="white", edgecolor=INK, lw=1.6, zorder=5))
    ax.add_patch(Circle((x, y), r * 0.55, facecolor=INK, edgecolor=INK, zorder=5))


def action(ax, x, y, w, h, text, fontsize=9.2, face=BOX_FACE):
    box(ax, x - w / 2, y - h / 2, w, h, title=wrap(text, 24), fontsize=fontsize,
        title_fontsize=fontsize, face=face, radius=0.09)
    return (x, y)


def decision(ax, x, y, w, h, text, fontsize=8.8):
    pts = [(x, y - h / 2), (x + w / 2, y), (x, y + h / 2), (x - w / 2, y), (x, y - h / 2)]
    poly = mpatches.Polygon(pts, closed=True, facecolor="#fdf3e3", edgecolor=BOX_EDGE, lw=1.3, zorder=3)
    ax.add_patch(poly)
    ax.text(x, y, wrap(text, 18), ha="center", va="center", fontsize=fontsize, family=FONT, zorder=4)
    return (x, y)


# --------------------------------------------------------- use case diag --
def usecase_group_diagram(path, boundary_title, left_actors, usecases, right_actors=None,
                           width=9.0, uc_w=3.3, uc_h=0.95, row_gap=0.25, includes=None):
    """left_actors/right_actors: list[str]. usecases: list[str] (one ellipse each,
    stacked vertically, connected to every left actor and, if given, every right
    actor). includes: optional list of (from_idx, to_idx, label) drawing a dashed
    <<include>>/<<extend>> arrow between two usecases already in `usecases`."""
    n = len(usecases)
    top = 0.7
    uc_x = width / 2
    ys = [top + 0.75 + i * (uc_h + row_gap) for i in range(n)]
    h = ys[-1] + uc_h / 2 + 1.0 if n else top + 2
    fig, ax = new_fig(width, h)
    ax.text(width / 2, 0.35, boundary_title, ha="center", va="center", fontsize=12.5,
            fontweight="bold", family=FONT, color=INK)
    bx0, by0 = 0.35, top
    bx1, by1 = width - 0.35, h - 0.5
    ax.add_patch(mpatches.FancyBboxPatch((bx0, by0), bx1 - bx0, by1 - by0,
                 boxstyle="round,pad=0,rounding_size=0.08", linewidth=1.3,
                 edgecolor="#8a8a8a", facecolor="white", zorder=1))
    for i, y in enumerate(ys):
        ellipse_uc(ax, uc_x, y, uc_w, uc_h * 0.92, usecases[i])
    for name in (left_actors or []):
        ax_y = (ys[0] + ys[-1]) / 2 if n else top + 1
        actor(ax, 0.9, ax_y, name)
        for y in ys:
            ax.plot([1.05, bx0 + 0.08], [ax_y, y], color="#9a9a9a", lw=0.9, zorder=1)
    for name in (right_actors or []):
        ax_y = (ys[0] + ys[-1]) / 2 if n else top + 1
        actor(ax, width - 0.9, ax_y, name)
        for y in ys:
            ax.plot([width - 1.05, bx1 - 0.08], [ax_y, y], color="#9a9a9a", lw=0.9, zorder=1)
    for (fi, ti, label) in (includes or []):
        p1 = (uc_x + uc_w / 2 - 0.1, ys[fi])
        p2 = (uc_x + uc_w / 2 - 0.1, ys[ti])
        arrow(ax, p1, p2, style="-|>", lw=1.0, ls=(0, (4, 3)), rad=-0.35)
        ax.text(uc_x + uc_w / 2 + 0.55, (ys[fi] + ys[ti]) / 2, label, fontsize=8.2,
                style="italic", ha="left", va="center", family=FONT, color=MUTED)
    save(fig, path)


def branch_right(ax, from_xy, gap, w, h, label, text, fontsize=9.0):
    """Draws a horizontal branch from a decision's right tip to a new action
    box placed `gap` further right, with a short condition label right next
    to the tip (never overlapping the box)."""
    fx, fy = from_xy
    cx, cy = fx + gap + w / 2, fy
    arrow(ax, (fx, fy), (cx - w / 2, cy))
    ax.text(fx + 0.12, fy - 0.14, label, fontsize=fontsize, family=FONT, ha="left", va="bottom")
    action(ax, cx, cy, w, h, text, fontsize=fontsize)
    return (cx, cy)


def branch_down(ax, from_xy, gap, w, h, label, text, fontsize=9.0):
    fx, fy = from_xy
    cx, cy = fx, fy + gap + h / 2
    arrow(ax, (fx, fy), (cx, cy - h / 2))
    ax.text(fx + 0.14, fy + gap / 2, label, fontsize=fontsize, family=FONT, ha="left", va="center")
    action(ax, cx, cy, w, h, text, fontsize=fontsize)
    return (cx, cy)


# --------------------------------------------------------------- mockup ---
def phone_frame(ax, x, y, w=2.6, h=5.2, caption=None, dark=False):
    """Draws an empty rounded phone outline at (x,y) top-left; returns the
    inner drawable rect (ix, iy, iw, ih) so callers can place wireframe
    content inside it."""
    face = "#1c1c1c" if dark else "#fafafa"
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0,rounding_size=0.22",
                                 linewidth=2.2, edgecolor="#2b2b2b", facecolor="#111111", zorder=1))
    pad = 0.09
    ax.add_patch(FancyBboxPatch((x + pad, y + pad), w - 2 * pad, h - 2 * pad,
                                 boxstyle="round,pad=0,rounding_size=0.16",
                                 linewidth=0, facecolor=face, zorder=2))
    if caption:
        ax.text(x + w / 2, y + h + 0.3, caption, ha="center", va="top", fontsize=9.6,
                fontweight="bold", family=FONT, color=INK, zorder=5)
    return (x + pad, y + pad, w - 2 * pad, h - 2 * pad)


def wf_statusbar(ax, ix, iy, iw, ink="#1a1a1a"):
    ax.plot([ix + 0.08, ix + iw - 0.08], [iy + 0.16, iy + 0.16], color=ink, lw=0.0)  # placeholder spacing
    return iy + 0.2


def wf_header(ax, ix, iy, iw, title, subtitle=None, bg="#232a33", fg="white"):
    h = 0.62 if subtitle else 0.46
    ax.add_patch(Rectangle((ix, iy), iw, h, facecolor=bg, edgecolor="none", zorder=3))
    ax.text(ix + 0.14, iy + (0.2 if subtitle else h / 2), title, ha="left",
            va="center" if not subtitle else "bottom", fontsize=9.2, fontweight="bold",
            color=fg, family=FONT, zorder=4)
    if subtitle:
        ax.text(ix + 0.14, iy + h - 0.1, subtitle, ha="left", va="top", fontsize=7.2,
                color="#c9d2da", family=FONT, zorder=4)
    return iy + h + 0.06


def wf_card(ax, ix, y, iw, h, title=None, lines=None, face="white", edge="#d8dbe0", radius=0.05):
    ax.add_patch(FancyBboxPatch((ix + 0.1, y), iw - 0.2, h, boxstyle=f"round,pad=0,rounding_size={radius}",
                                 linewidth=1.0, edgecolor=edge, facecolor=face, zorder=3))
    ty = y + 0.1
    if title:
        ax.text(ix + 0.24, ty, title, ha="left", va="top", fontsize=7.6, fontweight="bold",
                family=FONT, color=INK, zorder=4)
        ty += 0.22
    for ln in (lines or []):
        ax.text(ix + 0.24, ty, ln, ha="left", va="top", fontsize=6.8, family=FONT,
                color="#4a4a4a", zorder=4)
        ty += 0.18
    return y + h + 0.1


def wf_ring(ax, cx, cy, r, frac, label, color="#2e8b57"):
    circ_bg = Circle((cx, cy), r, facecolor="none", edgecolor="#e2e5e9", lw=5, zorder=3)
    ax.add_patch(circ_bg)
    import matplotlib.patches as mp
    arc = mp.Arc((cx, cy), r * 2, r * 2, angle=-90, theta1=0, theta2=360 * min(frac, 0.999),
                 edgecolor=color, lw=5, zorder=4)
    ax.add_patch(arc)
    ax.text(cx, cy - 0.02, label, ha="center", va="center", fontsize=8.4, fontweight="bold",
            family=FONT, color=INK, zorder=5)


def wf_navbar(ax, ix, y, iw, tabs, active=0):
    h = 0.42
    ax.add_patch(Rectangle((ix, y), iw, h, facecolor="white", edgecolor="#dcdfe3", lw=1.0, zorder=3))
    seg = iw / len(tabs)
    for i, t in enumerate(tabs):
        cx = ix + seg * i + seg / 2
        col = "#2e7d32" if i == active else "#9a9a9a"
        ax.add_patch(Circle((cx, y + 0.14), 0.07, facecolor=col, edgecolor="none", zorder=4))
        ax.text(cx, y + 0.32, t, ha="center", va="top", fontsize=5.6, family=FONT,
                color=col, zorder=4)


def swimlane_header(ax, x, w, top, bottom, title):
    ax.plot([x, x], [top, bottom], color="#b8b8b8", lw=1.0, zorder=0)
    ax.add_patch(Rectangle((x, top), w, 0.42, facecolor="#e7e7e7", edgecolor="#9a9a9a", lw=1.0, zorder=1))
    ax.text(x + w / 2, top + 0.21, title, ha="center", va="center", fontsize=10.5,
            fontweight="bold", family=FONT, zorder=2)
