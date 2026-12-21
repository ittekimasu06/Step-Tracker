# -*- coding: utf-8 -*-
import sys
sys.path.insert(0, ".")
from diagram_lib import *

OUT = "E:/steptrack/_thesis/diagrams/"

def S(fname, title, actors, msgs, **kw):
    sequence_diagram(OUT + fname, title, actors, msgs, **kw)

# 1. Đăng ký tài khoản -------------------------------------------------------
S("seq_register.png", "Biểu đồ tuần tự - Đăng ký tài khoản",
  ["Người dùng", "Ứng dụng Flutter", "AuthController", "AuthService", "AWS SES", "PostgreSQL"],
  [
    {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Nhập email, mật khẩu, tên người dùng"},
    {"from": "Ứng dụng Flutter", "to": "AuthController", "text": "POST /auth/register"},
    {"from": "AuthController", "to": "AuthService", "text": "register(request)"},
    {"from": "AuthService", "to": "PostgreSQL", "text": "Kiểm tra email và username đã tồn tại?"},
    {"from": "PostgreSQL", "to": "AuthService", "text": "Chưa tồn tại", "kind": "return"},
    {"from": "AuthService", "to": "AuthService", "text": "Băm mật khẩu bằng BCrypt,\nsinh mã OTP 6 chữ số", "self": True},
    {"from": "AuthService", "to": "PostgreSQL", "text": "INSERT users, user_profiles\n(email_verified = false)"},
    {"from": "AuthService", "to": "AWS SES", "text": "Gửi email chứa mã OTP"},
    {"from": "AuthService", "to": "AuthController", "text": "AuthResponse (chưa có JWT)", "kind": "return"},
    {"from": "AuthController", "to": "Ứng dụng Flutter", "text": "201 Created", "kind": "return",
     "note": "Mã OTP có hiệu lực 10 phút. Ứng dụng chuyển sang màn hình nhập mã xác thực."},
  ])

# 2. Xác thực OTP -------------------------------------------------------------
S("seq_verify_otp.png", "Biểu đồ tuần tự - Xác thực tài khoản bằng mã OTP",
  ["Người dùng", "Ứng dụng Flutter", "AuthController", "AuthService", "PostgreSQL"],
  [
    {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Nhập mã OTP 6 chữ số"},
    {"from": "Ứng dụng Flutter", "to": "AuthController", "text": "POST /auth/verify-email"},
    {"from": "AuthController", "to": "AuthService", "text": "verifyEmail(email, code)"},
    {"from": "AuthService", "to": "PostgreSQL", "text": "SELECT verification_code,\nverification_code_expires_at"},
    {"from": "PostgreSQL", "to": "AuthService", "text": "Bản ghi người dùng", "kind": "return"},
    {"from": "AuthService", "to": "AuthService", "text": "So khớp mã và kiểm tra\ncòn hiệu lực", "self": True},
    {"from": "AuthService", "to": "PostgreSQL", "text": "UPDATE email_verified = true"},
    {"from": "AuthService", "to": "AuthController", "text": "AuthResponse (JWT access token)", "kind": "return",
     "note": "Mã sai hoặc đã hết hạn sẽ trả về lỗi 400 kèm thông báo tương ứng thay vì kích hoạt tài khoản."},
    {"from": "AuthController", "to": "Ứng dụng Flutter", "text": "200 OK + token", "kind": "return"},
    {"from": "Ứng dụng Flutter", "to": "Người dùng", "text": "Lưu token, chuyển vào\nthiết lập hồ sơ"},
  ])

# 3. Đăng nhập ----------------------------------------------------------------
S("seq_login.png", "Biểu đồ tuần tự - Đăng nhập bằng email và mật khẩu",
  ["Người dùng", "Ứng dụng Flutter", "AuthController", "AuthService", "JwtProvider", "PostgreSQL"],
  [
    {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Nhập email và mật khẩu"},
    {"from": "Ứng dụng Flutter", "to": "AuthController", "text": "POST /auth/login"},
    {"from": "AuthController", "to": "AuthService", "text": "login(request)"},
    {"from": "AuthService", "to": "PostgreSQL", "text": "SELECT * FROM users\nWHERE email = ?"},
    {"from": "PostgreSQL", "to": "AuthService", "text": "Bản ghi người dùng", "kind": "return"},
    {"from": "AuthService", "to": "AuthService", "text": "So khớp mật khẩu\nbằng BCrypt", "self": True},
    {"from": "AuthService", "to": "JwtProvider", "text": "generateToken(userId)"},
    {"from": "JwtProvider", "to": "AuthService", "text": "JWT (hiệu lực 24 giờ)", "kind": "return"},
    {"from": "AuthService", "to": "AuthController", "text": "AuthResponse", "kind": "return",
     "note": "Sai mật khẩu ném BadCredentialsException -> 401; tài khoản chưa xác thực email bị từ chối sớm hơn trong cùng luồng."},
    {"from": "AuthController", "to": "Ứng dụng Flutter", "text": "200 OK + token", "kind": "return"},
  ])

# 4. Đổi email ----------------------------------------------------------------
S("seq_change_email.png", "Biểu đồ tuần tự - Đổi địa chỉ email",
  ["Người dùng", "Ứng dụng Flutter", "ProfileController", "ProfileService", "AWS SES", "PostgreSQL"],
  [
    {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Nhập email mới"},
    {"from": "Ứng dụng Flutter", "to": "ProfileController", "text": "POST /profile/email/change\n(Bearer token)"},
    {"from": "ProfileController", "to": "ProfileService", "text": "changeEmail(userId, newEmail)"},
    {"from": "ProfileService", "to": "PostgreSQL", "text": "Kiểm tra email mới\nchưa được dùng"},
    {"from": "PostgreSQL", "to": "ProfileService", "text": "Hợp lệ", "kind": "return"},
    {"from": "ProfileService", "to": "PostgreSQL", "text": "UPDATE pending_email,\nverification_code"},
    {"from": "ProfileService", "to": "AWS SES", "text": "Gửi mã OTP đến email mới"},
    {"from": "ProfileService", "to": "ProfileController", "text": "202 Accepted", "kind": "return"},
    {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Nhập mã OTP nhận được"},
    {"from": "Ứng dụng Flutter", "to": "ProfileController", "text": "POST /profile/email/confirm"},
    {"from": "ProfileController", "to": "ProfileService", "text": "confirmEmailChange(userId, code)"},
    {"from": "ProfileService", "to": "PostgreSQL", "text": "UPDATE email = pending_email,\npending_email = null",
     "note": "Toàn bộ bước cập nhật diễn ra trong một giao dịch; email cũ chỉ được thay khi mã khớp và còn hiệu lực."},
    {"from": "ProfileService", "to": "ProfileController", "text": "200 OK", "kind": "return"},
    {"from": "ProfileController", "to": "Ứng dụng Flutter", "text": "Email đã cập nhật", "kind": "return"},
  ])

# 5. Đồng bộ bước chân ---------------------------------------------------------
S("seq_step_sync.png", "Biểu đồ tuần tự - Đồng bộ số bước chân lên máy chủ",
  ["Cảm biến bước chân", "StepTracker", "Bộ nhớ cục bộ", "StepController", "StepService", "PostgreSQL"],
  [
    {"from": "Cảm biến bước chân", "to": "StepTracker", "text": "Sự kiện step (độ lệch cảm biến)"},
    {"from": "StepTracker", "to": "Bộ nhớ cục bộ", "text": "Đọc checkpoint toàn thiết bị\nvà tổng đã ghi nhận của tài khoản"},
    {"from": "Bộ nhớ cục bộ", "to": "StepTracker", "text": "Giá trị hiện tại", "kind": "return"},
    {"from": "StepTracker", "to": "StepTracker", "text": "delta = cảm biến − checkpoint;\ncộng delta vào tổng của\ntài khoản đang đăng nhập", "self": True},
    {"from": "StepTracker", "to": "Bộ nhớ cục bộ", "text": "Ghi checkpoint mới (dùng chung\ncho mọi tài khoản trên máy)",
     "note": "Checkpoint toàn thiết bị đảm bảo khi hai tài khoản luân phiên dùng chung một điện thoại, mỗi tài khoản chỉ được cộng đúng phần bước đi của chính mình."},
    {"from": "StepTracker", "to": "StepController", "text": "PUT /steps/{date}\n(mỗi 30 giây hoặc khi mở lại ứng dụng)"},
    {"from": "StepController", "to": "StepService", "text": "saveSteps(userId, date, count)"},
    {"from": "StepService", "to": "PostgreSQL", "text": "UPSERT daily_steps\n(user_id, step_date)"},
    {"from": "PostgreSQL", "to": "StepService", "text": "OK", "kind": "return"},
    {"from": "StepService", "to": "StepController", "text": "StepEntryResponse", "kind": "return"},
  ])

# 6. Ghi nhận theo giờ ----------------------------------------------------------
S("seq_hourly_split.png", "Biểu đồ tuần tự - Phân bổ bước chân theo giờ khi có khoảng trống",
  ["StepTracker", "StepController", "StepService", "HourlyStepsRepository", "PostgreSQL"],
  [
    {"from": "StepTracker", "to": "StepTracker", "text": "Ứng dụng mở lại sau khi bị\nđóng/chuyển nền một khoảng thời gian",
     "self": True},
    {"from": "StepTracker", "to": "StepTracker",
     "text": "Tính delta lớn kể từ checkpoint\ntheo thời gian lần trước", "self": True},
    {"from": "StepTracker", "to": "StepTracker",
     "text": "Chia delta theo tỉ lệ thời gian\ngiao với từng giờ đã trôi qua\n(giới hạn tối đa 2 giờ)", "self": True,
     "note": "Nếu khoảng trống vượt quá 2 giờ, toàn bộ delta được ghi nhận vào giờ nhận được thay vì trải đều, tránh tạo ra một dải hoạt động giả không có thật."},
    {"from": "StepTracker", "to": "StepController", "text": "PUT /steps/{date}/hours\n(danh sách theo giờ, một lần gọi)"},
    {"from": "StepController", "to": "StepService", "text": "saveHourlySteps(userId, date, list)"},
    {"from": "StepService", "to": "HourlyStepsRepository", "text": "UPSERT từng dòng\n(user_id, step_date, hour_of_day)"},
    {"from": "HourlyStepsRepository", "to": "PostgreSQL", "text": "Ghi theo lô (batch)"},
    {"from": "PostgreSQL", "to": "HourlyStepsRepository", "text": "OK", "kind": "return"},
    {"from": "StepService", "to": "StepController", "text": "HourlyStepsListResponse", "kind": "return"},
  ])

# 7. Kết bạn --------------------------------------------------------------------
S("seq_friend_request.png", "Biểu đồ tuần tự - Gửi và chấp nhận lời mời kết bạn",
  ["Người dùng A", "Ứng dụng Flutter", "FriendController", "FriendshipService", "PostgreSQL"],
  [
    {"from": "Người dùng A", "to": "Ứng dụng Flutter", "text": "Tìm kiếm và chọn người dùng B"},
    {"from": "Ứng dụng Flutter", "to": "FriendController", "text": "POST /friends/requests\n{ addresseeId: B }"},
    {"from": "FriendController", "to": "FriendshipService", "text": "sendRequest(A, B)"},
    {"from": "FriendshipService", "to": "PostgreSQL", "text": "Kiểm tra B đã gửi lời mời\ncho A trước đó chưa (chiều ngược lại)"},
    {"from": "PostgreSQL", "to": "FriendshipService", "text": "Có một lời mời PENDING\ntừ B -> A", "kind": "return"},
    {"from": "FriendshipService", "to": "FriendshipService",
     "text": "Hai chiều trùng nhau:\ntự động chuyển lời mời\ncủa B sang ACCEPTED", "self": True,
     "note": "Nếu không có lời mời ngược chiều, hệ thống tạo một dòng PENDING mới từ A đến B và chờ B phản hồi."},
    {"from": "FriendshipService", "to": "PostgreSQL", "text": "UPDATE friendships\nSET status = ACCEPTED"},
    {"from": "FriendshipService", "to": "FriendController", "text": "Đã là bạn bè", "kind": "return"},
    {"from": "FriendController", "to": "Ứng dụng Flutter", "text": "200 OK", "kind": "return"},
  ])

# 8. Tư vấn AI --------------------------------------------------------------------
S("seq_consultant.png", "Biểu đồ tuần tự - Nhận tư vấn sức khỏe từ AI",
  ["Người dùng", "Ứng dụng Flutter", "ConsultantController", "ConsultantService", "PostgreSQL", "Claude API"],
  [
    {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Nhấn \"Nhận tư vấn\""},
    {"from": "Ứng dụng Flutter", "to": "ConsultantController", "text": "POST /consultant/advice"},
    {"from": "ConsultantController", "to": "ConsultantService", "text": "getAdvice(userId)"},
    {"from": "ConsultantService", "to": "ConsultantService",
     "text": "Kiểm tra thời gian chờ\n30 giây kể từ lần gọi trước", "self": True},
    {"from": "ConsultantService", "to": "PostgreSQL",
     "text": "Lấy hồ sơ và 14 ngày\ndữ liệu bước chân gần nhất"},
    {"from": "PostgreSQL", "to": "ConsultantService", "text": "Hồ sơ + lịch sử", "kind": "return"},
    {"from": "ConsultantService", "to": "ConsultantService",
     "text": "Tổng hợp thành đoạn văn bản\nmô tả ngắn gọn", "self": True},
    {"from": "ConsultantService", "to": "Claude API", "text": "Gửi yêu cầu sinh lời khuyên\n(mô hình Claude Haiku)"},
    {"from": "Claude API", "to": "ConsultantService", "text": "Đoạn tư vấn dạng văn bản", "kind": "return",
     "note": "Gọi lại trong vòng 30 giây bị từ chối với mã 400 kèm thông báo cụ thể, hiển thị trực tiếp cho người dùng thay vì một lỗi chung chung."},
    {"from": "ConsultantService", "to": "ConsultantController", "text": "Lời khuyên", "kind": "return"},
    {"from": "ConsultantController", "to": "Ứng dụng Flutter", "text": "200 OK", "kind": "return"},
  ])

# 9. Đăng bài & tương tác -----------------------------------------------------
S("seq_post_feed.png", "Biểu đồ tuần tự - Đăng bài chia sẻ tiến độ và thích bài đăng",
  ["Người dùng", "Ứng dụng Flutter", "PostController", "PostService", "PostgreSQL"],
  [
    {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Chọn \"Chia sẻ tiến độ hôm nay\""},
    {"from": "Ứng dụng Flutter", "to": "PostController", "text": "POST /posts\n(số bước, mục tiêu, calo...)"},
    {"from": "PostController", "to": "PostService", "text": "createPost(userId, data)"},
    {"from": "PostService", "to": "PostgreSQL", "text": "INSERT INTO posts"},
    {"from": "PostgreSQL", "to": "PostService", "text": "Bài đăng đã lưu", "kind": "return"},
    {"from": "PostService", "to": "PostController", "text": "201 Created", "kind": "return"},
    {"from": "Ứng dụng Flutter", "to": "PostController", "text": "GET /posts/feed?page=0",
     "note": "Bảng tin chỉ hiển thị bài đăng của những người dùng đã là bạn bè, không bao gồm người lạ."},
    {"from": "PostController", "to": "PostService", "text": "getFeed(userId, page)"},
    {"from": "PostService", "to": "PostgreSQL", "text": "SELECT posts của bạn bè,\nsắp xếp mới nhất trước"},
    {"from": "PostgreSQL", "to": "PostService", "text": "Danh sách bài đăng", "kind": "return"},
    {"from": "PostService", "to": "PostController", "text": "Trang kết quả", "kind": "return"},
    {"from": "Người dùng", "to": "Ứng dụng Flutter", "text": "Nhấn biểu tượng thích"},
    {"from": "Ứng dụng Flutter", "to": "PostController", "text": "POST /posts/{id}/like"},
    {"from": "PostController", "to": "PostService", "text": "like(userId, postId)"},
    {"from": "PostService", "to": "PostgreSQL", "text": "INSERT INTO post_likes\n(ràng buộc duy nhất post_id, user_id)"},
    {"from": "PostgreSQL", "to": "PostService", "text": "OK", "kind": "return"},
  ])

print("done")
