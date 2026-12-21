import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

fig, ax = plt.subplots(figsize=(6, 2))
ax.text(0.05, 0.5, "Người dùng đăng ký tài khoản — Đổi mật khẩu — Theo dõi bước chân",
        fontsize=14, family="DejaVu Sans")
ax.axis("off")
fig.savefig("E:/steptrack/_thesis/diagrams/_font_test.png", dpi=150, bbox_inches="tight")
print("done")
