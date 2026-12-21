const H = require("../helpers_latex");
const { p, pIndent, h1, h2, h3, bullet, table } = H;
const T = (hd, rows, w, cap) => table(hd, rows, w, cap, { chapter: 5 });

const chuong6 = [
  h1("CHƯƠNG 5. KẾT LUẬN VÀ HƯỚNG PHÁT TRIỂN"),

  h2("5.1. Kết luận"),
  pIndent("Đề tài đã hoàn thiện và triển khai thực tế một hệ thống theo dõi vận động đa nền tảng đáp ứng đúng mục tiêu đề ra tại mục 1.2, với kết quả chi tiết được trình bày tại mục 3.4. Kết quả kiểm thử tại Chương 4 xác nhận toàn bộ 86 test case trên sáu nhóm chức năng đều đạt, và toàn bộ 32 use case đã đặc tả đều được hiện thực và kiểm chứng bằng ma trận truy vết."),

  h2("5.2. Khó khăn và bài học kinh nghiệm"),
  pIndent("Khó khăn lớn nhất là bài toán nhiều tài khoản dùng chung một thiết bị khi theo dõi bằng cảm biến phần cứng dùng chung cho toàn hệ điều hành - một lớp lỗi chỉ bộc lộ khi có ít nhất hai tài khoản luân phiên sử dụng trên cùng một thiết bị thật, nên cần xác định rõ ngay từ khâu thiết kế phần nào là trạng thái dùng chung và phần nào phải cách ly theo tài khoản (mục 2.9.1). Một khó khăn khác là cân bằng độ chính xác và độ phức tạp khi chọn thông số cho thuật toán cửa sổ trượt (mục 2.9.2), chỉ có thể quyết định dứt điểm bằng kiểm thử trực tiếp trên thiết bị thật thay vì suy luận lý thuyết. Bài học chung rút ra là luôn tự đặt câu hỏi \"nếu hai tài khoản/hai thiết bị xảy ra đồng thời thì sao\" trước khi cài đặt mỗi tính năng liên quan tới dữ liệu dùng chung hoặc chia sẻ."),

  h2("5.3. Hạn chế của hệ thống"),
  ...T(["Hạn chế", "Nguyên nhân", "Mức độ ảnh hưởng"], [
    ["Tư vấn AI chỉ một lượt, không hỏi đáp nhiều lượt", "Kiểm soát chi phí gọi mô hình ngôn ngữ lớn (mục 3.1.4)", "Thấp"],
    ["Quãng đường/calo là số liệu ước tính, không đo trực tiếp bằng GPS", "Tránh hao pin và rủi ro riêng tư khi định vị liên tục (mục 2.9.3)", "Trung bình"],
    ["Chưa hỗ trợ xác thực hai yếu tố (2FA)", "Ưu tiên hoàn thiện xác thực một yếu tố trong phạm vi đồ án", "Trung bình"],
    ["Chưa có bản iOS", "Giới hạn thiết bị iOS thật để kiểm thử cảm biến", "Thấp - kiến trúc Flutter đã sẵn sàng mở rộng"],
    ["Đồng bộ chỉ khi có mạng, chưa có hàng đợi đồng bộ bền", "Phạm vi v1 ưu tiên đúng luồng chính (mục 2.4.3)", "Thấp - dữ liệu cục bộ không mất"],
  ], [5, 6, 5], "Hạn chế của hệ thống, nguyên nhân và mức độ ảnh hưởng"),

  h2("5.4. Hướng phát triển"),
  bullet("Xây dựng bản iOS; bổ sung xuất báo cáo PDF và huy hiệu thành tích theo các mốc liên tục đạt mục tiêu."),
  bullet("Kết hợp cảm biến gia tốc kế/khí áp để nhận diện kiểu vận động và số tầng đã leo, cải thiện độ chính xác tính calo."),
  bullet("Mở rộng tư vấn AI: hỏi đáp tiếp theo có giới hạn lượt, tổng hợp xu hướng vận động theo tuần/tháng."),
  bullet("Tăng cường an toàn: giới hạn tần suất đăng nhập/OTP, xác thực hai yếu tố, access token ngắn hạn kết hợp refresh token."),
  bullet("Bổ sung kiểm thử hiệu năng dưới tải, giám sát/cảnh báo tự động, và mở rộng kiểm thử tích hợp tự động hóa (mục 4.1.2)."),
];

module.exports = { chuong6 };
