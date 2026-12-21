const H = require("../helpers");
const { p, pIndent, h1, h2, h3, bullet, table } = H;
const ch4 = require("./ch4");
const T = (hd, rows, w, cap, ch) => table(hd, rows, w, cap, { chapter: ch });

const B = [
  h1("PHỤ LỤC B. CHI TIẾT CÁC BẢNG TRONG CƠ SỞ DỮ LIỆU"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã người dùng"], ["email", "String (duy nhất)", "Địa chỉ email đăng nhập"],
    ["password_hash", "String", "Mật khẩu đã băm bằng BCrypt"],
    ["email_verified", "Boolean", "Đã xác thực OTP hay chưa"],
    ["verification_code", "String(6)", "Mã OTP hiện hành"],
    ["verification_code_expires_at", "DateTime", "Thời điểm hết hạn mã OTP"],
    ["pending_email", "String", "Email mới đang chờ xác nhận khi đổi email"],
    ["created_at / updated_at", "DateTime", "Thời điểm tạo / cập nhật"],
  ], [4, 4, 8], "Bảng users", "B"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK, FK → users.id)", "Trùng khóa chính với users (quan hệ một-một)"],
    ["username", "String (duy nhất)", "Tên người dùng hiển thị, dùng để tìm kiếm kết bạn"],
    ["full_name", "String", "Họ và tên"], ["description", "String", "Mô tả ngắn cá nhân"],
    ["avatar_id", "String", "Mã ảnh đại diện đã chọn"],
    ["age, weight_kg, height_cm, gender", "Integer / Decimal / String", "Số đo cơ thể phục vụ tính BMR, MET, quãng đường"],
    ["profile_completed", "Boolean", "Đã hoàn tất thiết lập hồ sơ lần đầu hay chưa"],
    ["step_goal, active_minutes_goal, calorie_goal", "Integer", "Ba mục tiêu vận động cá nhân"],
    ["created_at / updated_at", "DateTime", "Thời điểm tạo / cập nhật"],
  ], [4, 4, 8], "Bảng user_profiles", "B"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bản ghi"], ["user_id", "UUID (FK → users.id)", "Chủ sở hữu bản ghi"],
    ["step_date", "Date", "Ngày ghi nhận"], ["step_count", "Integer", "Tổng số bước trong ngày"],
    ["active_minutes", "Integer", "Tổng phút hoạt động trong ngày"],
    ["Ràng buộc", "UNIQUE (user_id, step_date)", "Một bản ghi duy nhất cho mỗi người dùng - mỗi ngày"],
  ], [4, 4, 8], "Bảng daily_steps", "B"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bản ghi"], ["user_id", "UUID (FK → users.id)", "Chủ sở hữu bản ghi"],
    ["step_date, hour_of_day", "Date, Integer (0-23)", "Ngày và giờ trong ngày"],
    ["step_count, active_minutes", "Integer", "Số bước và phút hoạt động trong đúng khung giờ đó"],
    ["Ràng buộc", "UNIQUE (user_id, step_date, hour_of_day)", "Một bản ghi duy nhất cho mỗi người dùng - ngày - giờ"],
  ], [4, 4, 8], "Bảng hourly_steps (chỉ lưu 7 ngày gần nhất, tự động dọn định kỳ)", "B"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bản ghi"],
    ["requester_id, addressee_id", "UUID (FK → users.id)", "Người gửi và người nhận lời mời"],
    ["status", "Enum: PENDING/ACCEPTED/DECLINED", "Trạng thái quan hệ"],
    ["Ràng buộc", "UNIQUE (requester_id, addressee_id)", "Một cặp gửi - nhận chỉ có đúng một bản ghi theo chiều đó"],
  ], [4, 4, 8], "Bảng friendships", "B"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bài đăng"], ["user_id", "UUID (FK → users.id)", "Tác giả bài đăng"],
    ["post_date", "Date", "Ngày chia sẻ"],
    ["step_count, step_goal", "Integer", "Số bước và mục tiêu bước chân tại thời điểm đăng"],
    ["active_minutes, active_minutes_goal", "Integer", "Phút hoạt động và mục tiêu tương ứng"],
    ["calorie_count, calorie_goal", "Integer", "Lượng calo và mục tiêu tương ứng"],
    ["created_at", "DateTime", "Thời điểm đăng"],
  ], [4, 4, 8], "Bảng posts", "B"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bản ghi"], ["post_id", "UUID (FK → posts.id)", "Bài đăng được thích"],
    ["user_id", "UUID (FK → users.id)", "Người thích"],
    ["Ràng buộc", "UNIQUE (post_id, user_id)", "Một người chỉ thích một bài đăng đúng một lần"],
  ], [4, 4, 8], "Bảng post_likes", "B"),
];

const C = [
  h1("PHỤ LỤC C. HƯỚNG DẪN CÀI ĐẶT VÀ TRIỂN KHAI HỆ THỐNG"),
  h2("C.1. Cài đặt và chạy trên máy cá nhân"),
  pIndent("Chuẩn bị môi trường: JDK 21 trở lên, Maven, Flutter SDK, PostgreSQL 14 trở lên, Android Studio (để chạy trên thiết bị/máy giả lập Android)."),
  pIndent("Máy chủ ứng dụng: tạo cơ sở dữ liệu PostgreSQL rỗng tên steptrack; khai báo các biến môi trường gồm chuỗi kết nối cơ sở dữ liệu, khóa ký JWT, thông tin xác thực Amazon SES và khóa API của Anthropic Claude; chạy lệnh mvn spring-boot:run tại thư mục backend. Máy chủ mặc định lắng nghe tại cổng 8080, đường dẫn gốc /api."),
  pIndent("Ứng dụng di động: chạy flutter pub get để tải phụ thuộc; cấu hình địa chỉ máy chủ trong tệp cấu hình môi trường (env.json); chạy flutter run để cài đặt lên thiết bị hoặc máy giả lập đang kết nối."),
  h2("C.2. Triển khai lên môi trường thật"),
  pIndent("Máy chủ ứng dụng được đóng gói thành một tệp jar bằng Maven, sao chép lên máy ảo Amazon EC2 (Amazon Linux 2023) và chạy dưới dạng dịch vụ systemd, tự khởi động lại khi gặp sự cố và khi máy chủ khởi động lại. Cơ sở dữ liệu PostgreSQL chạy trên Amazon RDS, không công khai ra Internet, chỉ cho phép kết nối từ máy chủ ứng dụng. nginx được cấu hình làm reverse proxy phía trước máy chủ ứng dụng và phục vụ tệp tĩnh của bản Web, kèm chứng chỉ HTTPS cấp bởi Let's Encrypt, gia hạn tự động qua một tác vụ định kỳ của hệ điều hành."),
  pIndent("Quy trình cập nhật phiên bản mới: đóng gói lại tệp jar, sao chép lên máy chủ, khởi động lại dịch vụ systemd; đối với bản Web, dựng lại gói tĩnh Flutter Web rồi sao chép vào thư mục nginx phục vụ."),
];

const D = [
  h1("PHỤ LỤC D. KẾT QUẢ KIỂM ĐỊNH - MA TRẬN TRUY VẾT ĐẦY ĐỦ"),
  ...T(["Mã UC", "Tên use case", "Test case chứng minh", "Mức đáp ứng"], [
    ["UC1.1", "Đăng ký tài khoản bằng email", "TC-N1-01, 02, 03, 04, 05", "Đáp ứng"],
    ["UC1.2", "Xác thực tài khoản bằng mã OTP", "TC-N1-06, 07, 08, 09", "Đáp ứng"],
    ["UC1.3", "Đăng nhập bằng email và mật khẩu", "TC-N1-10, 11, 12", "Đáp ứng"],
    ["UC1.4", "Đăng nhập bằng Google", "TC-N1-13, 14", "Đáp ứng"],
    ["UC1.5", "Đổi địa chỉ email", "TC-N1-15, 16, 17, 18", "Đáp ứng"],
    ["UC1.6", "Đăng xuất", "TC-N1-19", "Đáp ứng"],
    ["UC1.7", "Xóa tài khoản", "TC-N1-20", "Đáp ứng"],
    ["UC2.1", "Xem và cập nhật hồ sơ cá nhân", "TC-N2-01, 02, 03", "Đáp ứng"],
    ["UC2.2", "Chọn ảnh đại diện", "TC-N2-04", "Đáp ứng"],
    ["UC2.3", "Thiết lập mục tiêu vận động", "TC-N2-05, 06", "Đáp ứng"],
    ["UC2.4", "Chọn giao diện sáng - tối - theo hệ thống", "TC-N2-07, 08", "Đáp ứng"],
    ["UC2.5", "Bật/tắt thông báo đạt mục tiêu", "TC-N2-09, 10", "Đáp ứng"],
    ["(Settings dirty-guard)", "Xác nhận khi rời tab có thay đổi chưa lưu", "TC-N2-11, 12", "Đáp ứng"],
    ["UC3.1", "Xem số bước chân hôm nay theo thời gian thực", "TC-N3-01, 02, 03, 04, 05", "Đáp ứng"],
    ["UC3.2", "Xem phút hoạt động, calo, quãng đường", "TC-N3-06, 07, 08, 09", "Đáp ứng"],
    ["UC3.3", "Xem dải tóm tắt 7 ngày", "TC-N3-10", "Đáp ứng"],
    ["UC3.4", "Chọn ngày bất kỳ để xem lại lịch sử", "TC-N3-11, 12", "Đáp ứng"],
    ["UC3.5", "Xem biểu đồ chi tiết theo từng giờ", "TC-N3-13, 14, 15, 16", "Đáp ứng"],
    ["(Vận hành chung)", "Làm mới / mất kết nối mạng", "TC-N3-17, 18", "Đáp ứng"],
    ["UC4.1", "Yêu cầu nhận tư vấn sức khỏe", "TC-N4-01, 02, 03, 04", "Đáp ứng"],
    ["UC4.2", "Xem lời khuyên do AI tạo ra", "TC-N4-01", "Đáp ứng"],
    ["UC4.3", "Thử lại khi có lỗi", "TC-N4-05, 06", "Đáp ứng"],
    ["(Hồ sơ chưa đủ)", "Tư vấn khi hồ sơ thiếu dữ liệu", "TC-N4-07", "Đáp ứng"],
    ["UC5.1", "Tìm kiếm người dùng theo tên", "TC-N5-01, 02", "Đáp ứng"],
    ["UC5.2", "Khám phá gợi ý kết bạn", "TC-N5-03", "Đáp ứng"],
    ["UC5.3", "Gửi lời mời kết bạn", "TC-N5-04, 05, 06", "Đáp ứng"],
    ["UC5.4", "Chấp nhận / từ chối lời mời", "TC-N5-07, 08, 10", "Đáp ứng"],
    ["UC5.5", "Thu hồi lời mời đã gửi", "TC-N5-09", "Đáp ứng"],
    ["UC5.6", "Hủy kết bạn", "TC-N5-11", "Đáp ứng"],
    ["UC5.7", "Xem danh sách bạn bè", "TC-N5-12, 13", "Đáp ứng"],
    ["UC5.8", "Xem bảng xếp hạng bước chân", "TC-N5-14, 15", "Đáp ứng"],
    ["UC6.1", "Đăng bài chia sẻ tiến độ", "TC-N6-01, 08", "Đáp ứng"],
    ["UC6.2", "Xem bảng tin của bạn bè", "TC-N6-02, 03, 07", "Đáp ứng"],
    ["UC6.3", "Thích / bỏ thích bài đăng", "TC-N6-04, 05, 06", "Đáp ứng"],
  ], [2.5, 6, 4.5, 2], "Ma trận truy vết use case - test case đầy đủ", "D"),
  pIndent("Toàn bộ 31 use case đều ở mức Đáp ứng, không có use case nào chưa được kiểm chứng bằng test case thực tế."),
];

const E = [
  h1("PHỤ LỤC E. DANH SÁCH ĐẦY ĐỦ TEST CASE"),
  pIndent(`Danh sách đầy đủ ${ch4.totalTC} test case đã thực thi, nhóm theo sáu nhóm chức năng tương ứng mục 4.2.`),
  ...T(["Mã TC", "Mô tả kịch bản", "Dữ liệu đầu vào", "Kết quả mong đợi"],
    ch4.testRows, [2.2, 4.3, 4, 4.5], "Danh sách đầy đủ test case (tất cả đều đạt - Pass)", "E"),
];

module.exports = { B, C, D, E };
