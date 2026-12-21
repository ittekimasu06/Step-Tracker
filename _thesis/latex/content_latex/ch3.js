const H = require("../helpers_latex");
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
  pIndent("Spring Boot là nền tảng phát triển ứng dụng Java phổ biến cho kiến trúc REST API [4], đi kèm Spring Security cho xác thực/phân quyền và Spring Data JPA cho truy cập dữ liệu. Hệ thống dùng Spring Security kết hợp thư viện JWT (jjwt) để xác thực không trạng thái; Spring Data JPA ánh xạ các entity (User, UserProfile, DailySteps, HourlySteps, Friendship, Post, PostLike) tới PostgreSQL; BCrypt (có sẵn trong Spring Security) để băm mật khẩu; thư viện Google API Client để xác minh token đăng nhập Google; Amazon SES Java SDK để gửi email xác thực/OTP; HTTP client (Spring RestClient) gọi Gemini API của Google để sinh lời khuyên sức khỏe."),
  pIndent("Lý do chọn Spring Boot: hệ sinh thái trưởng thành cho REST API kèm xác thực JWT, tài liệu phong phú, và có cơ chế tiêm phụ thuộc (dependency injection) giúp tách rời rõ ràng Controller - Service - Repository đúng theo kiến trúc phân tầng đã chọn tại mục 2.6."),

  h3("3.1.3. PostgreSQL - cơ sở dữ liệu"),
  pIndent("PostgreSQL là hệ quản trị cơ sở dữ liệu quan hệ mã nguồn mở, hỗ trợ đầy đủ ràng buộc toàn vẹn (khóa ngoại, ràng buộc duy nhất) ngay ở tầng cơ sở dữ liệu [3]. Các ràng buộc duy nhất trên daily_steps, hourly_steps, friendships và post_likes (mục 2.7) đều được PostgreSQL thực thi, bảo đảm tính đúng đắn dữ liệu không chỉ phụ thuộc vào logic ứng dụng."),

  h3("3.1.4. Gemini API - tư vấn sức khỏe bằng AI"),
  pIndent("Tính năng tư vấn sức khỏe gọi trực tiếp tới REST API công khai của mô hình Gemini (dòng Flash-Lite, bí danh phiên bản \"gemini-flash-lite-latest\") của Google [8], không qua SDK trung gian - chỉ một lệnh gọi HTTP POST JSON đơn giản bằng RestClient có sẵn của Spring. Dòng Flash-Lite có chi phí mỗi lượt gọi thấp hơn đáng kể so với các mô hình cỡ lớn hơn trong khi vẫn đủ khả năng tổng hợp một đoạn tư vấn ngắn từ dữ liệu có cấu trúc - phù hợp với một tác vụ sinh văn bản một lượt, không yêu cầu suy luận phức tạp nhiều bước. Dùng bí danh phiên bản thay vì tên mô hình gắn ngày cụ thể để tránh phải tự tay đổi tên mô hình mỗi khi Google ngừng hỗ trợ phiên bản cũ. Việc giới hạn mỗi lượt gọi cách nhau tối thiểu 30 giây (mục 2.3.3.4) giúp kiểm soát chi phí vận hành ở mức chấp nhận được cho một ứng dụng cá nhân."),

  h3("3.1.5. Amazon Web Services - hạ tầng triển khai"),
  pIndent("Máy chủ ứng dụng chạy trên một máy ảo Amazon EC2; cơ sở dữ liệu PostgreSQL chạy trên Amazon RDS, tách biệt với máy chủ ứng dụng để có thể sao lưu và mở rộng độc lập; Amazon SES phụ trách gửi email xác thực và mã OTP [9]; nginx đóng vai trò reverse proxy phía trước máy chủ ứng dụng, đồng thời phục vụ tệp tĩnh của bản Web; chứng chỉ HTTPS được cấp bởi Let's Encrypt, gia hạn tự động qua một tác vụ định kỳ systemd [11]."),
  pIndent("Lý do chọn AWS: EC2 và RDS đều có gói miễn phí trong 12 tháng đầu, phù hợp một đồ án cá nhân; tách máy chủ ứng dụng khỏi cơ sở dữ liệu giúp mô phỏng đúng mô hình triển khai thực tế mà không cần đầu tư hạ tầng phức tạp hơn mức cần thiết."),

  h3("3.1.6. Công cụ hỗ trợ khác"),
  bullet("Quản lý mã nguồn: Git, GitHub - toàn bộ lịch sử phát triển được lưu dưới dạng các commit theo từng tính năng, thuận tiện cho việc đối chiếu lại quá trình phát triển khi cần truy vết một hành vi hoặc một lỗi đã khắc phục."),
  bullet("Hệ điều hành máy chủ: Amazon Linux 2023 - bản phân phối Linux của Amazon tối ưu cho EC2, dùng trình quản lý gói dnf."),
  bullet("Giám sát tiến trình máy chủ: systemd (steptrack-api.service) chạy máy chủ ứng dụng dưới dạng một dịch vụ nền, tự khởi động lại khi tiến trình gặp lỗi hoặc khi máy chủ khởi động lại, không cần can thiệp thủ công."),
  bullet("Chứng chỉ bảo mật và reverse proxy: nginx đứng trước máy chủ ứng dụng, phục vụ đồng thời bản Web tĩnh và chuyển tiếp yêu cầu API; chứng chỉ HTTPS do Let's Encrypt cấp qua Certbot, gia hạn tự động bằng một tác vụ định kỳ systemd riêng, không phụ thuộc thao tác thủ công mỗi khi chứng chỉ sắp hết hạn."),
  bullet("Vẽ sơ đồ: toàn bộ sơ đồ trong báo cáo (biểu đồ use case, biểu đồ tuần tự, biểu đồ hoạt động, biểu đồ lớp, sơ đồ kiến trúc) được dựng bằng TikZ (gói vẽ hình vector của LaTeX) theo mã nguồn thay vì công cụ vẽ tay, nhằm bảo đảm hình vẽ sắc nét ở mọi độ phóng to, nhất quán về kiểu dáng xuyên suốt báo cáo, và khớp đúng với cấu trúc API, cơ sở dữ liệu thực tế của hệ thống thay vì minh họa mang tính ước lệ."),
  bullet("Soạn thảo báo cáo: toàn bộ báo cáo được biên dịch bằng XeLaTeX từ mã nguồn, cho phép tách nội dung văn bản khỏi định dạng trình bày, quản lý số thứ tự hình/bảng và mục lục tự động, giảm thiểu sai lệch định dạng khi chỉnh sửa nội dung ở giai đoạn sau của đồ án."),
];

const moiTruong = [
  h2("3.2. Môi trường cài đặt hệ thống"),
  ...T(["Thành phần", "Công nghệ", "Vai trò"], [
    ["Ứng dụng di động", "Flutter / Dart", "Giao diện người dùng, Android và Web"],
    ["Máy chủ ứng dụng", "Spring Boot (Java)", "REST API, xác thực JWT, nghiệp vụ"],
    ["Cơ sở dữ liệu", "PostgreSQL (Amazon RDS)", "Lưu trữ dữ liệu có cấu trúc"],
    ["Mô hình AI", "Google Gemini (Flash-Lite)", "Sinh lời khuyên sức khỏe"],
    ["Gửi email", "Amazon SES", "Gửi mã OTP, thông báo đổi email"],
    ["Máy chủ triển khai", "Amazon EC2 (Amazon Linux 2023)", "Chạy máy chủ ứng dụng qua systemd"],
    ["Reverse proxy / HTTPS", "nginx, Let's Encrypt", "Phục vụ bản Web, chứng chỉ HTTPS"],
  ], [4, 6, 7], "Thành phần công nghệ của hệ thống"),
  pIndent("Hệ thống được triển khai trên môi trường thật, truy cập được qua Internet, không phụ thuộc máy cá nhân của người thực hiện. Ứng dụng di động được cài đặt trực tiếp lên thiết bị Android thật để kiểm thử cảm biến bước chân, một tính năng không thể kiểm thử đầy đủ chỉ bằng máy giả lập."),

  h3("3.2.1. Cài đặt và chạy trên máy cá nhân"),
  pIndent("Chuẩn bị môi trường: JDK 21 trở lên, Maven, Flutter SDK, PostgreSQL 14 trở lên, Android Studio (để chạy trên thiết bị/máy giả lập Android)."),
  pIndent("Máy chủ ứng dụng: tạo cơ sở dữ liệu PostgreSQL rỗng tên steptrack; khai báo các biến môi trường gồm chuỗi kết nối cơ sở dữ liệu, khóa ký JWT, thông tin xác thực Amazon SES và khóa API Gemini (GEMINI_API_KEY); chạy lệnh mvn spring-boot:run tại thư mục backend. Máy chủ mặc định lắng nghe tại cổng 8080, đường dẫn gốc /api."),
  pIndent("Ứng dụng di động: chạy flutter pub get để tải phụ thuộc; cấu hình địa chỉ máy chủ trong tệp cấu hình môi trường (env.json); chạy flutter run để cài đặt lên thiết bị hoặc máy giả lập đang kết nối."),

  h3("3.2.2. Triển khai lên môi trường thật"),
  pIndent("Máy chủ ứng dụng được đóng gói thành một tệp jar bằng Maven, sao chép lên máy ảo Amazon EC2 (Amazon Linux 2023) và chạy dưới dạng dịch vụ systemd, tự khởi động lại khi gặp sự cố và khi máy chủ khởi động lại. Cơ sở dữ liệu PostgreSQL chạy trên Amazon RDS, không công khai ra Internet, chỉ cho phép kết nối từ máy chủ ứng dụng. nginx được cấu hình làm reverse proxy phía trước máy chủ ứng dụng và phục vụ tệp tĩnh của bản Web, kèm chứng chỉ HTTPS cấp bởi Let's Encrypt, gia hạn tự động qua một tác vụ định kỳ của hệ điều hành."),
  pIndent("Quy trình cập nhật phiên bản mới: đóng gói lại tệp jar, sao chép lên máy chủ, khởi động lại dịch vụ systemd; đối với bản Web, dựng lại gói tĩnh Flutter Web rồi sao chép vào thư mục nginx phục vụ."),
];

const giaoDien = [
  h2("3.3. Giao diện hệ thống"),
  pIndent("Phần này trình bày mockup giao diện của các màn hình chính theo từng nhóm chức năng. Mockup được dựng dưới dạng khung dây (wireframe) mô tả đúng bố cục và thành phần của từng màn hình thực tế trong ứng dụng."),

  h3("3.3.1. Nhóm màn hình xác thực"),
  ...F("mockup_auth.png", "Mockup màn hình đăng ký, xác thực OTP và đăng nhập"),
  pIndent("Màn hình đăng ký thu thập tên người dùng, email và mật khẩu, kiểm tra hợp lệ ngay trên từng trường khi người dùng rời khỏi ô nhập (ví dụ độ dài mật khẩu, định dạng email) thay vì chỉ báo lỗi sau khi nhấn nút gửi, giúp người dùng sửa ngay lỗi gần nhất thay vì phải quay lại từ đầu. Sau khi đăng ký, ứng dụng chuyển sang màn hình nhập mã OTP gồm sáu ô nhập tương ứng sáu chữ số, tự động chuyển tiêu điểm sang ô kế tiếp sau mỗi lần nhập, kèm đồng hồ đếm ngược 60 giây cho phép gửi lại mã sau khi hết hiệu lực; trong lúc đang gửi yêu cầu xác thực, nút xác nhận chuyển sang trạng thái đang xử lý (vòng xoay tải) để tránh người dùng nhấn lặp lại nhiều lần."),
  pIndent("Màn hình đăng nhập hỗ trợ cả email/mật khẩu lẫn đăng nhập nhanh bằng Google; khi sai thông tin đăng nhập, ứng dụng hiển thị một thông báo lỗi chung ngay dưới nút đăng nhập mà không làm mất dữ liệu đã nhập ở trường email, đúng theo nguyên tắc không phân biệt sai email hay sai mật khẩu đã trình bày tại mục 2.3.3 (UC1.3). Đường dẫn \"Quên mật khẩu?\" dẫn sang màn hình hai bước (nhập email, sau đó nhập mã và mật khẩu mới) cùng kiểu bố cục và cùng cơ chế đếm ngược gửi lại mã với màn hình xác thực OTP, để người dùng không phải học thêm một kiểu tương tác mới."),

  h3("3.3.2. Màn hình Hoạt động hôm nay"),
  ...F("mockup_dashboard.png", "Mockup màn hình Hoạt động hôm nay"),
  pIndent("Màn hình chính hiển thị vòng tròn tiến độ số bước chân hôm nay so với mục tiêu, bốn thẻ chỉ số phụ (phút hoạt động, calo, quãng đường, phần trăm mục tiêu), dải tóm tắt bảy ngày gần nhất cho phép chạm vào để xem lại một ngày cụ thể, và biểu đồ chi tiết theo từng giờ trong ngày. Khi ứng dụng vừa mở và chưa có phản hồi từ máy chủ, các thẻ chỉ số hiển thị khung chờ (skeleton placeholder) thay vì số 0, tránh gây hiểu nhầm rằng người dùng chưa vận động gì trong ngày."),
  pIndent("Nếu người dùng chưa cấp quyền truy cập cảm biến vận động, vòng tròn tiến độ được thay bằng một thẻ yêu cầu cấp quyền kèm nút mở thẳng tới màn hình cài đặt quyền của hệ điều hành; nếu mất kết nối mạng khi đang đồng bộ, ứng dụng vẫn hiển thị số liệu cục bộ đã lưu lần gần nhất kèm một biểu tượng nhỏ báo trạng thái ngoại tuyến, và tự làm mới khi có mạng trở lại mà không cần người dùng thao tác thủ công. Chọn một ngày hơn bảy ngày trước trong biểu đồ theo giờ hiển thị thông báo chỉ khả dụng cho 7 ngày gần nhất (mục 2.3.3, UC3.5) thay vì một biểu đồ trống gây hiểu nhầm là không có dữ liệu."),

  h3("3.3.3. Màn hình Tư vấn sức khỏe bằng AI"),
  ...F("mockup_consultant.png", "Mockup màn hình tư vấn sức khỏe bằng AI"),
  pIndent("Người dùng nhấn nút \"Nhận tư vấn mới\" để nhận một đoạn lời khuyên; trong lúc chờ phản hồi, nút chuyển sang trạng thái đang tải và nội dung lời khuyên trước đó (nếu có) vẫn được giữ nguyên trên màn hình, tránh cảm giác màn hình bị trống trong lúc chờ. Sau khi nhận được lời khuyên, nút bị vô hiệu hóa tạm thời trong 30 giây kèm số đếm ngược hiển thị ngay trên nút, để tuân thủ cơ chế giới hạn tần suất đã trình bày tại mục 2.3.3.4 mà không cần người dùng tự đoán khi nào được gọi lại."),
  pIndent("Khi mô hình trả về lỗi (ví dụ gián đoạn kết nối tới Gemini API), màn hình hiển thị một thẻ lỗi riêng biệt kèm nút \"Thử lại\" thay vì để trống hoặc hiển thị văn bản kỹ thuật khó hiểu, đúng theo luồng ngoại lệ đã đặc tả tại UC4.3."),

  h3("3.3.4. Màn hình Bạn bè và bảng xếp hạng"),
  ...F("mockup_friends.png", "Mockup màn hình bạn bè và bảng xếp hạng", { maxWidthPx: 540 }),
  pIndent("Màn hình bạn bè gồm ba thẻ chuyển đổi: danh sách bạn bè (kèm số bước hôm nay của từng người), lời mời đang chờ (tách riêng hai danh sách lời mời đã gửi và lời mời nhận được), và bảng xếp hạng bước chân theo tuần sắp xếp giảm dần, đánh dấu riêng vị trí của chính người dùng bằng màu nền khác khi cuộn qua một danh sách dài. Khi chưa có bạn bè nào, mỗi thẻ hiển thị một trạng thái rỗng kèm gợi ý hành động cụ thể (ví dụ \"Tìm bạn bè ngay\" dẫn sang tab Khám phá) thay vì chỉ để danh sách trống không rõ nguyên nhân."),

  h3("3.3.5. Màn hình Cài đặt"),
  ...F("mockup_settings.png", "Mockup màn hình cài đặt"),
  pIndent("Màn hình cài đặt gồm thẻ hồ sơ cá nhân có thể mở rộng để chỉnh sửa, khối thiết lập ba mục tiêu vận động, bộ chọn giao diện sáng/tối/theo hệ thống, công tắc bật tắt thông báo đạt mục tiêu, và nút đăng xuất. Mỗi trường trong thẻ hồ sơ chỉ chuyển sang chế độ chỉnh sửa khi được chạm vào trực tiếp, và chỉ gửi đúng trường vừa sửa lên máy chủ khi lưu (mục 2.3, UC2.1), thay vì gửi lại toàn bộ hồ sơ mỗi lần lưu. Nếu người dùng rời màn hình trong khi còn thay đổi chưa lưu, một hộp thoại xác nhận \"Hủy thay đổi?\" xuất hiện trước khi điều hướng, tránh mất dữ liệu đã nhập ngoài ý muốn."),
];

const ketQua = [
  h2("3.4. Kết quả đạt được"),
  pIndent("Sau quá trình nghiên cứu và phát triển, đề tài đã hoàn thiện một ứng dụng theo dõi vận động đa nền tảng đầy đủ, đáp ứng đúng mục tiêu đề ra tại mục 1.2, được tổng hợp theo từng nhóm kết quả dưới đây."),

  h3("3.4.1. Nền tảng ứng dụng và kiến trúc hệ thống"),
  pIndent("Ứng dụng di động Flutter chạy được trên cả Android và Web từ cùng một mã nguồn, theo kiến trúc Presentation - Provider - Service rõ ràng. Máy chủ ứng dụng Spring Boot theo kiến trúc phân tầng Controller - Service - Repository - Entity, xác thực bằng JWT, cơ sở dữ liệu PostgreSQL gồm 7 bảng với ràng buộc toàn vẹn ngay ở tầng cơ sở dữ liệu. Toàn bộ hệ thống đã được triển khai trên hạ tầng Amazon Web Services thực tế (EC2, RDS, SES), truy cập được qua Internet, không phụ thuộc máy cá nhân."),

  h3("3.4.2. Đo đạc và quy đổi chỉ số vận động"),
  pIndent("Số bước chân được đo thời gian thực từ cảm biến phần cứng, có cơ chế mốc tham chiếu dùng chung thiết bị bảo đảm tính đúng đắn khi nhiều tài khoản luân phiên sử dụng cùng một thiết bị. Số bước được quy đổi thành phút hoạt động (thuật toán cửa sổ trượt), lượng calo (kết hợp MET và BMR) và quãng đường ước tính, đều có cơ sở tính toán rõ ràng thay vì một hệ số cố định (mục 2.9)."),

  h3("3.4.3. Tư vấn sức khỏe bằng AI"),
  pIndent("Tính năng tư vấn sức khỏe một lượt bằng mô hình ngôn ngữ lớn Gemini, sinh lời khuyên dựa trên hồ sơ cá nhân và 14 ngày dữ liệu vận động thực tế gần nhất của người dùng."),

  h3("3.4.4. Tính năng xã hội"),
  pIndent("Tính năng xã hội nhẹ gồm kết bạn, bảng xếp hạng và chia sẻ tiến độ, đi kèm mô hình bảo mật giới hạn phạm vi dữ liệu chia sẻ ở mức tối thiểu cần thiết - bạn bè chỉ thấy số bước và phút hoạt động trong ngày, không thấy số đo cơ thể hay các chỉ số suy ra từ số đo cơ thể của người khác."),

  h3("3.4.5. Kiểm thử và triển khai"),
  pIndent("Kết quả kiểm thử tại Chương 4 cho thấy toàn bộ 86 test case trên sáu nhóm chức năng đều đạt kết quả Pass đúng như thiết kế; đối chiếu bằng ma trận truy vết xác nhận toàn bộ 32 use case đã đặc tả tại mục 2.3 đều được hiện thực và kiểm chứng, không có use case nào ở mức Chưa đáp ứng."),

  h3("3.4.6. Minh họa qua giao diện thực tế"),
  pIndent("Mục này trình bày ảnh chụp màn hình thực tế của hệ thống đang hoạt động, minh họa trực quan cho các kết quả đã tổng hợp ở trên."),
];

module.exports = { congNghe, moiTruong, giaoDien, ketQua };
