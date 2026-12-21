const { seqDiagram } = require("./gen_seq");

const U = 0, APP = 1, SRV = 2, DB = 3, EX = 4; // common column indices

seqDiagram("seq_register.tex", ["Người dùng", "Ứng dụng", "Máy chủ", "CSDL", "Amazon SES"], [
  ["msg", U, APP, "Nhập email, mật khẩu,\\\\tên người dùng"],
  ["msg", APP, SRV, "POST /auth/register"],
  ["msg", SRV, DB, "Kiểm tra email/tên\\\\đã tồn tại?"],
  ["msg", DB, SRV, "Chưa tồn tại", { dashed: true }],
  ["self", SRV, "Băm mật khẩu (BCrypt),\\\\sinh mã OTP"],
  ["msg", SRV, DB, "Lưu tài khoản\\\\(chưa xác thực)"],
  ["msg", SRV, EX, "Gửi email chứa mã OTP"],
  ["msg", SRV, APP, "201 Created", { dashed: true }],
  ["msg", APP, U, "Chuyển màn hình nhập OTP", { dashed: true }],
]);

seqDiagram("seq_verify_otp.tex", ["Người dùng", "Ứng dụng", "Máy chủ", "CSDL"], [
  ["msg", U, APP, "Nhập mã OTP"],
  ["msg", APP, SRV, "POST /auth/verify-email"],
  ["msg", SRV, DB, "Kiểm tra mã đúng\\\\và còn hạn (10 phút)"],
  ["msg", DB, SRV, "Khớp", { dashed: true }],
  ["self", SRV, "Kích hoạt tài khoản,\\\\cấp JWT access token"],
  ["msg", SRV, APP, "200 OK + JWT", { dashed: true }],
  ["msg", APP, U, "Vào màn hình thiết lập hồ sơ", { dashed: true }],
]);

seqDiagram("seq_login.tex", ["Người dùng", "Ứng dụng", "Máy chủ", "CSDL"], [
  ["msg", U, APP, "Nhập email và mật khẩu"],
  ["msg", APP, SRV, "POST /auth/login"],
  ["msg", SRV, DB, "Lấy tài khoản theo email"],
  ["msg", DB, SRV, "Trả bản ghi tài khoản", { dashed: true }],
  ["self", SRV, "So khớp mật khẩu\\\\đã băm (BCrypt)"],
  ["msg", SRV, APP, "200 OK + JWT\\\\(hiệu lực 24 giờ)", { dashed: true }],
  ["msg", APP, U, "Vào màn hình Hoạt động hôm nay", { dashed: true }],
]);

seqDiagram("seq_change_email.tex", ["Người dùng", "Ứng dụng", "Máy chủ", "CSDL", "Amazon SES"], [
  ["msg", U, APP, "Nhập email mới"],
  ["msg", APP, SRV, "POST /profile/email/change"],
  ["msg", SRV, DB, "Kiểm tra email mới\\\\chưa tồn tại"],
  ["msg", DB, SRV, "Chưa tồn tại", { dashed: true }],
  ["self", SRV, "Lưu pending\\_email,\\\\sinh mã OTP mới"],
  ["msg", SRV, EX, "Gửi OTP tới email mới"],
  ["msg", SRV, APP, "200 OK", { dashed: true }],
  ["msg", U, APP, "Nhập mã OTP"],
  ["msg", APP, SRV, "POST /profile/email/confirm"],
  ["msg", SRV, DB, "Cập nhật email chính thức\\\\(một giao dịch duy nhất)"],
  ["msg", SRV, APP, "200 OK", { dashed: true }],
]);

seqDiagram("seq_step_sync.tex", ["Cảm biến", "Ứng dụng", "Máy chủ", "CSDL"], [
  ["msg", 0, APP, "Số bước cộng dồn\\\\(bộ đếm phần cứng)"],
  ["self", APP, "Tính phần chênh lệch\\\\so với mốc tham chiếu"],
  ["msg", APP, SRV, "PUT /steps/{date}"],
  ["msg", SRV, DB, "Cộng dồn vào daily\\_steps\\\\(upsert)"],
  ["msg", DB, SRV, "OK", { dashed: true }],
  ["msg", SRV, APP, "200 OK", { dashed: true }],
]);

seqDiagram("seq_hourly_split.tex", ["Ứng dụng", "Máy chủ", "CSDL"], [
  ["msg", 0, 1, "PUT /steps/{date}/hours\\\\(kèm thời điểm đóng/mở app)"],
  ["self", 1, "Tính khoảng thời gian\\\\ứng dụng đã đóng"],
  ["note", 0, 2, "Dưới 2 giờ: phân bổ số bước theo tỉ lệ thời gian vào từng giờ đã trôi qua. Trên 2 giờ: cộng dồn toàn bộ vào giờ mở lại ứng dụng."],
  ["msg", 1, 2, "Upsert hourly\\_steps\\\\cho từng giờ liên quan"],
  ["msg", 2, 1, "OK", { dashed: true }],
  ["msg", 1, 0, "200 OK", { dashed: true }],
]);

seqDiagram("seq_friend_request.tex", ["Người dùng A", "Ứng dụng", "Máy chủ", "CSDL"], [
  ["msg", U, APP, "Chọn gửi lời mời\\\\kết bạn tới B"],
  ["msg", APP, SRV, "POST /friends/requests"],
  ["msg", SRV, DB, "Kiểm tra lời mời\\\\chiều ngược lại (B→A)"],
  ["msg", DB, SRV, "Kết quả kiểm tra", { dashed: true }],
  ["note", 1, 3, "Nếu B đã gửi lời mời trước: tự động chuyển cả hai sang ACCEPTED. Ngược lại: tạo bản ghi PENDING mới theo chiều A→B."],
  ["msg", SRV, DB, "Lưu/cập nhật\\\\bản ghi friendships"],
  ["msg", SRV, APP, "200 OK", { dashed: true }],
]);

seqDiagram("seq_consultant.tex", ["Người dùng", "Ứng dụng", "Máy chủ", "CSDL", "Gemini API"], [
  ["msg", U, APP, "Nhấn \"Nhận tư vấn\""],
  ["msg", APP, SRV, "POST /consultant/advice"],
  ["self", SRV, "Kiểm tra giới hạn\\\\30 giây giữa hai lần gọi"],
  ["msg", SRV, DB, "Lấy hồ sơ + 14 ngày\\\\dữ liệu vận động gần nhất"],
  ["msg", DB, SRV, "Dữ liệu hồ sơ/vận động", { dashed: true }],
  ["msg", SRV, EX, "Gọi API sinh lời khuyên"],
  ["msg", EX, SRV, "Đoạn văn bản tư vấn", { dashed: true }],
  ["msg", SRV, APP, "200 OK + lời khuyên", { dashed: true }],
  ["msg", APP, U, "Hiển thị thẻ lời khuyên", { dashed: true }],
]);

seqDiagram("seq_forgot_password.tex", ["Người dùng", "Ứng dụng", "Máy chủ", "CSDL", "Amazon SES"], [
  ["msg", U, APP, "Nhập email tài khoản"],
  ["msg", APP, SRV, "POST /auth/forgot-password"],
  ["msg", SRV, DB, "Tìm tài khoản theo email"],
  ["msg", DB, SRV, "Kết quả tìm kiếm", { dashed: true }],
  ["note", 1, 3, "Dù tài khoản có tồn tại hay không, máy chủ luôn trả về cùng một thông báo - tránh lộ thông tin email nào đã đăng ký."],
  ["self", SRV, "Nếu tồn tại: sinh mã,\\\\lưu mã và hạn 15 phút"],
  ["msg", SRV, EX, "Gửi email chứa mã đặt lại mật khẩu"],
  ["msg", SRV, APP, "200 OK (thông báo chung)", { dashed: true }],
  ["msg", U, APP, "Nhập mã và mật khẩu mới"],
  ["msg", APP, SRV, "POST /auth/reset-password"],
  ["msg", SRV, DB, "Kiểm tra mã đúng\\\\và còn hạn"],
  ["msg", DB, SRV, "Khớp", { dashed: true }],
  ["self", SRV, "Băm mật khẩu mới (BCrypt),\\\\cấp JWT access token"],
  ["msg", SRV, APP, "200 OK + JWT", { dashed: true }],
  ["msg", APP, U, "Vào thẳng Hoạt động hôm nay", { dashed: true }],
]);

seqDiagram("seq_post_feed.tex", ["Người dùng", "Ứng dụng", "Máy chủ", "CSDL"], [
  ["msg", U, APP, "Chọn \"Chia sẻ tiến độ\\\\hôm nay\""],
  ["msg", APP, SRV, "POST /posts"],
  ["msg", SRV, DB, "Lưu bài đăng mới"],
  ["msg", SRV, APP, "200 OK", { dashed: true }],
  ["msg", U, APP, "Mở bảng tin"],
  ["msg", APP, SRV, "GET /posts/feed"],
  ["msg", SRV, DB, "Lấy bài đăng của bạn bè\\\\(phân trang, mới nhất trước)"],
  ["msg", DB, SRV, "Danh sách bài đăng", { dashed: true }],
  ["msg", SRV, APP, "200 OK", { dashed: true }],
  ["msg", U, APP, "Nhấn thích bài đăng"],
  ["msg", APP, SRV, "POST /posts/{id}/like"],
  ["msg", SRV, DB, "Thêm lượt thích\\\\(ràng buộc duy nhất)"],
  ["msg", SRV, APP, "200 OK", { dashed: true }],
]);

console.log("wrote 9 sequence diagram sources");
