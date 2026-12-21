# -*- coding: utf-8 -*-
import sys
sys.path.insert(0, ".")
from diagram_lib import *

OUT = "E:/steptrack/_thesis/diagrams/"

# ================================================= 1. KIẾN TRÚC TỔNG QUAN ===
fig, ax = new_fig(10.5, 7.6)
ax.text(5.25, 0.35, "Sơ đồ kiến trúc tổng quan hệ thống", ha="center", fontsize=13.5,
        fontweight="bold", family=FONT)

box(ax, 0.5, 0.8, 2.5, 1.0, title="Ứng dụng Flutter\n(Android)", face=HEAD_FACE, fontsize=9.6, title_fontsize=9.6)
box(ax, 3.2, 0.8, 2.5, 1.0, title="Ứng dụng Flutter Web\n(steptrack.one)", face=HEAD_FACE, fontsize=9.6, title_fontsize=9.6)
box(ax, 5.9, 0.8, 2.5, 1.0, title="Cảm biến bước chân\n(TYPE_STEP_COUNTER)", face="#eef3ea", fontsize=9.3, title_fontsize=9.3)

box(ax, 2.0, 2.4, 4.3, 1.2,
    title="Spring Boot REST API (JWT)", lines=[
        "Controller -> Service -> Repository -> Entity",
        "Xác thực bằng JSON Web Token, BCrypt",
    ], title_face=HEAD_FACE, fontsize=8.8, title_fontsize=10.2, header_h=0.42)
box(ax, 6.8, 2.4, 3.2, 1.2, title="Amazon EC2\n(Amazon Linux 2023)", lines=["systemd: steptrack-api.service"],
    face="#fdf0e2", fontsize=8.8, title_fontsize=9.6)

box(ax, 1.0, 4.2, 2.8, 1.0, title="Amazon RDS\nPostgreSQL", face="#e9f0fb", fontsize=9.6, title_fontsize=9.6)
box(ax, 4.2, 4.2, 2.8, 1.0, title="Amazon SES\n(gửi email OTP)", face="#e9f0fb", fontsize=9.6, title_fontsize=9.6)
box(ax, 7.4, 4.2, 2.6, 1.0, title="Anthropic Claude API\n(Claude Haiku)", face="#f3e9fb", fontsize=9.3, title_fontsize=9.3)

box(ax, 1.0, 5.7, 3.4, 1.0, title="Google Identity Services\n(đăng nhập Google)", face="#fbeef0", fontsize=9.3, title_fontsize=9.3)
box(ax, 5.0, 5.7, 4.6, 1.0, title="Vercel / máy chủ tĩnh\n(phục vụ giao diện web, tùy chọn)", face="#fbeef0", fontsize=9.0, title_fontsize=9.0)

for (x1, y1, x2, y2) in [(1.75, 1.8, 3.2, 2.4), (4.45, 1.8, 4.9, 2.4)]:
    arrow(ax, (x1, y1), (x2, y2))
arrow(ax, (7.3, 1.55), (6.6, 1.3), rad=-0.3)
arrow(ax, (3.6, 3.6), (2.4, 4.2))
arrow(ax, (4.0, 3.6), (5.6, 4.2))
arrow(ax, (6.0, 3.6), (8.7, 4.2))
arrow(ax, (1.2, 1.8), (2.3, 5.7), rad=0.2)
ax.text(10.2, 6.9, "HTTPS / REST (JSON)", ha="right", fontsize=8.6, style="italic", family=FONT, color=MUTED)
ax.text(0.5, 6.9, "Mũi tên cong bên trái: cảm biến được đọc trực tiếp bởi ứng dụng Android, không qua mạng.",
        ha="left", fontsize=8.2, style="italic", family=FONT, color=MUTED)
save(fig, OUT + "arch_overview.png")

# ================================================= 2. KIẾN TRÚC PHÂN LỚP ===
fig, ax = new_fig(10.5, 6.6)
ax.text(5.25, 0.35, "Kiến trúc phân lớp của máy chủ ứng dụng và ứng dụng di động",
        ha="center", fontsize=12.8, fontweight="bold", family=FONT)

box(ax, 0.5, 0.8, 4.4, 5.2,
    title="Máy chủ ứng dụng (Spring Boot)",
    face="white", title_face=HEAD_FACE, header_h=0.5, title_fontsize=11)
layers = ["Controller\n(AuthController, ProfileController, StepController,\nFriendController, PostController, ConsultantController)",
          "Service\n(AuthService, ProfileService, StepService,\nFriendshipService, PostService, ConsultantService)",
          "Repository (Spring Data JPA)",
          "Entity / Cơ sở dữ liệu PostgreSQL"]
ly = 1.5
for i, t in enumerate(layers):
    box(ax, 0.85, ly, 3.7, 0.95, title=t, fontsize=8.3, title_fontsize=8.3, face=BOX_FACE)
    if i < len(layers) - 1:
        arrow(ax, (2.7, ly + 0.95), (2.7, ly + 1.15))
    ly += 1.15

box(ax, 5.6, 0.8, 4.4, 5.2,
    title="Ứng dụng di động (Flutter)",
    face="white", title_face=HEAD_FACE, header_h=0.5, title_fontsize=11)
flayers = ["Presentation (màn hình & widget)\nactivity_dashboard, consultant, friends,\nsettings, auth",
           "Provider (trạng thái toàn cục)\nAuthProvider, ThemeProvider",
           "Service (gọi API & cảm biến)\nApiClient, StepTracker, các *Service",
           "ApiClient (Dio) -> REST API"]
ly = 1.5
for i, t in enumerate(flayers):
    box(ax, 5.95, ly, 3.7, 0.95, title=t, fontsize=8.3, title_fontsize=8.3, face=BOX_FACE)
    if i < len(flayers) - 1:
        arrow(ax, (7.8, ly + 0.95), (7.8, ly + 1.15))
    ly += 1.15
save(fig, OUT + "arch_layers.png")

print("arch done")
