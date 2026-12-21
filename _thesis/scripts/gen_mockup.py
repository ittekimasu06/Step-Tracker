# -*- coding: utf-8 -*-
import sys
sys.path.insert(0, ".")
from diagram_lib import *

OUT = "E:/steptrack/_thesis/diagrams/"
TABS = ["Hoạt động", "Tư vấn", "Bạn bè", "Cài đặt"]

# ============================================================ 1. XÁC THỰC ==
fig, ax = new_fig(9.2, 6.2)
ax.text(4.6, 0.3, "Mockup - Đăng ký, xác thực OTP và đăng nhập", ha="center",
        fontsize=12.5, fontweight="bold", family=FONT)

ix, iy, iw, ih = phone_frame(ax, 0.4, 0.75, caption="Đăng ký")
y = wf_header(ax, ix, iy, iw, "Tạo tài khoản")
for lab in ["Tên người dùng", "Email", "Mật khẩu"]:
    ax.add_patch(FancyBboxPatch((ix + 0.14, y), iw - 0.28, 0.34, boxstyle="round,pad=0,rounding_size=0.04",
                 linewidth=1.0, edgecolor="#c7cbd1", facecolor="white", zorder=3))
    ax.text(ix + 0.24, y + 0.17, lab, fontsize=6.6, color="#9a9a9a", family=FONT, va="center", zorder=4)
    y += 0.44
y += 0.12
ax.add_patch(FancyBboxPatch((ix + 0.14, y), iw - 0.28, 0.4, boxstyle="round,pad=0,rounding_size=0.06",
             linewidth=0, facecolor="#2e7d32", zorder=3))
ax.text(ix + iw / 2, y + 0.2, "Đăng ký", ha="center", va="center", fontsize=7.6,
        color="white", fontweight="bold", family=FONT, zorder=4)
y += 0.6
ax.text(ix + iw / 2, y, "Đã có tài khoản? Đăng nhập", ha="center", fontsize=6.4,
        color="#2e7d32", family=FONT, zorder=4)

ix2, iy2, iw2, ih2 = phone_frame(ax, 3.3, 0.75, caption="Xác thực OTP")
y = wf_header(ax, ix2, iy2, iw2, "Nhập mã xác thực")
ax.text(ix2 + iw2 / 2, y + 0.18, "Mã gồm 6 chữ số đã được gửi đến\nemail của bạn", ha="center",
        fontsize=6.4, family=FONT, color="#5a5a5a", zorder=4)
y += 0.7
boxw = (iw2 - 0.3) / 6 - 0.06
for i, d in enumerate("4 1 9 0 2 7".split()):
    bx = ix2 + 0.15 + i * (boxw + 0.07)
    ax.add_patch(FancyBboxPatch((bx, y), boxw, 0.42, boxstyle="round,pad=0,rounding_size=0.04",
                 linewidth=1.2, edgecolor="#2e7d32", facecolor="white", zorder=3))
    ax.text(bx + boxw / 2, y + 0.21, d, ha="center", va="center", fontsize=8.5,
            fontweight="bold", family=FONT, zorder=4)
y += 0.68
ax.add_patch(FancyBboxPatch((ix2 + 0.14, y), iw2 - 0.28, 0.4, boxstyle="round,pad=0,rounding_size=0.06",
             linewidth=0, facecolor="#2e7d32", zorder=3))
ax.text(ix2 + iw2 / 2, y + 0.2, "Xác thực", ha="center", va="center", fontsize=7.6,
        color="white", fontweight="bold", family=FONT, zorder=4)
y += 0.6
ax.text(ix2 + iw2 / 2, y, "Gửi lại mã (00:47)", ha="center", fontsize=6.4, color="#9a9a9a", family=FONT, zorder=4)

ix3, iy3, iw3, ih3 = phone_frame(ax, 6.2, 0.75, caption="Đăng nhập")
y = wf_header(ax, ix3, iy3, iw3, "Chào mừng trở lại")
for lab in ["Email", "Mật khẩu"]:
    ax.add_patch(FancyBboxPatch((ix3 + 0.14, y), iw3 - 0.28, 0.34, boxstyle="round,pad=0,rounding_size=0.04",
                 linewidth=1.0, edgecolor="#c7cbd1", facecolor="white", zorder=3))
    ax.text(ix3 + 0.24, y + 0.17, lab, fontsize=6.6, color="#9a9a9a", family=FONT, va="center", zorder=4)
    y += 0.44
y += 0.1
ax.add_patch(FancyBboxPatch((ix3 + 0.14, y), iw3 - 0.28, 0.4, boxstyle="round,pad=0,rounding_size=0.06",
             linewidth=0, facecolor="#2e7d32", zorder=3))
ax.text(ix3 + iw3 / 2, y + 0.2, "Đăng nhập", ha="center", va="center", fontsize=7.6,
        color="white", fontweight="bold", family=FONT, zorder=4)
y += 0.5
ax.add_patch(FancyBboxPatch((ix3 + 0.14, y), iw3 - 0.28, 0.4, boxstyle="round,pad=0,rounding_size=0.06",
             linewidth=1.2, edgecolor="#c7cbd1", facecolor="white", zorder=3))
ax.text(ix3 + iw3 / 2, y + 0.2, "Đăng nhập với Google", ha="center", va="center", fontsize=6.8,
        family=FONT, zorder=4)
save(fig, OUT + "mockup_auth.png")

# ============================================================ 2. DASHBOARD =
fig, ax = new_fig(9.0, 6.4)
ax.text(4.5, 0.3, "Mockup - Màn hình Hoạt động hôm nay", ha="center", fontsize=12.5,
        fontweight="bold", family=FONT)
ix, iy, iw, ih = phone_frame(ax, 2.3, 0.75, w=3.2, h=5.6)
y = wf_header(ax, ix, iy, iw, "Chào, ittekimasu06", subtitle="Thứ Ba, 10 tháng 11")
wf_ring(ax, ix + iw / 2, y + 0.95, 0.72, 0.68, "6 842\nbước")
y += 2.0
cardw = (iw - 0.3) / 2
for i, (lab, val) in enumerate([("Phút hoạt động", "27 / 90"), ("Calo", "612 kcal"),
                                  ("Quãng đường", "4.8 km"), ("Mục tiêu", "76%")]):
    cx = ix + 0.1 + (i % 2) * (cardw + 0.1)
    cy = y + (i // 2) * 0.58
    wf_card(ax, cx - 0.1, cy, cardw, 0.5, title=val, lines=[lab])
y += 1.3
y = wf_card(ax, ix, y, iw, 0.5, title="7 ngày gần đây", lines=["T2 T3 T4 T5 T6 T7 CN  (dải cột)"])
y = wf_card(ax, ix, y, iw, 0.9, title="Biểu đồ theo giờ", lines=["Bước / Phút hoạt động / Calo", "(cột 0-23 giờ)"])
wf_navbar(ax, ix, iy + ih - 0.5, iw, TABS, active=0)
save(fig, OUT + "mockup_dashboard.png")

# ============================================================ 3. TƯ VẤN AI =
fig, ax = new_fig(8.4, 6.4)
ax.text(4.2, 0.3, "Mockup - Màn hình tư vấn sức khỏe bằng AI", ha="center",
        fontsize=12.5, fontweight="bold", family=FONT)
ix, iy, iw, ih = phone_frame(ax, 1.8, 0.75, w=3.2, h=5.6)
y = wf_header(ax, ix, iy, iw, "Tư vấn sức khỏe AI")
y = wf_card(ax, ix, y + 0.1, iw, 1.2, title="Lời khuyên hôm nay",
            lines=["\"Bạn đã đi được 6 842 bước, gần đạt", "mục tiêu 9 000 bước. Hãy đi bộ thêm", "15 phút buổi tối để...\""])
ax.add_patch(FancyBboxPatch((ix + 0.3, y + 0.1), iw - 0.6, 0.42, boxstyle="round,pad=0,rounding_size=0.06",
             linewidth=0, facecolor="#6a4fb3", zorder=3))
ax.text(ix + iw / 2, y + 0.31, "Nhận tư vấn mới", ha="center", va="center", fontsize=7.6,
        color="white", fontweight="bold", family=FONT, zorder=4)
ax.text(ix + iw / 2, y + 0.75, "Có thể gọi lại sau 30 giây", ha="center", fontsize=6.2,
        color="#9a9a9a", family=FONT, zorder=4)
wf_navbar(ax, ix, iy + ih - 0.5, iw, TABS, active=1)
save(fig, OUT + "mockup_consultant.png")

# ============================================================ 4. BẠN BÈ ====
fig, ax = new_fig(9.6, 6.4)
ax.text(4.8, 0.3, "Mockup - Màn hình bạn bè và bảng xếp hạng", ha="center",
        fontsize=12.5, fontweight="bold", family=FONT)
ix, iy, iw, ih = phone_frame(ax, 0.5, 0.75, w=3.2, h=5.6, caption="Danh sách bạn bè")
y = wf_header(ax, ix, iy, iw, "Bạn bè")
ax.text(ix + 0.14, y + 0.1, "[ Bạn bè | Lời mời | Xếp hạng ]", fontsize=6.6, family=FONT, color="#2e7d32", zorder=4)
y += 0.4
for name, steps in [("tranngocminh11a2", "9 120 bước"), ("soycreeper06", "6 842 bước")]:
    y = wf_card(ax, ix, y, iw, 0.5, title=name, lines=[steps + " hôm nay"])
wf_navbar(ax, ix, iy + ih - 0.5, iw, TABS, active=2)

ix2, iy2, iw2, ih2 = phone_frame(ax, 4.6, 0.75, w=3.2, h=5.6, caption="Bảng xếp hạng tuần")
y = wf_header(ax, ix2, iy2, iw2, "Xếp hạng")
for rank, name, val in [("1", "tranngocminh11a2", "63 410"), ("2", "soycreeper06", "48 220"), ("3", "an_nguyen", "40 115")]:
    y = wf_card(ax, ix2, y, iw2, 0.46, title=f"#{rank}  {name}", lines=[val + " bước / tuần"])
wf_navbar(ax, ix2, iy2 + ih2 - 0.5, iw2, TABS, active=2)
save(fig, OUT + "mockup_friends.png")

# ============================================================ 5. CÀI ĐẶT ===
fig, ax = new_fig(8.4, 6.6)
ax.text(4.2, 0.3, "Mockup - Màn hình cài đặt", ha="center", fontsize=12.5,
        fontweight="bold", family=FONT)
ix, iy, iw, ih = phone_frame(ax, 1.8, 0.75, w=3.2, h=5.8)
y = wf_header(ax, ix, iy, iw, "Cài đặt")
y = wf_card(ax, ix, y + 0.05, iw, 0.55, title="ittekimasu06", lines=["Chạm để sửa hồ sơ"])
y = wf_card(ax, ix, y, iw, 0.65, title="Mục tiêu",
            lines=["Bước chân: 9 000", "Phút hoạt động: 90   Calo: 500"])
y = wf_card(ax, ix, y, iw, 0.42, title="Giao diện", lines=["Sáng | Tối | Theo hệ thống"])
y = wf_card(ax, ix, y, iw, 0.36, title="Thông báo đạt mục tiêu", lines=["Bật"])
ax.add_patch(FancyBboxPatch((ix + 0.14, y + 0.05), iw - 0.28, 0.36, boxstyle="round,pad=0,rounding_size=0.05",
             linewidth=1.2, edgecolor="#c0392b", facecolor="white", zorder=3))
ax.text(ix + iw / 2, y + 0.23, "Đăng xuất", ha="center", va="center", fontsize=7.2,
        color="#c0392b", fontweight="bold", family=FONT, zorder=4)
wf_navbar(ax, ix, iy + ih - 0.5, iw, TABS, active=3)
save(fig, OUT + "mockup_settings.png")

print("mockups done")
