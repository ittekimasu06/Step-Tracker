const H = require("../helpers");
const { p, pIndent, h1, h2, h3, h4, bullet, figure, table } = H;
const F = (name, cap, opts) => figure(name, cap, { chapter: 3, maxWidthPx: 480, ...opts });
const T = (hd, rows, w, cap) => table(hd, rows, w, cap, { chapter: 3 });

const congNghe = [
  h1("CHƯƠNG 3. CÀI ĐẶT VÀ TRIỂN KHAI HỆ THỐNG"),
  h2("3.1. Công nghệ sử dụng"),

  h3("3.1.1. Flutter và Dart - ứng dụng di động đa nền tảng"),
  pIndent("Flutter là bộ công cụ phát triển giao diện mã nguồn mở của Google, cho phép biên dịch cùng một mã nguồn Dart sang nhiều nền tảng đích (Android, iOS, Web) [2]. Ứng dụng dùng go_router để định tuyến theo dạng ngăn xếp có trạng thái (StatefulShellRoute), giữ nguyên trạng thái của từng tab khi chuyển qua lại giữa Hoạt động, Tư vấn, Bạn bè và Cài đặt; provider để quản lý trạng thái toàn cục (phiên đăng nhập, giao diện sáng/tối); dio làm HTTP client gọi REST API; pedometer để đọc cảm biến đếm bước phần cứng trên Android; flutter_secure_storage để lưu JWT an toàn trên thiết bị; fl_chart để vẽ biểu đồ theo giờ; flutter_local_notifications để hiển thị thông báo đạt mục tiêu cục bộ; google_sign_in cho đăng nhập Google."),
  pIndent("Lý do chọn Flutter: cho phép một người phát triển duy trì một mã nguồn duy nhất cho cả bản Android và bản Web, thay vì phải xây dựng hai ứng dụng riêng biệt bằng hai công nghệ khác nhau - quan trọng khi nguồn lực phát triển chỉ có một người. Hệ sinh thái gói thư viện của Flutter cũng có sẵn gói pedometer hỗ trợ đọc cảm biến bước chân trên Android mà không cần viết mã gốc (native code) riêng."),

  h3("3.1.2. Spring Boot - máy chủ ứng dụng"),
  pIndent("Spring Boot là nền tảng phát triển ứng dụng Java phổ biến cho kiến trúc REST API, đi kèm Spring Security cho xác thực/phân quyền và Spring Data JPA cho truy cập dữ liệu. Hệ thống dùng Spring Security kết hợp thư viện JWT (jjwt) để xác thực không trạng thái; Spring Data JPA ánh xạ các entity (User, UserProfile, DailySteps, HourlySteps, Friendship, Post, PostLike) tới PostgreSQL; BCrypt (có sẵn trong Spring Security) để băm mật khẩu; thư viện Google API Client để xác minh token đăng nhập Google; Amazon SES Java SDK để gửi email xác thực/OTP; HTTP client gọi Anthropic Claude API để sinh lời khuyên sức khỏe."),
  pIndent("Lý do chọn Spring Boot: hệ sinh thái trưởng thành cho REST API kèm xác thực JWT, tài liệu phong phú, và có cơ chế tiêm phụ thuộc (dependency injection) giúp tách rời rõ ràng Controller - Service - Repository đúng theo kiến trúc phân tầng đã chọn tại mục 2.6."),

  h3("3.1.3. PostgreSQL - cơ sở dữ liệu"),
  pIndent("PostgreSQL là hệ quản trị cơ sở dữ liệu quan hệ mã nguồn mở, hỗ trợ đầy đủ ràng buộc toàn vẹn (khóa ngoại, ràng buộc duy nhất) ngay ở tầng cơ sở dữ liệu [3]. Các ràng buộc duy nhất trên daily_steps, hourly_steps, friendships và post_likes (mục 2.7) đều được PostgreSQL thực thi, bảo đảm tính đúng đắn dữ liệu không chỉ phụ thuộc vào logic ứng dụng."),

  h3("3.1.4. Anthropic Claude API - tư vấn sức khỏe bằng AI"),
  pIndent("Tính năng tư vấn sức khỏe gọi tới mô hình Claude Haiku của Anthropic qua API. Claude Haiku là dòng mô hình cỡ nhỏ trong họ mô hình Claude, có chi phí mỗi lượt gọi thấp hơn đáng kể so với các mô hình cỡ lớn hơn (Sonnet, Opus) trong khi vẫn đủ khả năng tổng hợp một đoạn tư vấn ngắn từ dữ liệu có cấu trúc - phù hợp với một tác vụ sinh văn bản một lượt, không yêu cầu suy luận phức tạp nhiều bước. Việc giới hạn mỗi lượt gọi cách nhau tối thiểu 30 giây (mục 2.3.3.2) giúp kiểm soát chi phí vận hành ở mức chấp nhận được cho một ứng dụng cá nhân."),

  h3("3.1.5. Amazon Web Services - hạ tầng triển khai"),
  pIndent("Máy chủ ứng dụng chạy trên một máy ảo Amazon EC2; cơ sở dữ liệu PostgreSQL chạy trên Amazon RDS, tách biệt với máy chủ ứng dụng để có thể sao lưu và mở rộng độc lập; Amazon SES phụ trách gửi email xác thực và mã OTP; nginx đóng vai trò reverse proxy phía trước máy chủ ứng dụng, đồng thời phục vụ tệp tĩnh của bản Web; chứng chỉ HTTPS được cấp bởi Let's Encrypt, gia hạn tự động qua một tác vụ định kỳ systemd."),
  pIndent("Lý do chọn AWS: EC2 và RDS đều có gói miễn phí trong 12 tháng đầu, phù hợp một đồ án cá nhân; tách máy chủ ứng dụng khỏi cơ sở dữ liệu giúp mô phỏng đúng mô hình triển khai thực tế mà không cần đầu tư hạ tầng phức tạp hơn mức cần thiết."),

  h3("3.1.6. Công cụ hỗ trợ khác"),
  bullet("Quản lý mã nguồn: Git, GitHub."),
  bullet("Hệ điều hành máy chủ: Amazon Linux 2023."),
  bullet("Giám sát tiến trình máy chủ: systemd (steptrack-api.service), tự khởi động lại khi gặp lỗi."),
  bullet("Vẽ sơ đồ: công cụ dựng sơ đồ theo mã nguồn (matplotlib) nhằm bảo đảm mọi sơ đồ trong báo cáo phản ánh đúng, nhất quán với cấu trúc API và cơ sở dữ liệu thực tế của hệ thống."),
];

const moiTruong = [
  h2("3.2. Môi trường cài đặt hệ thống"),
  ...T(["Thành phần", "Công nghệ", "Vai trò"], [
    ["Ứng dụng di động", "Flutter / Dart", "Giao diện người dùng, Android và Web"],
    ["Máy chủ ứng dụng", "Spring Boot (Java)", "REST API, xác thực JWT, nghiệp vụ"],
    ["Cơ sở dữ liệu", "PostgreSQL (Amazon RDS)", "Lưu trữ dữ liệu có cấu trúc"],
    ["Mô hình AI", "Anthropic Claude Haiku", "Sinh lời khuyên sức khỏe"],
    ["Gửi email", "Amazon SES", "Gửi mã OTP, thông báo đổi email"],
    ["Máy chủ triển khai", "Amazon EC2 (Amazon Linux 2023)", "Chạy máy chủ ứng dụng qua systemd"],
    ["Reverse proxy / HTTPS", "nginx, Let's Encrypt", "Phục vụ bản Web, chứng chỉ HTTPS"],
  ], [4, 6, 7], "Thành phần công nghệ của hệ thống"),
  pIndent("Hệ thống được triển khai trên môi trường thật, truy cập được qua Internet, không phụ thuộc máy cá nhân của người thực hiện. Ứng dụng di động được cài đặt trực tiếp lên thiết bị Android thật để kiểm thử cảm biến bước chân, một tính năng không thể kiểm thử đầy đủ chỉ bằng máy giả lập."),
];

const giaoDien = [
  h2("3.3. Giao diện hệ thống"),
  pIndent("Phần này trình bày mockup giao diện của các màn hình chính theo từng nhóm chức năng. Mockup được dựng dưới dạng khung dây (wireframe) mô tả đúng bố cục và thành phần của từng màn hình thực tế trong ứng dụng."),

  h3("3.3.1. Nhóm màn hình xác thực"),
  ...F("mockup_auth.png", "Mockup màn hình đăng ký, xác thực OTP và đăng nhập"),
  pIndent("Màn hình đăng ký thu thập tên người dùng, email và mật khẩu. Sau khi đăng ký, ứng dụng chuyển sang màn hình nhập mã OTP gồm sáu ô nhập tương ứng sáu chữ số, kèm đồng hồ đếm ngược cho phép gửi lại mã sau khi hết hiệu lực. Màn hình đăng nhập hỗ trợ cả email/mật khẩu lẫn đăng nhập nhanh bằng Google."),

  h3("3.3.2. Màn hình Hoạt động hôm nay"),
  ...F("mockup_dashboard.png", "Mockup màn hình Hoạt động hôm nay"),
  pIndent("Màn hình chính hiển thị vòng tròn tiến độ số bước chân hôm nay so với mục tiêu, bốn thẻ chỉ số phụ (phút hoạt động, calo, quãng đường, phần trăm mục tiêu), dải tóm tắt bảy ngày gần nhất cho phép chạm vào để xem lại một ngày cụ thể, và biểu đồ chi tiết theo từng giờ trong ngày."),

  h3("3.3.3. Màn hình Tư vấn sức khỏe bằng AI"),
  ...F("mockup_consultant.png", "Mockup màn hình tư vấn sức khỏe bằng AI"),
  pIndent("Người dùng nhấn nút \"Nhận tư vấn mới\" để nhận một đoạn lời khuyên; nút bị vô hiệu hóa tạm thời trong 30 giây sau mỗi lần gọi để tuân thủ cơ chế giới hạn tần suất đã trình bày tại mục 2.3.3.2."),

  h3("3.3.4. Màn hình Bạn bè và bảng xếp hạng"),
  ...F("mockup_friends.png", "Mockup màn hình bạn bè và bảng xếp hạng", { maxWidthPx: 540 }),
  pIndent("Màn hình bạn bè gồm ba thẻ chuyển đổi: danh sách bạn bè (kèm số bước hôm nay của từng người), lời mời đang chờ, và bảng xếp hạng bước chân theo tuần sắp xếp giảm dần."),

  h3("3.3.5. Màn hình Cài đặt"),
  ...F("mockup_settings.png", "Mockup màn hình cài đặt"),
  pIndent("Màn hình cài đặt gồm thẻ hồ sơ cá nhân có thể mở rộng để chỉnh sửa, khối thiết lập ba mục tiêu vận động, bộ chọn giao diện sáng/tối/theo hệ thống, công tắc bật tắt thông báo đạt mục tiêu, và nút đăng xuất."),
];

module.exports = { congNghe, moiTruong, giaoDien };
