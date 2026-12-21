const H = require("../helpers");
const { p, pIndent, h1, h2, h3, bullet } = H;

const chuong6 = [
  h1("CHƯƠNG 6. KẾT LUẬN VÀ HƯỚNG PHÁT TRIỂN"),
  h2("6.1. Kết luận"),
  h3("6.1.1. Kết quả đạt được"),
  pIndent("Sau quá trình nghiên cứu và phát triển, đề tài đã hoàn thiện một ứng dụng theo dõi vận động đa nền tảng đầy đủ, gồm:"),
  bullet("Ứng dụng di động Flutter chạy được trên cả Android và Web từ cùng một mã nguồn, theo kiến trúc Presentation - Provider - Service rõ ràng."),
  bullet("Máy chủ ứng dụng Spring Boot theo kiến trúc phân tầng Controller - Service - Repository - Entity, xác thực bằng JWT, cơ sở dữ liệu PostgreSQL gồm 7 bảng với ràng buộc toàn vẹn ở tầng cơ sở dữ liệu."),
  bullet("Đo bước chân thời gian thực từ cảm biến phần cứng, có cơ chế mốc tham chiếu dùng chung thiết bị bảo đảm tính đúng đắn khi nhiều tài khoản luân phiên sử dụng (Chương 5)."),
  bullet("Quy đổi số bước thành phút hoạt động (cửa sổ trượt), lượng calo (MET kết hợp BMR) và quãng đường ước tính, có cơ sở tính toán rõ ràng thay vì hệ số cố định."),
  bullet("Tính năng tư vấn sức khỏe một lượt bằng mô hình ngôn ngữ lớn Claude Haiku, dựa trên hồ sơ và 14 ngày dữ liệu vận động thực tế."),
  bullet("Tính năng xã hội nhẹ: kết bạn, bảng xếp hạng, chia sẻ tiến độ, với mô hình bảo mật giới hạn phạm vi dữ liệu chia sẻ ở mức tối thiểu cần thiết."),
  bullet("Hệ thống đã được triển khai trên hạ tầng Amazon Web Services thực tế (EC2, RDS, SES), truy cập được qua Internet, không phụ thuộc máy cá nhân."),
  pIndent("Kết quả kiểm thử tại Chương 4 cho thấy 80 test case trên sáu nhóm chức năng đều đạt kết quả đúng như thiết kế, đối chiếu bằng ma trận truy vết xác nhận toàn bộ 31 use case đã đặc tả đều được hiện thực và kiểm chứng."),

  h3("6.1.2. Những khó khăn và bài học kinh nghiệm"),
  pIndent("Khó khăn lớn nhất về mặt kỹ thuật là bài toán nhiều tài khoản dùng chung một thiết bị khi theo dõi bằng cảm biến phần cứng dùng chung cho toàn hệ điều hành - một lớp lỗi khó phát hiện nếu chỉ kiểm thử với một tài khoản duy nhất, vì chỉ bộc lộ khi có ít nhất hai tài khoản luân phiên sử dụng trên cùng một thiết bị thật. Bài học rút ra là với bất kỳ dữ liệu nào bắt nguồn từ một nguồn tài nguyên dùng chung ở cấp thiết bị (cảm biến, bộ nhớ cục bộ không gắn với tài khoản), cần xác định rõ ngay từ khâu thiết kế phần nào thuộc về trạng thái dùng chung và phần nào phải cách ly theo tài khoản, thay vì giả định mặc định mỗi thiết bị chỉ có một người dùng."),
  pIndent("Một khó khăn khác là cân bằng giữa độ chính xác và độ phức tạp khi thiết kế thuật toán tính phút hoạt động: ngưỡng cửa sổ trượt quá ngắn khiến dữ liệu dễ bị gián đoạn bởi độ trễ giao sự kiện tự nhiên của cảm biến, quá dài lại làm chậm thời điểm ghi nhận hoạt động đầu tiên trong một đợt đi bộ. Việc lựa chọn thông số cuối cùng cần được kiểm thử trực tiếp trên thiết bị thật với các kịch bản đi bộ thực tế, không thể chỉ suy luận trên lý thuyết."),
  pIndent("Về quy trình, việc tự đặt câu hỏi \"nếu hai tài khoản/hai thiết bị xảy ra đồng thời thì sao\" trước khi cài đặt mỗi tính năng liên quan tới dữ liệu dùng chung hoặc chia sẻ (kết bạn, đồng bộ cảm biến) giúp phát hiện sớm một số lỗ hổng logic mà việc kiểm thử tuần tự đơn giản dễ bỏ sót."),

  h3("6.1.3. Hạn chế của hệ thống"),
  pIndent("Bên cạnh những kết quả đạt được, hệ thống còn một số hạn chế: tính năng tư vấn AI chỉ sinh một lượt lời khuyên, không có khả năng hỏi đáp nhiều lượt hay ghi nhớ ngữ cảnh giữa các lần hỏi; quãng đường và lượng calo được ước tính từ số bước và số đo cơ thể chứ không đo trực tiếp bằng GPS nên có sai số nhất định so với thực tế; hệ thống chưa hỗ trợ xác thực hai yếu tố; và ứng dụng iOS chưa được xây dựng và kiểm thử trong phạm vi đồ án này do giới hạn về thiết bị thử nghiệm."),

  h2("6.2. Hướng phát triển"),
  pIndent("Hoàn thiện và mở rộng các chức năng hiện tại: xây dựng và kiểm thử bản iOS từ cùng mã nguồn Flutter sẵn có; bổ sung xuất báo cáo vận động theo tuần/tháng ra tệp PDF; thêm huy hiệu thành tích (badge) để tăng thêm động lực duy trì thói quen vận động ngoài bảng xếp hạng hiện có."),
  pIndent("Tăng cường độ chính xác đo đạc: kết hợp thêm cảm biến gia tốc kế để nhận diện kiểu vận động (đi bộ, chạy, leo cầu thang) thay vì chỉ dựa vào một luồng cảm biến đếm bước duy nhất, qua đó cải thiện độ chính xác ước tính calo cho các kiểu vận động khác đi bộ thường."),
  pIndent("Mở rộng tính năng AI tư vấn: cho phép người dùng đặt câu hỏi tiếp theo về lời khuyên vừa nhận (giới hạn số lượt để kiểm soát chi phí), hoặc tổng hợp xu hướng vận động theo tuần/tháng kèm nhận xét thay vì chỉ dựa trên 14 ngày gần nhất."),
  pIndent("Tăng cường an toàn hệ thống: bổ sung giới hạn tần suất (rate limiting) cho các endpoint xác thực nhằm chống dò mật khẩu bằng thử liên tục; bổ sung xác thực hai yếu tố cho tài khoản; chuyển sang cơ chế refresh token thay vì một JWT có hạn cố định 24 giờ, giúp thu hồi phiên đăng nhập sớm hơn khi cần."),
  pIndent("Kiểm thử và vận hành: bổ sung kiểm thử hiệu năng dưới tải để đánh giá khả năng chịu tải khi số lượng người dùng tăng lên; bổ sung công cụ giám sát và cảnh báo tự động khi máy chủ gặp sự cố, thay vì phát hiện thụ động qua phản ánh của người dùng."),
];

module.exports = { chuong6 };
