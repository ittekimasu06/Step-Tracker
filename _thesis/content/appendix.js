const H = require("../helpers");
const { p, pIndent, h1, h2, h3, h4, table } = H;
const T = (hd, rows, w, cap, ch) => table(hd, rows, w, cap, { chapter: ch });

function spec(ch, fields) {
  return T(["Trường", "Nội dung"], fields, [4, 12], null, ch);
}
function ucBlock(id, name, mota, tacNhan, dieuKien, luong, ngoaiLe) {
  return [
    h4(`${id} - ${name}`),
    ...spec("A", [
      ["Mã use case", id], ["Tên use case", name], ["Mô tả", mota], ["Tác nhân", tacNhan],
      ["Điều kiện tiên quyết", dieuKien],
      ["Luồng chính", luong.map((s, i) => `${i + 1}. ${s}`).join("\n")],
      ["Luồng ngoại lệ", ngoaiLe],
    ]),
  ];
}

const A = [
  h1("PHỤ LỤC A. ĐẶC TẢ USE CASE ĐẦY ĐỦ"),
  pIndent("Phụ lục này trình bày đặc tả của toàn bộ use case chưa được trình bày chi tiết tại Chương 2 (các use case UC3.1, UC4.1 và UC5.3 đã đặc tả đầy đủ tại mục 2.3.3)."),

  h3("A.1. Nhóm UC1 - Xác thực và quản lý tài khoản"),
  ...ucBlock("UC1.1", "Đăng ký tài khoản bằng email", "Người dùng tạo tài khoản mới bằng email, mật khẩu và tên người dùng.", "Người dùng",
    "Email chưa được đăng ký trong hệ thống.",
    ["Nhập email, mật khẩu, tên người dùng.", "Hệ thống kiểm tra email và tên người dùng chưa tồn tại.",
     "Băm mật khẩu bằng BCrypt, tạo tài khoản ở trạng thái chưa xác thực.", "Sinh mã OTP 6 chữ số, gửi qua email bằng Amazon SES."],
    "Email hoặc tên người dùng đã tồn tại → báo lỗi, không tạo tài khoản."),
  ...ucBlock("UC1.2", "Xác thực tài khoản bằng mã OTP", "Xác nhận quyền sở hữu email bằng mã OTP để kích hoạt tài khoản.", "Người dùng, Hệ thống",
    "Tài khoản đã được tạo nhưng chưa xác thực; có mã OTP đang hiệu lực.",
    ["Nhập mã OTP.", "Hệ thống kiểm tra mã đúng và còn hiệu lực trong 10 phút.", "Kích hoạt tài khoản, cấp JWT access token."],
    "Mã sai hoặc hết hạn → báo lỗi, cho phép gửi lại mã mới."),
  ...ucBlock("UC1.3", "Đăng nhập bằng email và mật khẩu", "Xác thực để truy cập hệ thống bằng email và mật khẩu đã đăng ký.", "Người dùng",
    "Đã có tài khoản và đã xác thực OTP.",
    ["Nhập email và mật khẩu.", "Hệ thống kiểm tra khớp mật khẩu đã băm.", "Kiểm tra tài khoản đã xác thực email.", "Cấp JWT access token, hiệu lực 24 giờ."],
    "Sai email/mật khẩu → báo lỗi chung, không phân biệt sai ở trường nào để tránh lộ thông tin tài khoản tồn tại."),
  ...ucBlock("UC1.4", "Đăng nhập bằng Google", "Xác thực nhanh bằng tài khoản Google thay vì nhập mật khẩu.", "Người dùng, Hệ thống",
    "Thiết bị đã đăng nhập ít nhất một tài khoản Google.",
    ["Chọn tài khoản Google.", "Ứng dụng nhận token định danh từ Google.", "Máy chủ xác minh token đúng audience của ứng dụng.", "Tạo tài khoản mới nếu chưa có, hoặc đăng nhập tài khoản đã liên kết; cấp JWT."],
    "Token không hợp lệ hoặc sai audience → từ chối xác thực."),
  ...ucBlock("UC1.5", "Đổi địa chỉ email", "Thay đổi email đăng nhập, xác thực bằng mã OTP gửi tới email mới.", "Người dùng, Hệ thống",
    "Đã đăng nhập; email mới chưa được tài khoản khác sử dụng.",
    ["Nhập email mới.", "Hệ thống lưu tạm (pending_email), sinh mã OTP, gửi tới email mới.", "Người dùng nhập mã OTP.", "Cập nhật email chính thức trong một giao dịch duy nhất."],
    "Email mới đã tồn tại → báo lỗi. Mã OTP sai/hết hạn → báo lỗi, email chưa thay đổi."),
  ...ucBlock("UC1.6", "Đăng xuất", "Kết thúc phiên đăng nhập hiện tại trên thiết bị.", "Người dùng",
    "Đã đăng nhập.",
    ["Nhấn \"Đăng xuất\".", "Xóa JWT khỏi bộ nhớ an toàn của thiết bị.", "Điều hướng về màn hình đăng nhập."], "Không có."),
  ...ucBlock("UC1.7", "Xóa tài khoản", "Xóa vĩnh viễn tài khoản và toàn bộ dữ liệu liên quan.", "Người dùng",
    "Đã đăng nhập.",
    ["Xác nhận xóa tài khoản trong Cài đặt.", "Hệ thống xóa dữ liệu bước chân, kết bạn, bài đăng liên quan trước.", "Xóa hồ sơ và tài khoản.", "Vô hiệu JWT hiện tại ngay lập tức."],
    "Không xác nhận lại → hủy thao tác, không xóa gì."),

  h3("A.2. Nhóm UC2 - Hồ sơ cá nhân và cài đặt"),
  ...ucBlock("UC2.1", "Xem và cập nhật hồ sơ cá nhân", "Xem và chỉnh sửa thông tin cá nhân: họ tên, mô tả, tuổi, cân nặng, chiều cao, giới tính.", "Người dùng",
    "Đã đăng nhập.",
    ["Mở màn hình hồ sơ.", "Sửa trường muốn thay đổi.", "Lưu lại, chỉ cập nhật trường đã sửa."],
    "Họ tên dưới 2 ký tự → báo lỗi, không lưu."),
  ...ucBlock("UC2.2", "Chọn ảnh đại diện", "Chọn một ảnh đại diện trong danh sách có sẵn.", "Người dùng", "Đã đăng nhập.",
    ["Mở bộ chọn ảnh đại diện.", "Chọn một ảnh.", "Cập nhật avatarId, hiển thị ngay trên thẻ hồ sơ, danh sách bạn bè và bảng xếp hạng."], "Không có."),
  ...ucBlock("UC2.3", "Thiết lập mục tiêu vận động", "Đặt mục tiêu bước chân, phút hoạt động và lượng calo mỗi ngày.", "Người dùng", "Đã đăng nhập.",
    ["Nhập ba giá trị mục tiêu.", "Lưu vào hồ sơ.", "Vòng tiến độ và thẻ chỉ số trên Dashboard cập nhật theo mục tiêu mới ngay khi quay lại tab, không cần khởi động lại ứng dụng."],
    "Giá trị bằng 0 hoặc âm → báo lỗi."),
  ...ucBlock("UC2.4", "Chọn giao diện sáng - tối - theo hệ thống", "Đổi bảng màu hiển thị toàn ứng dụng.", "Người dùng", "Đã đăng nhập.",
    ["Chọn một trong ba chế độ.", "Lưu lựa chọn cục bộ trên thiết bị.", "Áp dụng ngay cho toàn bộ màn hình."], "Không có."),
  ...ucBlock("UC2.5", "Bật/tắt thông báo đạt mục tiêu", "Cho phép bật hoặc tắt thông báo cục bộ khi đạt mục tiêu trong ngày.", "Người dùng", "Đã đăng nhập.",
    ["Bật/tắt công tắc trong Cài đặt.", "Lưu lựa chọn."], "Không có."),

  h3("A.3. Nhóm UC3 - Theo dõi và phân tích hoạt động"),
  ...ucBlock("UC3.2", "Xem phút hoạt động, calo và quãng đường ước tính", "Hiển thị các chỉ số phụ suy ra từ số bước và hồ sơ cá nhân.", "Người dùng",
    "Đã có dữ liệu bước chân trong ngày.",
    ["Mở màn hình Hoạt động hôm nay.", "Hệ thống tính phút hoạt động theo cửa sổ trượt (mục 5.2).", "Tính lượng calo theo MET kết hợp BMR (mục 5.4).", "Tính quãng đường theo số bước nhân độ dài sải chân suy từ chiều cao."],
    "Hồ sơ thiếu cân nặng/chiều cao → dùng giá trị mặc định hợp lý, không chặn hiển thị."),
  ...ucBlock("UC3.3", "Xem dải tóm tắt 7 ngày gần nhất", "Hiển thị tổng quan 7 ngày gần nhất dưới dạng dải cột.", "Người dùng", "Đã đăng nhập.",
    ["Mở màn hình Hoạt động hôm nay.", "Hệ thống lấy dữ liệu tổng hợp theo ngày của 7 ngày gần nhất.", "Hiển thị dải cột, đánh dấu ngày hôm nay."], "Không có."),
  ...ucBlock("UC3.4", "Chọn ngày bất kỳ để xem lại lịch sử", "Xem lại số liệu một ngày trong quá khứ.", "Người dùng", "Ngày chọn không ở tương lai.",
    ["Chạm vào một cột trong dải 7 ngày hoặc mở lịch chọn ngày.", "Gửi yêu cầu lấy dữ liệu đã lưu của ngày đó.", "Hiển thị số liệu tổng hợp của ngày đã chọn."],
    "Chọn ngày trong tương lai → không cho chọn."),
  ...ucBlock("UC3.5", "Xem biểu đồ chi tiết theo từng giờ", "Hiển thị biểu đồ 24 giờ cho số bước, phút hoạt động và calo.", "Người dùng",
    "Ngày được chọn nằm trong 7 ngày gần nhất (giới hạn lưu trữ dữ liệu theo giờ).",
    ["Mở biểu đồ theo giờ của ngày đang xem.", "Hệ thống lấy dữ liệu 24 giờ đã lưu.", "Vẽ biểu đồ cột theo từng chỉ số."],
    "Ngày quá 7 ngày trước → hiển thị thông báo chỉ khả dụng cho 7 ngày gần nhất thay vì biểu đồ rỗng."),

  h3("A.4. Nhóm UC4 - Tư vấn sức khỏe bằng AI"),
  ...ucBlock("UC4.2", "Xem lời khuyên do AI tạo ra", "Hiển thị đoạn lời khuyên nhận được từ mô hình ngôn ngữ lớn.", "Người dùng", "Đã gọi thành công UC4.1.",
    ["Nhận phản hồi từ máy chủ.", "Hiển thị thành thẻ lời khuyên trên màn hình."], "Không có."),
  ...ucBlock("UC4.3", "Thử lại khi có lỗi", "Gọi lại yêu cầu tư vấn sau khi lần gọi trước thất bại.", "Người dùng", "Lần gọi trước đã kết thúc bằng lỗi (không phải do giới hạn tần suất).",
    ["Nhấn nút thử lại trên thẻ lỗi.", "Gửi lại yêu cầu tư vấn.", "Hiển thị kết quả mới nếu thành công."], "Vẫn lỗi → tiếp tục hiển thị thẻ lỗi, cho thử lại."),

  h3("A.5. Nhóm UC5 - Kết bạn và bảng xếp hạng"),
  ...ucBlock("UC5.1", "Tìm kiếm người dùng theo tên", "Tìm người dùng khác theo tên hiển thị.", "Người dùng", "Đã đăng nhập.",
    ["Nhập từ khóa tìm kiếm.", "Hệ thống trả về danh sách người dùng khớp tên, loại trừ chính mình."], "Không có kết quả khớp → hiển thị thông báo rỗng."),
  ...ucBlock("UC5.2", "Khám phá gợi ý kết bạn", "Hiển thị danh sách gợi ý người dùng chưa là bạn bè.", "Người dùng", "Đã đăng nhập.",
    ["Mở tab Khám phá.", "Hệ thống trả về danh sách người dùng chưa có quan hệ bạn bè với mình."], "Không có."),
  ...ucBlock("UC5.4", "Chấp nhận / từ chối lời mời", "Phản hồi một lời mời kết bạn đang chờ.", "Người dùng", "Có lời mời PENDING gửi đến chính mình.",
    ["Mở danh sách lời mời đến.", "Chọn chấp nhận hoặc từ chối.", "Hệ thống cập nhật trạng thái ACCEPTED hoặc DECLINED, chỉ áp dụng cho lời mời có người nhận đúng là người gọi."],
    "Lời mời không thuộc về người gọi → bị từ chối ở tầng truy vấn, coi như không tồn tại."),
  ...ucBlock("UC5.5", "Thu hồi lời mời đã gửi", "Hủy một lời mời do chính mình gửi, còn đang chờ phản hồi.", "Người dùng", "Lời mời đang ở trạng thái PENDING do chính mình gửi.",
    ["Mở danh sách lời mời đã gửi.", "Chọn thu hồi.", "Xóa bản ghi lời mời."], "Lời mời đã được phản hồi (ACCEPTED/DECLINED) → không cho thu hồi."),
  ...ucBlock("UC5.6", "Hủy kết bạn", "Kết thúc quan hệ bạn bè với một người dùng.", "Người dùng", "Đang là bạn bè.",
    ["Chọn \"Hủy kết bạn\" trên một người bạn.", "Xác nhận.", "Xóa quan hệ bạn bè."], "Không có."),
  ...ucBlock("UC5.7", "Xem danh sách bạn bè", "Hiển thị danh sách bạn bè kèm số bước hôm nay.", "Người dùng", "Đã đăng nhập.",
    ["Mở tab Bạn bè.", "Hệ thống trả về danh sách những người có quan hệ ACCEPTED với mình."], "Chưa có bạn bè nào → hiển thị trạng thái rỗng."),
  ...ucBlock("UC5.8", "Xem bảng xếp hạng bước chân", "Xếp hạng bạn bè theo tổng số bước trong tuần.", "Người dùng", "Đã đăng nhập.",
    ["Mở tab Xếp hạng.", "Hệ thống tổng hợp số bước trong tuần của mình và bạn bè.", "Sắp xếp giảm dần, hiển thị thứ hạng."], "Chưa có bạn bè nào → hiển thị trạng thái rỗng."),

  h3("A.6. Nhóm UC6 - Chia sẻ tiến độ"),
  ...ucBlock("UC6.1", "Đăng bài chia sẻ tiến độ trong ngày", "Chia sẻ số liệu vận động hôm nay lên bảng tin.", "Người dùng", "Đã đăng nhập.",
    ["Chọn \"Chia sẻ tiến độ hôm nay\".", "Hệ thống lấy số liệu bước chân/phút hoạt động/calo và mục tiêu hiện tại.", "Tạo bài đăng mới."], "Không có."),
  ...ucBlock("UC6.2", "Xem bảng tin của bạn bè", "Xem các bài đăng chia sẻ tiến độ của bạn bè.", "Người dùng", "Đã đăng nhập.",
    ["Mở tab Bảng tin.", "Hệ thống trả về bài đăng của riêng những người đã là bạn bè, mới nhất trước, có phân trang."],
    "Cuộn tới cuối danh sách hiện có → tải thêm trang tiếp theo."),
  ...ucBlock("UC6.3", "Thích / bỏ thích bài đăng", "Bày tỏ sự ủng hộ với một bài đăng của bạn bè.", "Người dùng", "Bài đăng đang hiển thị trên bảng tin.",
    ["Nhấn biểu tượng thích.", "Hệ thống ghi nhận lượt thích (ràng buộc duy nhất người dùng - bài đăng).", "Nhấn lại để bỏ thích, xóa lượt thích đã ghi."],
    "Thích một bài đã thích trước đó → không tạo lượt thích trùng."),
];

module.exports = { A };
