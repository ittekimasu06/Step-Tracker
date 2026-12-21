const H = require("../helpers_latex");
const { p, pIndent, h1, h2, h3, h4, bullet, numbered, figure, table } = H;
const F = (name, cap) => figure(name, cap, { chapter: 2, maxWidthPx: 520 });
const T = (hd, rows, w, cap) => table(hd, rows, w, cap, { chapter: 2 });

function specTable(fields) {
  const rows = fields.map(([k, v]) => [k, v]);
  return T(["Trường", "Nội dung"], rows, [4, 12]);
}

function ucEntry(id, name, mota, tacNhan, dieuKien, luong, ngoaiLe, seqDiagram) {
  return [
    p(`${id} - ${name}`, { bold: true }),
    ...specTable([
      ["Mã use case", id], ["Tên use case", name], ["Mô tả", mota], ["Tác nhân", tacNhan],
      ["Điều kiện tiên quyết", dieuKien],
      ["Luồng chính", luong.map((s, i) => `${i + 1}. ${s}`).join("\n")],
      ["Luồng ngoại lệ", ngoaiLe],
    ]),
    ...(seqDiagram ? F(seqDiagram[0], seqDiagram[1]) : []),
  ];
}

const s21 = [
  h1("CHƯƠNG 2. PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG"),
  h2("2.1. Khảo sát hiện trạng"),
  h3("2.1.1. Nhu cầu người dùng từ thực tế thị trường"),
  pIndent("Theo khuyến nghị của Tổ chức Y tế Thế giới, người trưởng thành nên duy trì tối thiểu 150 phút hoạt động thể chất cường độ vừa phải mỗi tuần [1]. Đi bộ là hình thức vận động dễ thực hiện nhất, không đòi hỏi thiết bị hay kỹ năng chuyên biệt, và phù hợp với phần lớn lứa tuổi. Sự phổ biến của điện thoại thông minh tích hợp sẵn cảm biến đếm bước (phổ biến nhất là loại cảm biến phần cứng TYPE_STEP_COUNTER trên Android [10]) khiến việc theo dõi vận động hằng ngày trở nên khả thi với chi phí gần như bằng không, không cần mua thêm thiết bị đeo."),
  pIndent("Tuy vậy, khảo sát nhanh các ứng dụng theo dõi sức khỏe phổ biến (Google Fit, Samsung Health, Apple Health) cho thấy một số khoảng trống: các ứng dụng này thường hiển thị số liệu một chiều, ít gắn với lời khuyên hành động cụ thể cho từng ngày; các chỉ số thứ cấp như phút hoạt động hay lượng calo thường tính theo công thức cố định trên mỗi nhà sản xuất, không công khai cách tính và khó tùy biến; và phần lớn không hỗ trợ tốt kịch bản nhiều người dùng chung một thiết bị (ví dụ dùng chung điện thoại trong gia đình hoặc trong môi trường thử nghiệm), một tình huống tuy không phổ biến bằng việc mỗi người có điện thoại riêng, nhưng khi xảy ra lại gây sai lệch dữ liệu nghiêm trọng nếu ứng dụng không xử lý đúng."),
  pIndent("Về khía cạnh động lực duy trì thói quen, nhiều nghiên cứu hành vi sức khỏe chỉ ra yếu tố xã hội - biết bạn bè của mình cũng đang vận động, hoặc so sánh thành tích qua bảng xếp hạng - có tác dụng thúc đẩy duy trì thói quen tốt hơn so với việc chỉ nhìn số liệu một mình. Đây là cơ sở cho việc đưa thêm các tính năng kết bạn, bảng xếp hạng và chia sẻ tiến độ vào phạm vi đề tài, bên cạnh nhóm chức năng theo dõi vận động cốt lõi."),

  h3("2.1.2. Giải pháp hiện có"),
  pIndent("Google Fit và Apple Health đóng vai trò nền tảng tổng hợp dữ liệu sức khỏe từ nhiều nguồn (điện thoại, đồng hồ thông minh, ứng dụng của hãng thứ ba), mạnh về khả năng đồng bộ đa thiết bị nhưng không đưa ra lời khuyên cá nhân hóa theo ngữ cảnh, và không có tính năng xã hội kết bạn/chia sẻ giữa người dùng với nhau."),
  pIndent("Samsung Health đi kèm sẵn trên thiết bị Samsung, tính toán khá đầy đủ các chỉ số phụ (phút hoạt động, calo, quãng đường), nhưng là ứng dụng đóng, không thể tùy biến công thức tính, chỉ chạy trên thiết bị của một hãng, và cũng không có cơ chế tư vấn bằng AI dựa trên lịch sử vận động thực tế của người dùng."),
  pIndent("Các ứng dụng đếm bước độc lập bên thứ ba trên kho ứng dụng (ví dụ nhóm ứng dụng \"Pedometer\", \"Step Counter\") thường đơn giản hóa tối đa: chỉ đếm bước và quy đổi calo bằng một hệ số tuyến tính cố định, không phân biệt cường độ vận động, không có tài khoản người dùng nên không hỗ trợ nhiều thiết bị hay tính năng xã hội."),
  pIndent("Có thể thấy, chưa có giải pháp phổ biến nào kết hợp đồng thời: đo đạc vận động đáng tin cậy kể cả khi nhiều tài khoản dùng chung thiết bị, quy đổi chỉ số phụ theo công thức có cơ sở khoa học thay vì hệ số cố định, lời khuyên sức khỏe sinh bởi AI gắn với dữ liệu thực, và tính năng xã hội nhẹ (kết bạn, bảng xếp hạng, chia sẻ) trên cùng một ứng dụng nhỏ gọn, mã nguồn mở với người thực hiện. Đây là khoảng trống mà đề tài hướng tới lấp đầy ở quy mô một đồ án cá nhân."),

  h3("2.1.3. Tính năng quan trọng cần phát triển"),
  pIndent("Từ khảo sát trên, hệ thống cần đáp ứng các nhóm tính năng sau: xác thực tài khoản an toàn qua mã OTP và hỗ trợ đăng nhập nhanh bằng Google; đo bước chân thời gian thực có cơ chế cách ly đúng giữa các tài khoản dùng chung thiết bị; quy đổi số bước thành phút hoạt động, calo và quãng đường theo công thức có cơ sở; lưu trữ và hiển thị lại lịch sử theo ngày, tuần và theo từng giờ trong ngày; cho phép đặt mục tiêu cá nhân và nhận thông báo khi đạt mục tiêu; sinh lời khuyên sức khỏe một lần từ mô hình ngôn ngữ lớn dựa trên hồ sơ và lịch sử vận động; và tính năng xã hội nhẹ gồm kết bạn, bảng xếp hạng, chia sẻ tiến độ."),
];

const s22 = [
  h2("2.2. Tổng quan chức năng"),
  h3("2.2.1. Phân tích tác nhân"),
  pIndent("Khác với một hệ thống quản trị có nhiều vai trò quản lý, đây là một ứng dụng cá nhân nên chỉ có một tác nhân người dùng duy nhất, không phân cấp vai trò quản trị. Hệ thống xác định hai tác nhân:"),
  bullet("Người dùng: tác nhân chính, thực hiện toàn bộ các thao tác nghiệp vụ - đăng ký, đăng nhập, theo dõi hoạt động, nhận tư vấn, kết bạn và chia sẻ tiến độ."),
  bullet("Hệ thống/AI tư vấn: tác nhân đại diện cho các hành vi tự động không do người dùng trực tiếp thao tác - gửi email xác thực, tính toán chỉ số từ dữ liệu cảm biến, và gọi mô hình ngôn ngữ lớn để sinh lời khuyên."),

  h3("2.2.2. Phân tích yêu cầu chức năng"),
  pIndent("Hệ thống được chia thành sáu nhóm chức năng, trình bày chi tiết tại mục 2.3:"),
  bullet("Nhóm 1 - Xác thực và quản lý tài khoản: đăng ký, xác thực OTP, đăng nhập (email/mật khẩu hoặc Google), đổi email, đăng xuất, xóa tài khoản."),
  bullet("Nhóm 2 - Hồ sơ cá nhân và cài đặt: xem/cập nhật hồ sơ, chọn ảnh đại diện, thiết lập mục tiêu, chọn giao diện sáng/tối/theo hệ thống, bật tắt thông báo."),
  bullet("Nhóm 3 - Theo dõi và phân tích hoạt động: xem số bước hôm nay, phút hoạt động/calo/quãng đường, dải tóm tắt 7 ngày, chọn ngày xem lại lịch sử, biểu đồ theo giờ."),
  bullet("Nhóm 4 - Tư vấn sức khỏe bằng AI: yêu cầu và xem lời khuyên do AI sinh ra, thử lại khi lỗi."),
  bullet("Nhóm 5 - Kết bạn và bảng xếp hạng: tìm kiếm, khám phá gợi ý, gửi/chấp nhận/từ chối/thu hồi lời mời, hủy kết bạn, xem danh sách bạn bè và bảng xếp hạng."),
  bullet("Nhóm 6 - Chia sẻ tiến độ: đăng bài, xem bảng tin, thích/bỏ thích bài đăng."),

  h3("2.2.3. Phân tích yêu cầu phi chức năng"),
  pIndent("Bảo mật (Security): mật khẩu băm bằng BCrypt, không lưu dạng văn bản thuần; xác thực bằng JSON Web Token có hạn sử dụng 24 giờ; tài khoản mới phải xác thực qua mã OTP gửi email trước khi đăng nhập; mọi endpoint truy cập dữ liệu người dùng khác (kết bạn, bảng xếp hạng, bảng tin) đều giới hạn phạm vi truy vấn ngay trong câu lệnh truy vấn cơ sở dữ liệu, không chỉ bằng điều kiện kiểm tra ở tầng ứng dụng."),
  pIndent("Tính đúng đắn dữ liệu (Correctness): số bước chân ghi nhận cho một tài khoản phải phản ánh đúng phần vận động thực của tài khoản đó, không bị cộng dồn nhầm từ tài khoản khác dùng chung thiết bị hoặc từ lần cài đặt lại ứng dụng; ràng buộc duy nhất ở tầng cơ sở dữ liệu (một bản ghi cho mỗi cặp người dùng - ngày, mỗi cặp người dùng - ngày - giờ) để một lần đồng bộ trùng lặp không tạo ra dữ liệu nhân đôi."),
  pIndent("Hiệu năng (Performance): việc đồng bộ bước chân lên máy chủ diễn ra định kỳ (khoảng 30 giây một lần) thay vì theo từng sự kiện bước đơn lẻ, nhằm giảm số lượng yêu cầu mạng; dữ liệu theo giờ chỉ giữ lại trong một cửa sổ 7 ngày gần nhất để giới hạn dung lượng lưu trữ."),
  pIndent("Khả dụng (Availability): ứng dụng vẫn hoạt động được ở chế độ chỉ xem khi mất kết nối mạng tạm thời (dữ liệu cục bộ vẫn hiển thị), và tự đồng bộ lại khi có kết nối trở lại."),
  pIndent("Khả năng mở rộng (Scalability): kiến trúc phân tầng rõ ràng ở cả máy chủ và ứng dụng di động, tham số cấu hình (địa chỉ máy chủ, khóa bí mật) đọc từ biến môi trường/tệp cấu hình thay vì mã cứng, cho phép đổi môi trường triển khai mà không phải sửa mã nguồn."),
];

const uc = [
  h2("2.3. Phân tích Use case"),
  h3("2.3.1. Sơ đồ use case tổng quan"),
  ...F("uc_overview.png", "Sơ đồ use case tổng quan hệ thống"),
  pIndent("Hệ thống gồm một tác nhân chính \"Người dùng\" tương tác với sáu nhóm chức năng (UC1 đến UC6), cùng tác nhân phụ \"Hệ thống/AI tư vấn\" đại diện cho các hành vi tự động liên quan đến nhóm UC1 (gửi email xác thực) và UC4 (gọi mô hình ngôn ngữ lớn)."),

  h3("2.3.2. Các nhóm use case"),
  ...F("uc1_auth.png", "Nhóm UC1 - Xác thực và quản lý tài khoản"),
  ...T(["Mã", "Tên use case"], [
    ["UC1.1", "Đăng ký tài khoản bằng email"], ["UC1.2", "Xác thực tài khoản bằng mã OTP"],
    ["UC1.3", "Đăng nhập bằng email và mật khẩu"], ["UC1.4", "Đăng nhập bằng Google"],
    ["UC1.5", "Đổi địa chỉ email"], ["UC1.6", "Đăng xuất"], ["UC1.7", "Xóa tài khoản"],
    ["UC1.8", "Quên mật khẩu"],
  ], [3, 10], "Nhóm UC1 - Xác thực và quản lý tài khoản"),

  ...F("uc2_profile.png", "Nhóm UC2 - Hồ sơ cá nhân và cài đặt"),
  ...T(["Mã", "Tên use case"], [
    ["UC2.1", "Xem và cập nhật hồ sơ cá nhân"], ["UC2.2", "Chọn ảnh đại diện"],
    ["UC2.3", "Thiết lập mục tiêu bước chân / phút hoạt động / calo"],
    ["UC2.4", "Chọn giao diện sáng - tối - theo hệ thống"], ["UC2.5", "Bật/tắt thông báo đạt mục tiêu"],
  ], [3, 10], "Nhóm UC2 - Hồ sơ cá nhân và cài đặt"),

  ...F("uc3_activity.png", "Nhóm UC3 - Theo dõi và phân tích hoạt động"),
  ...T(["Mã", "Tên use case"], [
    ["UC3.1", "Xem số bước chân hôm nay theo thời gian thực"],
    ["UC3.2", "Xem phút hoạt động, calo và quãng đường ước tính"],
    ["UC3.3", "Xem dải tóm tắt 7 ngày gần nhất"], ["UC3.4", "Chọn ngày bất kỳ để xem lại lịch sử"],
    ["UC3.5", "Xem biểu đồ chi tiết theo từng giờ"],
  ], [3, 10], "Nhóm UC3 - Theo dõi và phân tích hoạt động"),

  ...F("uc4_consultant.png", "Nhóm UC4 - Tư vấn sức khỏe bằng AI"),
  ...T(["Mã", "Tên use case"], [
    ["UC4.1", "Yêu cầu nhận tư vấn sức khỏe"], ["UC4.2", "Xem lời khuyên do AI tạo ra"], ["UC4.3", "Thử lại khi có lỗi"],
  ], [3, 10], "Nhóm UC4 - Tư vấn sức khỏe bằng AI"),

  ...F("uc5_friends.png", "Nhóm UC5 - Kết bạn và bảng xếp hạng"),
  ...T(["Mã", "Tên use case"], [
    ["UC5.1", "Tìm kiếm người dùng theo tên"], ["UC5.2", "Khám phá gợi ý kết bạn"],
    ["UC5.3", "Gửi lời mời kết bạn"], ["UC5.4", "Chấp nhận / từ chối lời mời"],
    ["UC5.5", "Thu hồi lời mời đã gửi"], ["UC5.6", "Hủy kết bạn"],
    ["UC5.7", "Xem danh sách bạn bè"], ["UC5.8", "Xem bảng xếp hạng bước chân"],
  ], [3, 10], "Nhóm UC5 - Kết bạn và bảng xếp hạng"),

  ...F("uc6_share.png", "Nhóm UC6 - Chia sẻ tiến độ"),
  ...T(["Mã", "Tên use case"], [
    ["UC6.1", "Đăng bài chia sẻ tiến độ trong ngày"], ["UC6.2", "Xem bảng tin của bạn bè"],
    ["UC6.3", "Thích / bỏ thích bài đăng"],
  ], [3, 10], "Nhóm UC6 - Chia sẻ tiến độ"),
  ...T(["Nhóm", "Tên nhóm", "Số lượng UC"], [
    ["UC1", "Xác thực và quản lý tài khoản", "8"], ["UC2", "Hồ sơ cá nhân và cài đặt", "5"],
    ["UC3", "Theo dõi và phân tích hoạt động", "5"], ["UC4", "Tư vấn sức khỏe bằng AI", "3"],
    ["UC5", "Kết bạn và bảng xếp hạng", "8"], ["UC6", "Chia sẻ tiến độ", "3"],
    ["Tổng", "", "32"],
  ], [3, 10, 3], "Bảng tổng hợp số lượng use case theo nhóm"),

  h3("2.3.3. Đặc tả Use case"),
  pIndent("Phần này trình bày đặc tả chi tiết của toàn bộ 32 use case, theo đúng thứ tự của từng nhóm UC1-UC6 tại các mục 2.3.3.1-2.3.3.6. Ba use case mang tính đại diện cho mức độ phức tạp nghiệp vụ cao nhất của hệ thống - UC3.1 (đồng bộ bước chân), UC4.1 (tư vấn AI) và UC5.3 (kết bạn hai chiều) - được trình bày kèm thêm biểu đồ tuần tự minh họa tương tác giữa các thành phần, ngay tại vị trí của chúng trong nhóm tương ứng."),

  h4("2.3.3.1. Nhóm UC1 - Xác thực và quản lý tài khoản"),
  ...ucEntry("UC1.1", "Đăng ký tài khoản bằng email", "Người dùng tạo tài khoản mới bằng email, mật khẩu và tên người dùng.", "Người dùng",
    "Email chưa được đăng ký trong hệ thống.",
    ["Nhập email, mật khẩu, tên người dùng.", "Hệ thống kiểm tra email và tên người dùng chưa tồn tại.",
     "Băm mật khẩu bằng BCrypt, tạo tài khoản ở trạng thái chưa xác thực.", "Sinh mã OTP 6 chữ số, gửi qua email bằng Amazon SES."],
    "Email hoặc tên người dùng đã tồn tại → báo lỗi, không tạo tài khoản.",
    ["seq_register.png", "Biểu đồ tuần tự đăng ký tài khoản"]),
  ...ucEntry("UC1.2", "Xác thực tài khoản bằng mã OTP", "Xác nhận quyền sở hữu email bằng mã OTP để kích hoạt tài khoản.", "Người dùng, Hệ thống",
    "Tài khoản đã được tạo nhưng chưa xác thực; có mã OTP đang hiệu lực.",
    ["Nhập mã OTP.", "Hệ thống kiểm tra mã đúng và còn hiệu lực trong 10 phút.", "Kích hoạt tài khoản, cấp JWT access token."],
    "Mã sai hoặc hết hạn → báo lỗi, cho phép gửi lại mã mới.",
    ["seq_verify_otp.png", "Biểu đồ tuần tự xác thực tài khoản bằng mã OTP"]),
  ...ucEntry("UC1.3", "Đăng nhập bằng email và mật khẩu", "Xác thực để truy cập hệ thống bằng email và mật khẩu đã đăng ký.", "Người dùng",
    "Đã có tài khoản và đã xác thực OTP.",
    ["Nhập email và mật khẩu.", "Hệ thống kiểm tra khớp mật khẩu đã băm.", "Kiểm tra tài khoản đã xác thực email.", "Cấp JWT access token, hiệu lực 24 giờ."],
    "Sai email/mật khẩu → báo lỗi chung, không phân biệt sai ở trường nào để tránh lộ thông tin tài khoản tồn tại.",
    ["seq_login.png", "Biểu đồ tuần tự đăng nhập bằng email và mật khẩu"]),
  ...ucEntry("UC1.4", "Đăng nhập bằng Google", "Xác thực nhanh bằng tài khoản Google thay vì nhập mật khẩu.", "Người dùng, Hệ thống",
    "Thiết bị đã đăng nhập ít nhất một tài khoản Google.",
    ["Chọn tài khoản Google.", "Ứng dụng nhận token định danh từ Google.", "Máy chủ xác minh token đúng audience của ứng dụng.", "Tạo tài khoản mới nếu chưa có, hoặc đăng nhập tài khoản đã liên kết; cấp JWT."],
    "Token không hợp lệ hoặc sai audience → từ chối xác thực."),
  ...ucEntry("UC1.5", "Đổi địa chỉ email", "Thay đổi email đăng nhập, xác thực bằng mã OTP gửi tới email mới.", "Người dùng, Hệ thống",
    "Đã đăng nhập; email mới chưa được tài khoản khác sử dụng.",
    ["Nhập email mới.", "Hệ thống lưu tạm (pending_email), sinh mã OTP, gửi tới email mới.", "Người dùng nhập mã OTP.", "Cập nhật email chính thức trong một giao dịch duy nhất."],
    "Email mới đã tồn tại → báo lỗi. Mã OTP sai/hết hạn → báo lỗi, email chưa thay đổi.",
    ["seq_change_email.png", "Biểu đồ tuần tự đổi địa chỉ email"]),
  ...ucEntry("UC1.6", "Đăng xuất", "Kết thúc phiên đăng nhập hiện tại trên thiết bị.", "Người dùng",
    "Đã đăng nhập.",
    ["Nhấn \"Đăng xuất\".", "Xóa JWT khỏi bộ nhớ an toàn của thiết bị.", "Điều hướng về màn hình đăng nhập."], "Không có."),
  ...ucEntry("UC1.7", "Xóa tài khoản", "Xóa vĩnh viễn tài khoản và toàn bộ dữ liệu liên quan.", "Người dùng",
    "Đã đăng nhập.",
    ["Xác nhận xóa tài khoản trong Cài đặt.", "Hệ thống xóa dữ liệu bước chân, kết bạn, bài đăng liên quan trước.", "Xóa hồ sơ và tài khoản.", "Vô hiệu JWT hiện tại ngay lập tức."],
    "Không xác nhận lại → hủy thao tác, không xóa gì."),
  ...ucEntry("UC1.8", "Quên mật khẩu", "Đặt lại mật khẩu khi người dùng không nhớ mật khẩu hiện tại, xác thực bằng mã gửi tới email tài khoản.", "Người dùng, Hệ thống",
    "Chưa đăng nhập; có một tài khoản gắn với email được nhập (không bắt buộc người gọi phải biết trước).",
    ["Nhập email tài khoản tại màn hình Quên mật khẩu.", "Hệ thống kiểm tra tài khoản có tồn tại hay không, nhưng luôn phản hồi cùng một thông báo chung bất kể kết quả.", "Nếu tài khoản tồn tại, sinh mã 6 chữ số, hiệu lực 15 phút, gửi qua email.", "Người dùng nhập mã cùng mật khẩu mới và xác nhận mật khẩu.", "Hệ thống kiểm tra mã đúng, còn hạn và hai mật khẩu khớp nhau, cập nhật mật khẩu mới, cấp JWT."],
    "Mã sai/hết hạn hoặc hai mật khẩu không khớp → báo lỗi, mật khẩu cũ giữ nguyên. Email không thuộc tài khoản nào → không gửi email nhưng vẫn phản hồi thông báo chung như trường hợp thành công, tránh lộ thông tin tài khoản nào đã đăng ký.",
    ["seq_forgot_password.png", "Biểu đồ tuần tự quên mật khẩu"]),

  h4("2.3.3.2. Nhóm UC2 - Hồ sơ cá nhân và cài đặt"),
  ...ucEntry("UC2.1", "Xem và cập nhật hồ sơ cá nhân", "Xem và chỉnh sửa thông tin cá nhân: họ tên, mô tả, tuổi, cân nặng, chiều cao, giới tính.", "Người dùng",
    "Đã đăng nhập.",
    ["Mở màn hình hồ sơ.", "Sửa trường muốn thay đổi.", "Lưu lại, chỉ cập nhật trường đã sửa."],
    "Họ tên dưới 2 ký tự → báo lỗi, không lưu."),
  ...ucEntry("UC2.2", "Chọn ảnh đại diện", "Chọn một ảnh đại diện trong danh sách có sẵn.", "Người dùng", "Đã đăng nhập.",
    ["Mở bộ chọn ảnh đại diện.", "Chọn một ảnh.", "Cập nhật avatarId, hiển thị ngay trên thẻ hồ sơ, danh sách bạn bè và bảng xếp hạng."], "Không có."),
  ...ucEntry("UC2.3", "Thiết lập mục tiêu vận động", "Đặt mục tiêu bước chân, phút hoạt động và lượng calo mỗi ngày.", "Người dùng", "Đã đăng nhập.",
    ["Nhập ba giá trị mục tiêu.", "Lưu vào hồ sơ.", "Vòng tiến độ và thẻ chỉ số trên Dashboard cập nhật theo mục tiêu mới ngay khi quay lại tab, không cần khởi động lại ứng dụng."],
    "Giá trị bằng 0 hoặc âm → báo lỗi."),
  ...ucEntry("UC2.4", "Chọn giao diện sáng - tối - theo hệ thống", "Đổi bảng màu hiển thị toàn ứng dụng.", "Người dùng", "Đã đăng nhập.",
    ["Chọn một trong ba chế độ.", "Lưu lựa chọn cục bộ trên thiết bị.", "Áp dụng ngay cho toàn bộ màn hình."], "Không có."),
  ...ucEntry("UC2.5", "Bật/tắt thông báo đạt mục tiêu", "Cho phép bật hoặc tắt thông báo cục bộ khi đạt mục tiêu trong ngày.", "Người dùng", "Đã đăng nhập.",
    ["Bật/tắt công tắc trong Cài đặt.", "Lưu lựa chọn."], "Không có."),

  h4("2.3.3.3. Nhóm UC3 - Theo dõi và phân tích hoạt động"),
  p("UC3.1 - Xem số bước chân hôm nay theo thời gian thực", { bold: true }),
  ...specTable([
    ["Mã use case", "UC3.1"],
    ["Tên use case", "Xem số bước chân hôm nay theo thời gian thực"],
    ["Mô tả", "Ứng dụng đọc số bước từ cảm biến phần cứng, quy đổi về đúng tài khoản đang đăng nhập và đồng bộ định kỳ lên máy chủ."],
    ["Tác nhân", "Người dùng, Hệ thống"],
    ["Điều kiện tiên quyết", "Người dùng đã đăng nhập và cấp quyền truy cập cảm biến vận động."],
    ["Điều kiện sau", "Số bước hôm nay của đúng tài khoản đang đăng nhập được cập nhật trên máy chủ và hiển thị trên màn hình."],
    ["Luồng chính", "1. Cảm biến phát sinh sự kiện số bước cộng dồn mới.\n2. Ứng dụng đọc mốc tham chiếu (checkpoint) dùng chung toàn thiết bị.\n3. Tính phần chênh lệch (delta) so với checkpoint, cộng vào tổng riêng của tài khoản đang đăng nhập.\n4. Cập nhật checkpoint bằng giá trị cảm biến vừa đọc.\n5. Gửi tổng mới lên máy chủ theo chu kỳ 30 giây (PUT /steps/{date})."],
    ["Luồng ngoại lệ", "Chênh lệch mang giá trị âm (thiết bị vừa khởi động lại, cảm biến reset về 0) → coi giá trị cảm biến hiện tại là mốc tham chiếu mới, không trừ ra số âm."],
  ]),
  ...F("seq_step_sync.png", "Biểu đồ tuần tự đồng bộ số bước chân lên máy chủ"),
  ...ucEntry("UC3.2", "Xem phút hoạt động, calo và quãng đường ước tính", "Hiển thị các chỉ số phụ suy ra từ số bước và hồ sơ cá nhân.", "Người dùng",
    "Đã có dữ liệu bước chân trong ngày.",
    ["Mở màn hình Hoạt động hôm nay.", "Hệ thống tính phút hoạt động theo cửa sổ trượt (mục 2.9.2).", "Tính lượng calo theo MET kết hợp BMR (mục 2.9.3).", "Tính quãng đường theo số bước nhân độ dài sải chân suy từ chiều cao."],
    "Hồ sơ thiếu cân nặng/chiều cao → dùng giá trị mặc định hợp lý, không chặn hiển thị."),
  ...ucEntry("UC3.3", "Xem dải tóm tắt 7 ngày gần nhất", "Hiển thị tổng quan 7 ngày gần nhất dưới dạng dải cột.", "Người dùng", "Đã đăng nhập.",
    ["Mở màn hình Hoạt động hôm nay.", "Hệ thống lấy dữ liệu tổng hợp theo ngày của 7 ngày gần nhất.", "Hiển thị dải cột, đánh dấu ngày hôm nay."], "Không có."),
  ...ucEntry("UC3.4", "Chọn ngày bất kỳ để xem lại lịch sử", "Xem lại số liệu một ngày trong quá khứ.", "Người dùng", "Ngày chọn không ở tương lai.",
    ["Chạm vào một cột trong dải 7 ngày hoặc mở lịch chọn ngày.", "Gửi yêu cầu lấy dữ liệu đã lưu của ngày đó.", "Hiển thị số liệu tổng hợp của ngày đã chọn."],
    "Chọn ngày trong tương lai → không cho chọn."),
  ...ucEntry("UC3.5", "Xem biểu đồ chi tiết theo từng giờ", "Hiển thị biểu đồ 24 giờ cho số bước, phút hoạt động và calo.", "Người dùng",
    "Ngày được chọn nằm trong 7 ngày gần nhất (giới hạn lưu trữ dữ liệu theo giờ).",
    ["Mở biểu đồ theo giờ của ngày đang xem.", "Hệ thống lấy dữ liệu 24 giờ đã lưu.", "Vẽ biểu đồ cột theo từng chỉ số."],
    "Ngày quá 7 ngày trước → hiển thị thông báo chỉ khả dụng cho 7 ngày gần nhất thay vì biểu đồ rỗng."),

  h4("2.3.3.4. Nhóm UC4 - Tư vấn sức khỏe bằng AI"),
  p("UC4.1 - Yêu cầu nhận tư vấn sức khỏe", { bold: true }),
  ...specTable([
    ["Mã use case", "UC4.1"],
    ["Tên use case", "Yêu cầu nhận tư vấn sức khỏe"],
    ["Mô tả", "Người dùng nhấn nút để nhận một lời khuyên sức khỏe sinh bởi mô hình ngôn ngữ lớn, dựa trên hồ sơ và 14 ngày dữ liệu vận động gần nhất."],
    ["Tác nhân", "Người dùng, Hệ thống/AI tư vấn"],
    ["Điều kiện tiên quyết", "Người dùng đã đăng nhập; chưa gọi tính năng này trong vòng 30 giây trước đó."],
    ["Điều kiện sau", "Một đoạn lời khuyên văn bản được hiển thị; không lưu lại lịch sử hội thoại."],
    ["Luồng chính", "1. Người dùng nhấn \"Nhận tư vấn\".\n2. Hệ thống kiểm tra thời gian chờ 30 giây kể từ lần gọi trước.\n3. Lấy hồ sơ và 14 ngày dữ liệu bước chân gần nhất từ cơ sở dữ liệu.\n4. Tổng hợp thành đoạn mô tả ngắn gọn (trường chưa có dữ liệu ghi rõ \"chưa cung cấp\" thay vì bỏ trống).\n5. Gửi yêu cầu sinh lời khuyên đến mô hình Gemini.\n6. Hiển thị lời khuyên nhận được cho người dùng."],
    ["Luồng ngoại lệ", "Gọi lại trong vòng 30 giây → từ chối với mã lỗi 400, kèm thông báo thời gian còn lại, không tính là một lượt gọi tới mô hình. Mô hình trả về lỗi → hiển thị thẻ lỗi kèm nút thử lại."],
  ]),
  ...F("seq_consultant.png", "Biểu đồ tuần tự nhận tư vấn sức khỏe từ AI"),
  ...ucEntry("UC4.2", "Xem lời khuyên do AI tạo ra", "Hiển thị đoạn lời khuyên nhận được từ mô hình ngôn ngữ lớn.", "Người dùng", "Đã gọi thành công UC4.1.",
    ["Nhận phản hồi từ máy chủ.", "Hiển thị thành thẻ lời khuyên trên màn hình."], "Không có."),
  ...ucEntry("UC4.3", "Thử lại khi có lỗi", "Gọi lại yêu cầu tư vấn sau khi lần gọi trước thất bại.", "Người dùng", "Lần gọi trước đã kết thúc bằng lỗi (không phải do giới hạn tần suất).",
    ["Nhấn nút thử lại trên thẻ lỗi.", "Gửi lại yêu cầu tư vấn.", "Hiển thị kết quả mới nếu thành công."], "Vẫn lỗi → tiếp tục hiển thị thẻ lỗi, cho thử lại."),

  h4("2.3.3.5. Nhóm UC5 - Kết bạn và bảng xếp hạng"),
  ...ucEntry("UC5.1", "Tìm kiếm người dùng theo tên", "Tìm người dùng khác theo tên hiển thị.", "Người dùng", "Đã đăng nhập.",
    ["Nhập từ khóa tìm kiếm.", "Hệ thống trả về danh sách người dùng khớp tên, loại trừ chính mình."], "Không có kết quả khớp → hiển thị thông báo rỗng."),
  ...ucEntry("UC5.2", "Khám phá gợi ý kết bạn", "Hiển thị danh sách gợi ý người dùng chưa là bạn bè.", "Người dùng", "Đã đăng nhập.",
    ["Mở tab Khám phá.", "Hệ thống trả về danh sách người dùng chưa có quan hệ bạn bè với mình."], "Không có."),
  p("UC5.3 - Gửi lời mời kết bạn", { bold: true }),
  ...specTable([
    ["Mã use case", "UC5.3"],
    ["Tên use case", "Gửi lời mời kết bạn"],
    ["Mô tả", "Người dùng A gửi lời mời kết bạn đến người dùng B; nếu B đã gửi lời mời cho A trước đó, hệ thống tự động ghép thành bạn bè thay vì tạo hai lời mời song song."],
    ["Tác nhân", "Người dùng"],
    ["Điều kiện tiên quyết", "A và B chưa phải là bạn bè, chưa có lời mời đang chờ theo cùng chiều A → B."],
    ["Điều kiện sau", "Có một bản ghi lời mời ở trạng thái PENDING (từ A đến B) hoặc ACCEPTED (nếu trùng lời mời ngược chiều)."],
    ["Luồng chính", "1. A tìm kiếm và chọn B.\n2. Hệ thống kiểm tra B đã gửi lời mời cho A trước đó hay chưa (chiều ngược lại).\n3a. Nếu có: tự động chuyển lời mời của B sang ACCEPTED, A và B trở thành bạn bè ngay.\n3b. Nếu không: tạo lời mời mới, trạng thái PENDING, từ A đến B, chờ B phản hồi."],
    ["Luồng ngoại lệ", "A và B đã là bạn bè hoặc đã có lời mời PENDING cùng chiều → báo lỗi, không tạo bản ghi trùng (ràng buộc duy nhất trên cặp người gửi - người nhận ở tầng cơ sở dữ liệu)."],
  ]),
  ...F("seq_friend_request.png", "Biểu đồ tuần tự gửi và chấp nhận lời mời kết bạn"),
  ...ucEntry("UC5.4", "Chấp nhận / từ chối lời mời", "Phản hồi một lời mời kết bạn đang chờ.", "Người dùng", "Có lời mời PENDING gửi đến chính mình.",
    ["Mở danh sách lời mời đến.", "Chọn chấp nhận hoặc từ chối.", "Hệ thống cập nhật trạng thái ACCEPTED hoặc DECLINED, chỉ áp dụng cho lời mời có người nhận đúng là người gọi."],
    "Lời mời không thuộc về người gọi → bị từ chối ở tầng truy vấn, coi như không tồn tại."),
  ...ucEntry("UC5.5", "Thu hồi lời mời đã gửi", "Hủy một lời mời do chính mình gửi, còn đang chờ phản hồi.", "Người dùng", "Lời mời đang ở trạng thái PENDING do chính mình gửi.",
    ["Mở danh sách lời mời đã gửi.", "Chọn thu hồi.", "Xóa bản ghi lời mời."], "Lời mời đã được phản hồi (ACCEPTED/DECLINED) → không cho thu hồi."),
  ...ucEntry("UC5.6", "Hủy kết bạn", "Kết thúc quan hệ bạn bè với một người dùng.", "Người dùng", "Đang là bạn bè.",
    ["Chọn \"Hủy kết bạn\" trên một người bạn.", "Xác nhận.", "Xóa quan hệ bạn bè."], "Không có."),
  ...ucEntry("UC5.7", "Xem danh sách bạn bè", "Hiển thị danh sách bạn bè kèm số bước hôm nay.", "Người dùng", "Đã đăng nhập.",
    ["Mở tab Bạn bè.", "Hệ thống trả về danh sách những người có quan hệ ACCEPTED với mình."], "Chưa có bạn bè nào → hiển thị trạng thái rỗng."),
  ...ucEntry("UC5.8", "Xem bảng xếp hạng bước chân", "Xếp hạng bạn bè theo tổng số bước trong tuần.", "Người dùng", "Đã đăng nhập.",
    ["Mở tab Xếp hạng.", "Hệ thống tổng hợp số bước trong tuần của mình và bạn bè.", "Sắp xếp giảm dần, hiển thị thứ hạng."], "Chưa có bạn bè nào → hiển thị trạng thái rỗng."),

  h4("2.3.3.6. Nhóm UC6 - Chia sẻ tiến độ"),
  ...ucEntry("UC6.1", "Đăng bài chia sẻ tiến độ trong ngày", "Chia sẻ số liệu vận động hôm nay lên bảng tin.", "Người dùng", "Đã đăng nhập.",
    ["Chọn \"Chia sẻ tiến độ hôm nay\".", "Hệ thống lấy số liệu bước chân/phút hoạt động/calo và mục tiêu hiện tại.", "Tạo bài đăng mới."], "Không có.",
    ["seq_post_feed.png", "Biểu đồ tuần tự đăng bài chia sẻ tiến độ và thích bài đăng"]),
  ...ucEntry("UC6.2", "Xem bảng tin của bạn bè", "Xem các bài đăng chia sẻ tiến độ của bạn bè.", "Người dùng", "Đã đăng nhập.",
    ["Mở tab Bảng tin.", "Hệ thống trả về bài đăng của riêng những người đã là bạn bè, mới nhất trước, có phân trang."],
    "Cuộn tới cuối danh sách hiện có → tải thêm trang tiếp theo."),
  ...ucEntry("UC6.3", "Thích / bỏ thích bài đăng", "Bày tỏ sự ủng hộ với một bài đăng của bạn bè.", "Người dùng", "Bài đăng đang hiển thị trên bảng tin.",
    ["Nhấn biểu tượng thích.", "Hệ thống ghi nhận lượt thích (ràng buộc duy nhất người dùng - bài đăng).", "Nhấn lại để bỏ thích, xóa lượt thích đã ghi."],
    "Thích một bài đã thích trước đó → không tạo lượt thích trùng."),
];

const quyTrinh = [
  h2("2.4. Quy trình hoạt động"),
  pIndent("Phần này trình bày mười quy trình nghiệp vụ quan trọng nhất của hệ thống bằng biểu đồ hoạt động. Biểu đồ tuần tự minh họa tương tác giữa người dùng, ứng dụng, máy chủ và các thành phần bên ngoài cho từng use case liên quan được trình bày kèm đặc tả chi tiết tại mục 2.3.3."),
  h3("2.4.1. Quy trình 1 - Đăng ký tài khoản và xác thực OTP"),
  ...F("act_register.png", "Biểu đồ hoạt động đăng ký tài khoản và xác thực OTP"),

  h3("2.4.2. Quy trình 2 - Đăng nhập"),
  pIndent("Người dùng có thể đăng nhập bằng email/mật khẩu hoặc bằng tài khoản Google. Với đường dẫn email, hệ thống kiểm tra tài khoản đã xác thực OTP hay chưa trước khi cấp JWT; nếu hồ sơ cá nhân chưa hoàn tất (ví dụ lần đầu đăng nhập bằng Google), ứng dụng chuyển sang màn hình thiết lập hồ sơ thay vì vào thẳng màn hình chính."),
  ...F("act_login.png", "Biểu đồ hoạt động đăng nhập"),

  h3("2.4.3. Quy trình 3 - Đồng bộ bước chân khi nhiều tài khoản dùng chung thiết bị"),
  pIndent("Đây là quy trình trung tâm của toàn hệ thống, giải quyết trực tiếp vấn đề đặt ra tại mục 1.1. Chi tiết thuật toán tại mục 2.9.1."),
  ...F("act_step_tracking.png", "Biểu đồ hoạt động đồng bộ bước chân khi nhiều tài khoản dùng chung thiết bị"),

  h3("2.4.4. Quy trình 4 - Tính phút hoạt động theo cửa sổ trượt"),
  pIndent("Thay vì gộp bước theo từng phút lịch cố định (00-59 giây), hệ thống dùng một cửa sổ trượt 30 giây để quyết định một khoảng thời gian có được tính là \"đang hoạt động\" hay không, tránh bỏ sót các đợt đi bộ ngắt quãng rơi vào ranh giới phút lịch. Chi tiết thuật toán tại mục 2.9.2."),
  ...F("act_active_minutes.png", "Biểu đồ hoạt động tính phút hoạt động theo cửa sổ trượt"),

  h3("2.4.5. Quy trình 5 - Đổi địa chỉ email"),
  ...F("act_change_email.png", "Biểu đồ hoạt động đổi địa chỉ email"),

  h3("2.4.6. Quy trình 6 - Gửi và chấp nhận lời mời kết bạn"),
  pIndent("Đặc tả đầy đủ kèm biểu đồ tuần tự của quy trình này được trình bày tại mục 2.3.3.5 (UC5.3)."),
  ...F("act_friend_request.png", "Biểu đồ hoạt động gửi và chấp nhận lời mời kết bạn"),

  h3("2.4.7. Quy trình 7 - Nhận tư vấn sức khỏe từ AI"),
  pIndent("Đặc tả đầy đủ kèm biểu đồ tuần tự của quy trình này được trình bày tại mục 2.3.3.4 (UC4.1)."),
  ...F("act_consultant.png", "Biểu đồ hoạt động nhận tư vấn sức khỏe từ AI"),

  h3("2.4.8. Quy trình 8 - Đăng bài chia sẻ tiến độ và tương tác"),
  ...F("act_post_create.png", "Biểu đồ hoạt động đăng bài chia sẻ tiến độ"),
  ...F("act_post_like.png", "Biểu đồ hoạt động thích / bỏ thích bài đăng"),

  h3("2.4.9. Quy trình 9 - Thiết lập mục tiêu và thông báo khi đạt mục tiêu"),
  pIndent("Mỗi lần đồng bộ dữ liệu, hệ thống so sánh số liệu hôm nay với mục tiêu người dùng đã lưu trong hồ sơ. Khi một mục tiêu vừa được vượt qua lần đầu trong ngày, ứng dụng hiển thị một thông báo cục bộ chúc mừng và đánh dấu đã thông báo để không lặp lại nhiều lần trong cùng một ngày."),
  ...F("act_goal_setting.png", "Biểu đồ hoạt động thiết lập mục tiêu vận động"),
  ...F("act_goal_notify.png", "Biểu đồ hoạt động thông báo khi đạt mục tiêu"),

  h3("2.4.10. Quy trình 10 - Quên mật khẩu"),
  pIndent("Người dùng quên mật khẩu nhập email tài khoản để yêu cầu đặt lại. Máy chủ luôn trả về cùng một thông báo chung bất kể email đó có thuộc về một tài khoản đã đăng ký hay không, nhằm tránh để lộ qua phản hồi API xem một địa chỉ email cụ thể đã được dùng để đăng ký tài khoản trên hệ thống hay chưa; nếu tài khoản tồn tại, một mã đặt lại mật khẩu 6 chữ số được gửi tới đúng email đó, tái sử dụng cùng cơ chế mã OTP và cùng khoảng thời gian hiệu lực 15 phút với luồng xác thực đăng ký. Người dùng nhập mã cùng mật khẩu mới; sau khi mã được xác nhận đúng, còn hạn và mật khẩu xác nhận khớp nhau, hệ thống cập nhật mật khẩu mới và cấp JWT, đưa người dùng vào thẳng ứng dụng mà không cần đăng nhập lại."),
  ...F("act_forgot_password.png", "Biểu đồ hoạt động quên mật khẩu"),
];

const bieuDoLop = [
  h2("2.5. Biểu đồ lớp"),
  pIndent("Hệ thống được mô hình hóa thành hai nhóm lớp chính ở tầng thực thể/dịch vụ: phân hệ tài khoản và hồ sơ cá nhân, và phân hệ hoạt động - kết bạn - chia sẻ."),
  h3("2.5.1. Phân hệ tài khoản và hồ sơ cá nhân"),
  ...F("class_account.png", "Biểu đồ lớp phân hệ tài khoản và hồ sơ cá nhân"),
  pIndent("Lớp User lưu thông tin đăng nhập và trạng thái xác thực email; lớp UserProfile lưu thông tin cá nhân và mục tiêu vận động, có khóa chính trùng với khóa chính của User (quan hệ một - một), tách riêng để giữ bảng xác thực gọn nhẹ và tách bạch rõ trách nhiệm giữa thông tin đăng nhập và thông tin hồ sơ."),
  h3("2.5.2. Phân hệ hoạt động, kết bạn và chia sẻ"),
  ...F("class_activity.png", "Biểu đồ lớp phân hệ hoạt động, kết bạn và chia sẻ"),
  pIndent("DailySteps lưu tổng hợp theo ngày, HourlySteps lưu chi tiết theo từng giờ trong ngày (chỉ giữ 7 ngày gần nhất); Friendship mô hình hóa quan hệ bạn bè theo một bảng duy nhất có cột trạng thái, tránh phải có hai bảng riêng cho lời mời và cho bạn bè đã xác nhận; Post và PostLike phục vụ tính năng chia sẻ tiến độ."),
];

const kienTruc = [
  h2("2.6. Thiết kế kiến trúc hệ thống"),
  h3("2.6.1. Lựa chọn kiến trúc"),
  pIndent("Hệ thống được thiết kế theo kiến trúc ba lớp (Three-tier Architecture) kết hợp mô hình Monolithic ở phía máy chủ, gồm: ứng dụng di động Flutter là lớp giao diện, máy chủ ứng dụng Spring Boot là lớp xử lý nghiệp vụ, và PostgreSQL là lớp lưu trữ dữ liệu."),
  pIndent("So với kiến trúc Microservices, kiến trúc Monolithic đơn giản hơn đáng kể trong phát triển, kiểm thử và triển khai, phù hợp với quy mô một đồ án cá nhân với một máy chủ ứng dụng duy nhất. Việc chọn Flutter cho phép dùng chung một mã nguồn Dart cho cả Android và Web, tránh phải duy trì hai ứng dụng độc lập cho hai nền tảng - một cân nhắc quan trọng khi nguồn lực phát triển chỉ có một người."),
  h3("2.6.2. Sơ đồ kiến trúc tổng quan"),
  ...F("arch_overview.png", "Sơ đồ kiến trúc tổng quan hệ thống"),
  pIndent("Ứng dụng Flutter (Android và Web) giao tiếp với máy chủ ứng dụng qua giao thức HTTPS theo chuẩn REST, dữ liệu trao đổi dạng JSON. Máy chủ ứng dụng Spring Boot chạy trên Amazon EC2, kết nối tới Amazon RDS PostgreSQL để lưu trữ dữ liệu, tới Amazon SES để gửi email xác thực/mã OTP, tới Google Identity Services để xác thực đăng nhập Google, và tới Gemini API của Google để sinh lời khuyên sức khỏe. Cảm biến bước chân được đọc trực tiếp bởi ứng dụng Android, không đi qua mạng."),
  h3("2.6.3. Kiến trúc phân lớp"),
  ...F("arch_layers.png", "Kiến trúc phân lớp của máy chủ ứng dụng và ứng dụng di động"),
  pIndent("Phía máy chủ, mỗi yêu cầu đi qua bốn tầng: Controller tiếp nhận yêu cầu HTTP và kiểm tra xác thực; Service xử lý toàn bộ quy tắc nghiệp vụ; Repository (Spring Data JPA) thực hiện truy vấn cơ sở dữ liệu; Entity ánh xạ trực tiếp tới các bảng trong PostgreSQL. Phía ứng dụng di động, Presentation (màn hình và widget) sử dụng Provider để đọc trạng thái toàn cục (phiên đăng nhập, giao diện), gọi xuống tầng Service (bao gồm StepTracker quản lý cảm biến) để lấy hoặc đẩy dữ liệu, tầng Service gọi ApiClient (xây dựng trên thư viện Dio) để giao tiếp với máy chủ."),
  h3("2.6.4. Nguyên tắc thiết kế"),
  pIndent("Tách biệt trách nhiệm: mỗi tầng chỉ đảm nhận đúng một trách nhiệm, Controller không chứa logic nghiệp vụ, Repository không quyết định luồng xử lý."),
  pIndent("Giao tiếp một chiều từ trên xuống: Controller gọi Service, Service gọi Repository; không có tầng nào gọi ngược lên tầng trên, tránh phụ thuộc vòng."),
  pIndent("Cấu hình qua biến môi trường: địa chỉ cơ sở dữ liệu, khóa ký JWT, khóa API của Gemini và thông tin gửi email đều đọc từ biến môi trường, không mã cứng trong mã nguồn - cho phép đổi môi trường triển khai (phát triển cục bộ, sản xuất trên AWS) mà không cần sửa mã."),
  pIndent("Khuôn phản hồi thống nhất: mọi phản hồi lỗi từ máy chủ đều theo cùng một cấu trúc, giúp ứng dụng di động xử lý lỗi bằng một cơ chế duy nhất thay vì xử lý riêng cho từng API."),

  h3("2.6.5. Sơ đồ triển khai hệ thống trên hạ tầng AWS"),
  ...F("arch_deploy.png", "Sơ đồ triển khai hệ thống trên hạ tầng AWS"),
  pIndent("Toàn bộ hệ thống chạy trên một thực thể Amazon EC2 duy nhất (Amazon Linux 2023). Máy chủ ứng dụng Spring Boot lắng nghe nội bộ ở cổng 8080 với tiền tố đường dẫn /api, được một tiến trình Nginx cài trên cùng máy đứng trước đóng vai trò reverse proxy: yêu cầu tới https://steptrack.one/api/* được chuyển tiếp nguyên trạng tới localhost:8080/api/*, còn các yêu cầu còn lại được Nginx phục vụ trực tiếp từ thư mục chứa bản dựng Flutter Web tĩnh, có cấu hình chuyển hướng mọi đường dẫn không khớp file tĩnh về index.html để phù hợp với cơ chế định tuyến phía client của go_router."),
  pIndent("Vì ứng dụng Web và API được phục vụ trên cùng một gốc (origin) qua Nginx, trình duyệt không cần cơ chế CORS khi gọi API - một lựa chọn thiết kế giúp đơn giản hóa cấu hình máy chủ. Chứng chỉ TLS cho tên miền steptrack.one do Let's Encrypt cấp qua Certbot, có hẹn giờ gia hạn tự động hai lần mỗi ngày bằng systemd timer. Ứng dụng Android vẫn gọi trực tiếp tới cổng 8080 bằng HTTP như trước, không đi qua Nginx, nên không bị ảnh hưởng bởi việc bổ sung bản Web."),
  pIndent("Cơ sở dữ liệu PostgreSQL chạy trên dịch vụ được quản lý Amazon RDS, tách biệt khỏi thực thể EC2 chạy ứng dụng. Email xác thực và mã OTP được gửi qua Amazon SES. Nhóm bảo mật (security group) của EC2 chỉ mở các cổng cần thiết: 22 (quản trị SSH), 80 và 443 (Nginx/HTTPS cho bản Web), và 8080 (API cho ứng dụng Android gọi trực tiếp)."),
];

const csdl = [
  h2("2.7. Thiết kế cơ sở dữ liệu"),
  h3("2.7.1. Tổng quan thiết kế"),
  pIndent("Cơ sở dữ liệu được xây dựng trên PostgreSQL, gồm 7 bảng, mỗi bảng dùng khóa chính kiểu UUID để tránh lộ thứ tự tạo bản ghi và thuận tiện khi tham chiếu giữa các dịch vụ."),
  h3("2.7.2. Sơ đồ quan hệ thực thể"),
  ...F("er_diagram.png", "Sơ đồ quan hệ thực thể (ER) toàn cơ sở dữ liệu"),
  pIndent("Bảng users là bảng trung tâm, lưu thông tin đăng nhập và trạng thái xác thực email/đổi email. Bảng user_profiles có quan hệ một - một với users, lưu thông tin cá nhân và mục tiêu vận động. Bảng daily_steps và hourly_steps đều tham chiếu users theo quan hệ nhiều - một, với ràng buộc duy nhất lần lượt trên cặp (user_id, step_date) và bộ ba (user_id, step_date, hour_of_day) để một lần đồng bộ lặp lại không tạo dữ liệu trùng. Bảng friendships mô hình hóa quan hệ bạn bè hai chiều bằng một cặp requester_id/addressee_id kèm cột trạng thái. Bảng posts và post_likes phục vụ tính năng chia sẻ tiến độ, với post_likes có ràng buộc duy nhất trên cặp (post_id, user_id) để một người chỉ thích được một bài đăng đúng một lần. Chi tiết từng cột của cả 7 bảng được trình bày tại mục 2.7.3."),

  h3("2.7.3. Chi tiết các bảng dữ liệu"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã người dùng"], ["email", "String (duy nhất)", "Địa chỉ email đăng nhập"],
    ["password_hash", "String", "Mật khẩu đã băm bằng BCrypt"],
    ["email_verified", "Boolean", "Đã xác thực OTP hay chưa"],
    ["verification_code", "String(6)", "Mã OTP hiện hành"],
    ["verification_code_expires_at", "DateTime", "Thời điểm hết hạn mã OTP"],
    ["pending_email", "String", "Email mới đang chờ xác nhận khi đổi email"],
    ["created_at / updated_at", "DateTime", "Thời điểm tạo / cập nhật"],
  ], [4, 4, 8], "Bảng users"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK, FK → users.id)", "Trùng khóa chính với users (quan hệ một-một)"],
    ["username", "String (duy nhất)", "Tên người dùng hiển thị, dùng để tìm kiếm kết bạn"],
    ["full_name", "String", "Họ và tên"], ["description", "String", "Mô tả ngắn cá nhân"],
    ["avatar_id", "String", "Mã ảnh đại diện đã chọn"],
    ["age, weight_kg, height_cm, gender", "Integer / Decimal / String", "Số đo cơ thể phục vụ tính BMR, MET, quãng đường"],
    ["profile_completed", "Boolean", "Đã hoàn tất thiết lập hồ sơ lần đầu hay chưa"],
    ["step_goal, active_minutes_goal, calorie_goal", "Integer", "Ba mục tiêu vận động cá nhân"],
    ["created_at / updated_at", "DateTime", "Thời điểm tạo / cập nhật"],
  ], [4, 4, 8], "Bảng user_profiles"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bản ghi"], ["user_id", "UUID (FK → users.id)", "Chủ sở hữu bản ghi"],
    ["step_date", "Date", "Ngày ghi nhận"], ["step_count", "Integer", "Tổng số bước trong ngày"],
    ["active_minutes", "Integer", "Tổng phút hoạt động trong ngày"],
    ["Ràng buộc", "UNIQUE (user_id, step_date)", "Một bản ghi duy nhất cho mỗi người dùng - mỗi ngày"],
  ], [4, 4, 8], "Bảng daily_steps"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bản ghi"], ["user_id", "UUID (FK → users.id)", "Chủ sở hữu bản ghi"],
    ["step_date, hour_of_day", "Date, Integer (0-23)", "Ngày và giờ trong ngày"],
    ["step_count, active_minutes", "Integer", "Số bước và phút hoạt động trong đúng khung giờ đó"],
    ["Ràng buộc", "UNIQUE (user_id, step_date, hour_of_day)", "Một bản ghi duy nhất cho mỗi người dùng - ngày - giờ"],
  ], [4, 4, 8], "Bảng hourly_steps (chỉ lưu 7 ngày gần nhất, tự động dọn định kỳ)"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bản ghi"],
    ["requester_id, addressee_id", "UUID (FK → users.id)", "Người gửi và người nhận lời mời"],
    ["status", "Enum: PENDING/ACCEPTED/DECLINED", "Trạng thái quan hệ"],
    ["Ràng buộc", "UNIQUE (requester_id, addressee_id)", "Một cặp gửi - nhận chỉ có đúng một bản ghi theo chiều đó"],
  ], [4, 4, 8], "Bảng friendships"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bài đăng"], ["user_id", "UUID (FK → users.id)", "Tác giả bài đăng"],
    ["post_date", "Date", "Ngày chia sẻ"],
    ["step_count, step_goal", "Integer", "Số bước và mục tiêu bước chân tại thời điểm đăng"],
    ["active_minutes, active_minutes_goal", "Integer", "Phút hoạt động và mục tiêu tương ứng"],
    ["calorie_count, calorie_goal", "Integer", "Lượng calo và mục tiêu tương ứng"],
    ["created_at", "DateTime", "Thời điểm đăng"],
  ], [4, 4, 8], "Bảng posts"),
  ...T(["Tên cột", "Kiểu dữ liệu", "Mô tả"], [
    ["id", "UUID (PK)", "Mã bản ghi"], ["post_id", "UUID (FK → posts.id)", "Bài đăng được thích"],
    ["user_id", "UUID (FK → users.id)", "Người thích"],
    ["Ràng buộc", "UNIQUE (post_id, user_id)", "Một người chỉ thích một bài đăng đúng một lần"],
  ], [4, 4, 8], "Bảng post_likes"),
];

const baoMat = [
  h2("2.8. Thiết kế bảo mật hệ thống"),
  h3("2.8.1. Xác thực người dùng"),
  pIndent("Mật khẩu được băm bằng thuật toán BCrypt trước khi lưu xuống cơ sở dữ liệu - đây là hàm băm một chiều có độ trễ tính toán cấu hình được, giúp chống dò mật khẩu bằng phương pháp thử toàn bộ (brute-force) hiệu quả hơn các hàm băm nhanh như SHA-256 thông thường. Sau khi đăng nhập thành công, hệ thống cấp một JSON Web Token (JWT) có hạn sử dụng 24 giờ, ký bằng khóa bí mật đọc từ biến môi trường; token mang theo mã định danh người dùng và được kiểm tra chữ ký ở mỗi yêu cầu bảo vệ, không cần tra cứu phiên đăng nhập trong cơ sở dữ liệu (thiết kế không trạng thái)."),
  pIndent("Tài khoản mới đăng ký ở trạng thái chưa xác thực và không đăng nhập được cho tới khi xác thực đúng mã OTP gồm sáu chữ số gửi qua email, có hiệu lực mười phút. Đăng nhập bằng Google xác thực token do Google cấp thông qua thư viện xác minh chính thức, kiểm tra đúng audience (mã định danh ứng dụng) trước khi tin cậy."),
  h3("2.8.2. Phân quyền truy cập dữ liệu"),
  pIndent("Vì đây là ứng dụng không phân vai trò quản trị, điểm mấu chốt về phân quyền nằm ở việc bảo đảm một người dùng chỉ truy cập được đúng dữ liệu của mình hoặc dữ liệu đã được chia sẻ hợp lệ (bạn bè). Mọi endpoint đọc hoặc ghi dữ liệu cá nhân (hồ sơ, bước chân, mục tiêu) đều lấy mã định danh người dùng trực tiếp từ JWT đã xác thực của yêu cầu, không nhận từ tham số do phía gọi cung cấp - loại bỏ khả năng một người dùng tự ý truyền mã định danh của người khác để đọc dữ liệu không thuộc về mình."),
  pIndent("Đối với tính năng kết bạn và bảng xếp hạng - nơi dữ liệu của người dùng khác lần đầu tiên được truy cập - phạm vi truy vấn được giới hạn ngay trong câu lệnh truy vấn cơ sở dữ liệu: ví dụ việc chấp nhận hay từ chối lời mời chỉ tác động tới bản ghi có đúng người nhận là chính người gọi, nên một lời mời thuộc về người khác không thể bị thao tác nhầm; danh sách bạn bè chỉ truy vấn những bản ghi đã ở trạng thái đã chấp nhận và có một trong hai vế là chính người gọi."),
  pIndent("Dữ liệu chia sẻ với bạn bè được giới hạn ở mức tối thiểu cần thiết: bạn bè chỉ thấy được số bước và phút hoạt động của ngày hôm nay, không thấy được các chỉ số nhạy cảm hơn như cân nặng, chiều cao hay tuổi, và không thấy được lượng calo/quãng đường của người khác (các chỉ số này được tính ở phía ứng dụng của chính người dùng đó từ số đo cơ thể riêng, không phù hợp để hiển thị chéo sang tài khoản khác)."),
  h3("2.8.3. Bảo vệ dữ liệu đầu vào"),
  pIndent("Toàn bộ dữ liệu từ phía người dùng được kiểm tra ở tầng máy chủ bằng cơ chế kiểm tra ràng buộc dữ liệu của Spring (Bean Validation), không chỉ dựa vào kiểm tra phía ứng dụng di động. Toàn bộ thao tác cơ sở dữ liệu đi qua Spring Data JPA với tham số hóa câu lệnh, không có chỗ nào nối chuỗi trực tiếp để dựng câu truy vấn, nhờ đó loại bỏ khả năng chèn câu lệnh truy vấn (SQL Injection)."),
  h3("2.8.4. Bảo mật đường truyền và quản lý khóa bí mật"),
  pIndent("Toàn bộ lưu lượng giữa ứng dụng và máy chủ được truyền qua giao thức HTTPS. Các khóa bí mật - khóa ký JWT, khóa API của Gemini, thông tin xác thực gửi email qua Amazon SES - đều đọc từ biến môi trường trên máy chủ, không nằm trong mã nguồn và không được đưa lên kho lưu trữ mã nguồn công khai."),
];

const thuatToan = [
  h2("2.9. Xây dựng công thức và thuật toán"),
  h3("2.9.1. Đồng bộ số bước khi nhiều tài khoản dùng chung thiết bị"),
  pIndent("Cảm biến đếm bước phần cứng phổ biến trên Android (TYPE_STEP_COUNTER [10]) trả về một giá trị cộng dồn duy nhất kể từ lần khởi động hệ điều hành gần nhất, không có khái niệm tài khoản - nếu chỉ đơn giản lấy giá trị cảm biến hiện tại trừ đi một mốc đã lưu riêng cho từng tài khoản, thì khi hai tài khoản luân phiên sử dụng cùng một thiết bị, tài khoản đăng nhập sau sẽ vô tình cộng luôn cả phần bước mà tài khoản trước đó đã đi, vì cảm biến vẫn tiếp tục tăng trong lúc tài khoản kia đang hoạt động. Hệ thống tách trạng thái theo dõi thành hai phần riêng biệt: một mốc tham chiếu (checkpoint) dùng chung cho toàn thiết bị, lưu giá trị cảm biến tại thời điểm gần nhất có bất kỳ tài khoản nào xử lý một sự kiện bước; và một tổng số bước riêng cho từng tài khoản, chỉ tăng thêm đúng phần chênh lệch phát sinh trong khoảng thời gian tài khoản đó đang là tài khoản đăng nhập."),
  pIndent("Mỗi khi xử lý một sự kiện bước, ứng dụng tính chênh lệch (delta) giữa giá trị cảm biến hiện tại và checkpoint, cộng delta vào tổng riêng của tài khoản đang đăng nhập, rồi cập nhật checkpoint bằng chính giá trị cảm biến vừa đọc - bất kể tài khoản nào đang hoạt động. Nhờ cách tách này, khi tài khoản B đăng nhập sau tài khoản A trên cùng thiết bị, checkpoint đã được A di chuyển tới đúng vị trí cảm biến tại thời điểm A dừng sử dụng; lần đọc đầu tiên của B sẽ cho ra delta bằng không (hoặc rất nhỏ nếu có độ trễ), không cộng nhầm phần A đã đi. Trường hợp thiết bị khởi động lại khiến cảm biến reset về 0 - lúc đó hiệu giữa cảm biến mới và checkpoint cũ sẽ ra một số âm - được phát hiện riêng và xử lý bằng cách coi giá trị cảm biến hiện tại là một mốc tham chiếu mới, thay vì trừ ra một delta âm vô nghĩa."),

  h3("2.9.2. Thuật toán tính phút hoạt động và phân bổ bước chân theo giờ"),
  pIndent("Phút hoạt động được tính bằng một cửa sổ trượt 30 giây thay vì gộp số bước theo từng phút lịch cố định (00-59 giây) - cách gộp theo phút lịch cố định có nhược điểm là một đợt đi bộ liên tục nhưng rơi đúng vào ranh giới giữa hai phút lịch sẽ bị tách thành hai phần, mỗi phần có thể không đạt ngưỡng dù gộp lại là một đợt vận động hoàn toàn liên tục. Mỗi sự kiện bước được chấp nhận được thêm vào một danh sách mẫu gần nhất (thời điểm, số bước), các mẫu cũ hơn 30 giây so với hiện tại bị loại khỏi danh sách; khi tổng số bước trong cửa sổ đạt ngưỡng tối thiểu, thời gian thực đã trôi qua kể từ mẫu liền trước được cộng vào một bộ đếm dồn, giới hạn không vượt quá độ rộng cửa sổ để một khoảng dừng dài không bị tính oan là đang hoạt động; mỗi khi bộ đếm dồn vượt mốc 60.000 mili-giây, một phút hoạt động được ghi nhận, phần dư được giữ lại cho vòng tính tiếp theo."),
  ...F("sliding_window_concept.png", "So sánh gộp theo phút lịch cố định và cửa sổ trượt 30 giây", { maxWidthPx: 520 }),
  pIndent("Biểu đồ chi tiết theo giờ (mục 2.3, UC3.5) đòi hỏi biết chính xác bước chân phát sinh trong từng khung giờ; khi ứng dụng bị đóng hoặc chuyển xuống nền một khoảng thời gian, cảm biến vẫn tiếp tục đếm nhưng ứng dụng chỉ nhận lại được một giá trị chênh lệch (delta) gộp lớn tại thời điểm mở lại. Hệ thống lưu thêm thời điểm của lần ghi nhận checkpoint gần nhất bên cạnh bản thân giá trị checkpoint, rồi chia delta theo tỉ lệ thời gian giao nhau giữa khoảng [thời điểm checkpoint cũ, thời điểm hiện tại] với từng khung giờ mà khoảng đó đi qua, cộng phần tương ứng vào đúng giờ đó. Phép chia tỉ lệ chỉ áp dụng khi khoảng trống không vượt quá hai giờ, để tránh tạo ra một dải \"hoạt động đều\" giả tạo khi khoảng trống quá dài; vượt quá mức này, toàn bộ delta được ghi nhận vào giờ nhận được thay vì trải đều một cách thiếu căn cứ."),
  ...F("seq_hourly_split.png", "Biểu đồ tuần tự phân bổ bước chân theo giờ khi có khoảng trống"),

  h3("2.9.3. Công thức ước tính lượng calo tiêu hao"),
  pIndent("Lượng calo tiêu hao trong ngày được tính bằng tổng của hai phần. Năng lượng tiêu hao cơ bản (BMR - Basal Metabolic Rate) tính theo công thức Mifflin-St Jeor [5] dựa trên tuổi, cân nặng, chiều cao và giới tính của hồ sơ người dùng, nhân với tỉ lệ thời gian đã trôi qua trong ngày - một ngày đã qua tính đủ 24 giờ, ngày hôm nay chỉ tính tới thời điểm hiện tại. Năng lượng tiêu hao do vận động được suy ra từ tốc độ đi bộ gần đúng theo nhịp bước thực tế (số bước chia cho số phút hoạt động đã tính tại mục 2.9.2, không dùng định vị GPS vì lý do pin và quyền riêng tư), quy đổi sang chỉ số MET (Metabolic Equivalent of Task) theo một bảng tra tốc độ [6], rồi áp dụng công thức calo = MET × cân nặng × thời gian. Việc tính theo từng giờ rồi cộng lại, thay vì tính một lần trên tổng số bước và tổng phút hoạt động cả ngày, giúp tránh trường hợp một đợt đi bộ nhanh ngắn bị pha loãng bởi hàng nghìn bước rời rạc không liên quan trong ngày khi suy ra tốc độ."),
];

module.exports = { s21, s22, uc, quyTrinh, bieuDoLop, kienTruc, csdl, baoMat, thuatToan };
