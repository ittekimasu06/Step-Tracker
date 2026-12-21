# -*- coding: utf-8 -*-
import sys
sys.path.insert(0, ".")
from diagram_lib import *
import matplotlib.pyplot as plt

OUT = "E:/steptrack/_thesis/diagrams/"

# ---- 0. Overview -----------------------------------------------------------
fig, ax = new_fig(9.6, 7.2)
ax.text(4.8, 0.4, "Sơ đồ use case tổng quan hệ thống", ha="center", va="center",
        fontsize=13.5, fontweight="bold", family=FONT)
bx0, by0, bx1, by1 = 2.1, 0.9, 7.5, 6.9
ax.add_patch(mpatches.FancyBboxPatch((bx0, by0), bx1 - bx0, by1 - by0,
             boxstyle="round,pad=0,rounding_size=0.1", linewidth=1.3,
             edgecolor="#8a8a8a", facecolor="white", zorder=1))
ax.text((bx0 + bx1) / 2, by0 + 0.3, "Ứng dụng theo dõi bước chân tích hợp AI tư vấn sức khỏe",
        ha="center", va="center", fontsize=10, style="italic", family=FONT, color=MUTED)
groups = [
    "UC1. Xác thực và\nquản lý tài khoản",
    "UC2. Hồ sơ cá nhân\nvà cài đặt",
    "UC3. Theo dõi và\nphân tích hoạt động",
    "UC4. Tư vấn sức khỏe\nbằng AI",
    "UC5. Kết bạn và\nbảng xếp hạng",
    "UC6. Chia sẻ\ntiến độ",
]
cols = 2
w, h = 2.2, 1.15
xs = [bx0 + 1.3, bx0 + 3.75]
ys = [by0 + 1.0, by0 + 2.45, by0 + 3.9]
positions = [(xs[0], ys[0]), (xs[1], ys[0]), (xs[0], ys[1]), (xs[1], ys[1]), (xs[0], ys[2]), (xs[1], ys[2])]
for (cx, cy), label in zip(positions, groups):
    ellipse_uc(ax, cx, cy, w, h, label, fontsize=9.3)
actor(ax, 1.1, (by0 + by1) / 2 - 1.0, "Người dùng")
actor(ax, 1.1, (by0 + by1) / 2 + 1.6, "Hệ thống /\nAI tư vấn")
for (cx, cy) in positions:
    ax.plot([1.35, bx0 + 0.1], [(by0 + by1) / 2 - 1.0, cy], color="#b0b0b0", lw=0.8, zorder=0)
save(fig, OUT + "uc_overview.png")

# ---- helper ---------------------------------------------------------------
def g(fname, title, left, ucs, right=None, includes=None, **kw):
    usecase_group_diagram(OUT + fname, title, left, ucs, right_actors=right,
                           includes=includes, **kw)

# ---- 1. UC1: Xác thực & quản lý tài khoản ---------------------------------
g("uc1_auth.png", "Nhóm UC1 - Xác thực và quản lý tài khoản",
  ["Người dùng"],
  ["Đăng ký tài khoản bằng email", "Xác thực tài khoản bằng mã OTP",
   "Đăng nhập bằng email và mật khẩu", "Đăng nhập bằng Google",
   "Đổi địa chỉ email", "Đăng xuất", "Xóa tài khoản"],
  right=["Hệ thống"],
  includes=[(0, 1, "<<include>>"), (4, 1, "<<include>>")])

# ---- 2. UC2: Hồ sơ & cài đặt -----------------------------------------------
g("uc2_profile.png", "Nhóm UC2 - Hồ sơ cá nhân và cài đặt",
  ["Người dùng"],
  ["Xem và cập nhật hồ sơ cá nhân", "Chọn ảnh đại diện",
   "Thiết lập mục tiêu bước chân / phút hoạt động / calo",
   "Chọn giao diện sáng - tối - theo hệ thống", "Bật/tắt thông báo đạt mục tiêu"],
  uc_w=3.6)

# ---- 3. UC3: Theo dõi & phân tích hoạt động --------------------------------
g("uc3_activity.png", "Nhóm UC3 - Theo dõi và phân tích hoạt động",
  ["Người dùng"],
  ["Xem số bước chân hôm nay theo thời gian thực",
   "Xem phút hoạt động, calo và quãng đường ước tính",
   "Xem dải tóm tắt 7 ngày gần nhất", "Chọn ngày bất kỳ để xem lại lịch sử",
   "Xem biểu đồ chi tiết theo từng giờ"],
  right=["Cảm biến\nbước chân"],
  uc_w=3.5)

# ---- 4. UC4: Tư vấn AI ------------------------------------------------------
g("uc4_consultant.png", "Nhóm UC4 - Tư vấn sức khỏe bằng AI",
  ["Người dùng"],
  ["Yêu cầu nhận tư vấn sức khỏe", "Xem lời khuyên do AI tạo ra", "Thử lại khi có lỗi"],
  right=["Claude API\n(Anthropic)"],
  uc_h=1.1, uc_w=3.6, includes=[(0, 1, "<<include>>")])

# ---- 5. UC5: Kết bạn & bảng xếp hạng ---------------------------------------
g("uc5_friends.png", "Nhóm UC5 - Kết bạn và bảng xếp hạng",
  ["Người dùng"],
  ["Tìm kiếm người dùng theo tên", "Khám phá gợi ý kết bạn",
   "Gửi lời mời kết bạn", "Chấp nhận / từ chối lời mời",
   "Thu hồi lời mời đã gửi", "Hủy kết bạn", "Xem danh sách bạn bè",
   "Xem bảng xếp hạng bước chân"],
  uc_w=3.4)

# ---- 6. UC6: Chia sẻ tiến độ ------------------------------------------------
g("uc6_share.png", "Nhóm UC6 - Chia sẻ tiến độ",
  ["Người dùng"],
  ["Đăng bài chia sẻ tiến độ trong ngày", "Xem bảng tin của bạn bè",
   "Thích / bỏ thích bài đăng"],
  uc_h=1.1, uc_w=3.6)

print("done")
