# -*- coding: utf-8 -*-
import sys
sys.path.insert(0, ".")
from diagram_lib import *

OUT = "E:/steptrack/_thesis/diagrams/"

def entity(ax, x, y, w, h, name, fields):
    box(ax, x, y, w, h, title=name, lines=fields, title_face=HEAD_FACE,
        fontsize=8.0, title_fontsize=9.6, header_h=0.4)

# ================================================ 1. SƠ ĐỒ QUAN HỆ THỰC THỂ
fig, ax = new_fig(12.0, 8.6)
ax.text(6.0, 0.35, "Sơ đồ quan hệ thực thể (ER) toàn cơ sở dữ liệu", ha="center",
        fontsize=13.5, fontweight="bold", family=FONT)

users = entity(ax, 0.5, 0.8, 2.9, 2.5, "users", [
    "id (PK, UUID)", "email (duy nhất)", "password_hash", "email_verified",
    "verification_code", "verification_code_expires_at", "pending_email",
    "created_at / updated_at"])
profiles = entity(ax, 4.2, 0.8, 3.1, 2.9, "user_profiles", [
    "id (PK, FK -> users.id)", "username (duy nhất)", "full_name", "description",
    "avatar_id", "age, weight_kg, height_cm, gender", "profile_completed",
    "step_goal, active_minutes_goal,\ncalorie_goal", "created_at / updated_at"])
daily = entity(ax, 8.2, 0.8, 3.3, 1.9, "daily_steps", [
    "id (PK, UUID)", "user_id (FK -> users.id)", "step_date",
    "step_count, active_minutes", "ràng buộc duy nhất (user_id, step_date)"])
hourly = entity(ax, 8.2, 3.3, 3.3, 2.0, "hourly_steps", [
    "id (PK, UUID)", "user_id (FK -> users.id)", "step_date, hour_of_day",
    "step_count, active_minutes",
    "ràng buộc duy nhất (user_id, step_date, hour_of_day)"])
friendships = entity(ax, 0.5, 3.9, 3.4, 1.9, "friendships", [
    "id (PK, UUID)", "requester_id (FK -> users.id)",
    "addressee_id (FK -> users.id)", "status (PENDING/ACCEPTED/DECLINED)",
    "ràng buộc duy nhất (requester_id, addressee_id)"])
posts = entity(ax, 4.2, 4.3, 3.1, 2.3, "posts", [
    "id (PK, UUID)", "user_id (FK -> users.id)", "post_date",
    "step_count, step_goal", "active_minutes, active_minutes_goal",
    "calorie_count, calorie_goal", "created_at"])
likes = entity(ax, 4.2, 6.9, 3.1, 1.3, "post_likes", [
    "id (PK, UUID)", "post_id (FK -> posts.id)", "user_id (FK -> users.id)",
    "ràng buộc duy nhất (post_id, user_id)"])

def rel(p1, p2, label, rad=0.0):
    arrow(ax, p1, p2, style="-", lw=1.1, rad=rad)
    mx, my = (p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2
    ax.text(mx, my - 0.1, label, ha="center", fontsize=7.6, family=FONT, color=MUTED,
            bbox=dict(boxstyle="round,pad=0.08", facecolor="white", edgecolor="none", alpha=0.9))

rel((3.4, 1.6), (4.2, 1.6), "1-1")
rel((2.0, 3.3), (1.6, 3.9), "1-N", rad=0.1)
rel((5.5, 3.7), (5.2, 4.3), "1-N")
rel((5.7, 6.6), (5.7, 6.9), "1-N")
rel((8.2, 1.9), (7.3, 1.9), "N-1")
rel((8.2, 3.9), (7.3, 4.3), "N-1", rad=-0.1)
rel((5.2, 1.6), (5.9, 4.3), "N-1 (chủ bài đăng)", rad=0.25)
rel((1.5, 2.3), (1.5, 3.9), "N-1 (hai chiều)", rad=-0.3)
save(fig, OUT + "er_diagram.png")

# ================================================ 2. BIỂU ĐỒ LỚP - TÀI KHOẢN
fig, ax = new_fig(10.5, 5.6)
ax.text(5.25, 0.35, "Biểu đồ lớp - Phân hệ tài khoản và hồ sơ cá nhân", ha="center",
        fontsize=12.8, fontweight="bold", family=FONT)
box(ax, 0.5, 0.8, 4.3, 3.4, title="User", lines=[
    "- id: UUID", "- email: String", "- passwordHash: String",
    "- emailVerified: Boolean", "- verificationCode: String",
    "- pendingEmail: String", " ",
    "+ register(request): AuthResponse", "+ login(request): AuthResponse",
    "+ verifyEmail(code): AuthResponse", "+ changeEmail(newEmail): void",
    "+ confirmEmailChange(code): void"],
    title_face=HEAD_FACE, fontsize=8.6, title_fontsize=11, header_h=0.42)
box(ax, 5.7, 0.8, 4.3, 3.4, title="UserProfile", lines=[
    "- id: UUID  (= User.id)", "- username: String", "- fullName: String",
    "- avatarId: String", "- age, weightKg, heightCm, gender",
    "- stepGoal, activeMinutesGoal, calorieGoal", " ",
    "+ getProfile(): UserProfileResponse",
    "+ updateProfile(request): UserProfileResponse",
    "+ deleteAccount(): void"],
    title_face=HEAD_FACE, fontsize=8.6, title_fontsize=11, header_h=0.42)
arrow(ax, (4.8, 2.5), (5.7, 2.5))
ax.text(5.25, 2.3, "1 - 1", ha="center", fontsize=8.6, family=FONT)
save(fig, OUT + "class_account.png")

# ================================================ 3. BIỂU ĐỒ LỚP - HOẠT ĐỘNG
fig, ax = new_fig(11.5, 6.6)
ax.text(5.75, 0.35, "Biểu đồ lớp - Phân hệ hoạt động, kết bạn và chia sẻ", ha="center",
        fontsize=12.5, fontweight="bold", family=FONT)
box(ax, 0.3, 0.8, 3.4, 2.3, title="DailySteps", lines=[
    "- userId: UUID", "- stepDate: LocalDate",
    "- stepCount, activeMinutes: int", " ",
    "+ upsert(date, count): StepEntryResponse"],
    title_face=HEAD_FACE, fontsize=8.3, title_fontsize=10, header_h=0.4)
box(ax, 4.0, 0.8, 3.4, 2.3, title="HourlySteps", lines=[
    "- userId, stepDate, hourOfDay",
    "- stepCount, activeMinutes: int", " ",
    "+ upsertBatch(date, list)",
    "+ purgeOlderThan(days): void"],
    title_face=HEAD_FACE, fontsize=8.3, title_fontsize=10, header_h=0.4)
box(ax, 7.7, 0.8, 3.4, 2.3, title="Friendship", lines=[
    "- requesterId, addresseeId: UUID",
    "- status: FriendshipStatus", " ",
    "+ sendRequest(a, b)", "+ accept()/decline()",
    "+ getLeaderboard(period)"],
    title_face=HEAD_FACE, fontsize=8.3, title_fontsize=10, header_h=0.4)
box(ax, 2.1, 3.6, 3.4, 2.4, title="Post", lines=[
    "- userId: UUID", "- postDate: LocalDate",
    "- stepCount, stepGoal",
    "- activeMinutes, calorieCount", " ",
    "+ createPost(data)", "+ getFeed(page)"],
    title_face=HEAD_FACE, fontsize=8.3, title_fontsize=10, header_h=0.4)
box(ax, 5.8, 3.6, 3.4, 2.4, title="PostLike", lines=[
    "- postId: UUID", "- userId: UUID", " ",
    "+ like(postId)", "+ unlike(postId)"],
    title_face=HEAD_FACE, fontsize=8.3, title_fontsize=10, header_h=0.4)
arrow(ax, (5.8, 4.8), (5.5, 4.8))
ax.text(5.65, 4.55, "1 - N", ha="center", fontsize=7.8, family=FONT)
ax.text(5.75, 6.3,
        "Ghi chú: DailySteps, HourlySteps, Friendship và Post/PostLike đều quy chiếu đến\n"
        "User.id nhưng không có quan hệ trực tiếp với nhau - xem đầy đủ khóa ngoại tại sơ đồ ER.",
        ha="center", fontsize=8.2, style="italic", family=FONT, color=MUTED)
save(fig, OUT + "class_activity.png")

print("er+class done")
