const H = require("../helpers_latex");
const { h1, table } = H;

const thuatNgu = [
  h1("DANH MỤC THUẬT NGỮ VÀ TỪ VIẾT TẮT"),
  ...table(["Thuật ngữ", "Giải thích"], [
    ["API", "Application Programming Interface - Giao diện lập trình ứng dụng"],
    ["REST", "Representational State Transfer - kiểu kiến trúc API phổ biến dựa trên giao thức HTTP"],
    ["JSON", "JavaScript Object Notation - định dạng dữ liệu dạng văn bản dùng để trao đổi dữ liệu"],
    ["JWT", "JSON Web Token - định dạng token dùng để xác thực và trao đổi thông tin an toàn giữa ứng dụng và máy chủ"],
    ["OTP", "One-Time Password - mật khẩu dùng một lần"],
    ["BCrypt", "Thuật toán băm mật khẩu một chiều có độ trễ tính toán cao, chống dò mật khẩu bằng phương pháp thử toàn bộ"],
    ["ORM", "Object-Relational Mapping - Ánh xạ đối tượng - quan hệ"],
    ["UUID", "Universally Unique Identifier - định danh duy nhất toàn cục"],
    ["MET", "Metabolic Equivalent of Task - đơn vị đo cường độ vận động dựa trên tỉ lệ so với mức tiêu hao năng lượng lúc nghỉ"],
    ["BMR", "Basal Metabolic Rate - năng lượng tiêu hao cơ bản của cơ thể lúc nghỉ ngơi hoàn toàn"],
    ["Checkpoint", "Mốc tham chiếu lưu giá trị cảm biến tại một thời điểm, dùng để tính phần chênh lệch phát sinh về sau"],
    ["Cửa sổ trượt", "Kỹ thuật xét một khoảng thời gian di động gần nhất (thay vì mốc cố định) để quyết định một điều kiện có được thỏa mãn hay không"],
    ["Endpoint", "Điểm cuối API - đường dẫn tiếp nhận yêu cầu HTTP"],
    ["CI/CD", "Continuous Integration / Continuous Deployment - tích hợp và triển khai liên tục"],
    ["AWS", "Amazon Web Services - nền tảng điện toán đám mây của Amazon"],
    ["EC2", "Amazon Elastic Compute Cloud - dịch vụ máy chủ ảo của AWS"],
    ["RDS", "Amazon Relational Database Service - dịch vụ cơ sở dữ liệu quan hệ được quản lý của AWS"],
    ["SES", "Amazon Simple Email Service - dịch vụ gửi email của AWS"],
    ["LLM", "Large Language Model - mô hình ngôn ngữ lớn"],
    ["Use case", "Trường hợp sử dụng"],
  ], [4, 12], null, { chapter: "" }),
];

module.exports = { thuatNgu };
