import sys
sys.path.insert(0, ".")
from diagram_lib import *

# --- test sequence ---
sequence_diagram(
    "E:/steptrack/_thesis/diagrams/_test_seq.png",
    "Kiểm thử biểu đồ tuần tự",
    ["Người dùng", "Ứng dụng Flutter", "API Spring Boot", "PostgreSQL"],
    [
        {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Nhập email, mật khẩu, nhấn Đăng ký"},
        {"from": "Ứng dụng Flutter", "to": "API Spring Boot", "text": "POST /auth/register"},
        {"from": "API Spring Boot", "to": "API Spring Boot", "text": "Băm mật khẩu bằng BCrypt", "self": True},
        {"from": "API Spring Boot", "to": "PostgreSQL", "text": "INSERT INTO users"},
        {"from": "PostgreSQL", "to": "API Spring Boot", "text": "OK", "kind": "return"},
        {"from": "API Spring Boot", "to": "Ứng dụng Flutter", "text": "201 Created + mã OTP đã gửi",
         "kind": "return", "note": "Mã OTP 6 chữ số được gửi qua email bằng AWS SES, hiệu lực 10 phút"},
    ],
)

# --- test activity ---
fig, ax = new_fig(6, 5)
start_node(ax, 3, 0.4)
arrow(ax, (3, 0.54), (3, 0.9))
action(ax, 3, 1.3, 3.2, 0.6, "Nhập email và mật khẩu")
arrow(ax, (3, 1.6), (3, 2.0))
decision(ax, 3, 2.6, 2.6, 1.0, "Thông tin hợp lệ?")
arrow(ax, (4.3, 2.6), (5.3, 2.6))
ax.text(4.5, 2.45, "Sai", fontsize=8.5, family=FONT)
action(ax, 5.3, 2.6, 1.3, 0.5, "Báo lỗi")
arrow(ax, (3, 3.1), (3, 3.5))
ax.text(3.15, 3.3, "Đúng", fontsize=8.5, family=FONT)
action(ax, 3, 3.9, 3.2, 0.6, "Cấp JWT access token")
arrow(ax, (3, 4.2), (3, 4.5))
end_node(ax, 3, 4.75)
save(fig, "E:/steptrack/_thesis/diagrams/_test_activity.png")
print("ok")
