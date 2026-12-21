const H = require("../helpers");
const { p, pIndent, h1, h1Plain, h2, center, pageBreak, table, run, Paragraph, TextRun, AlignmentType, CM } = H;

const STUDENT = "Nguyễn Đức Doanh";
const MSSV = "22010425";
const LOP = "K16-CNTTVJ2";
const NGANH = "Công nghệ thông tin Việt – Nhật";
const KHOA = "K16";
const GVHD = "[Họ và tên giảng viên hướng dẫn]";
const TITLE_1 = "XÂY DỰNG ỨNG DỤNG MOBILE ĐA NỀN TẢNG THEO DÕI VÀ PHÂN TÍCH";
const TITLE_2 = "QUÃNG ĐƯỜNG ĐI BỘ TÍCH HỢP AI TƯ VẤN SỨC KHỎE";

function coverPage(isPhu) {
  return [
    center("BỘ GIÁO DỤC VÀ ĐÀO TẠO", { size: 24, spacingAfter: 0 }),
    center("ĐẠI HỌC PHENIKAA", { size: 24, spacingAfter: 900 }),
    center("ĐỒ ÁN TỐT NGHIỆP", { bold: true, size: 40, spacingAfter: 500 }),
    center(TITLE_1, { bold: true, size: 32, spacingAfter: 0 }),
    center(TITLE_2, { bold: true, size: 32, spacingAfter: 900 }),
    p([run("Sinh viên: ", { bold: true }), run(STUDENT)], { align: AlignmentType.LEFT, indent: { left: CM(2.5) }, spacingAfter: 120 }),
    p([run("Mã số sinh viên: ", { bold: true }), run(MSSV), run("                              Khóa: " + KHOA, { bold: true })],
      { align: AlignmentType.LEFT, indent: { left: CM(2.5) }, spacingAfter: 120 }),
    p([run("Ngành: ", { bold: true }), run(NGANH), run("          Hệ: Đại học chính quy", { bold: true })],
      { align: AlignmentType.LEFT, indent: { left: CM(2.5) }, spacingAfter: 120 }),
    p([run("Giảng viên hướng dẫn: ", { bold: true }), run(GVHD)], { align: AlignmentType.LEFT, indent: { left: CM(2.5) }, spacingAfter: 2000 }),
    center("Hà Nội - Năm 2026", { size: 24 }),
  ];
}

const camDoan = [
  h1Plain("LỜI CAM ĐOAN"),
  p(`Tên tôi là: ${STUDENT}`, { indent: false, align: AlignmentType.LEFT }),
  p(`Mã sinh viên: ${MSSV}                           Lớp: ${LOP}`, { align: AlignmentType.LEFT }),
  p(`Ngành: ${NGANH}`, { align: AlignmentType.LEFT }),
  p(`Tôi đã thực hiện đồ án tốt nghiệp với đề tài: Xây dựng ứng dụng mobile đa nền tảng theo dõi và phân tích quãng đường đi bộ tích hợp AI tư vấn sức khỏe.`,
    { align: AlignmentType.LEFT }),
  pIndent("Tôi xin cam đoan đây là đề tài nghiên cứu của riêng tôi và được sự hướng dẫn của " + GVHD + "."),
  pIndent("Các nội dung, kết quả và mã nguồn trong đồ án là trung thực và chưa từng được công bố trong bất kỳ công trình nào khác. Những tài liệu tham khảo được sử dụng trong báo cáo đều đã được trích dẫn rõ ràng theo đúng quy định. Nếu có bất kỳ sai phạm nào liên quan đến tính trung thực của nội dung báo cáo, tôi xin hoàn toàn chịu trách nhiệm."),
  p("Hà Nội, ngày      tháng      năm 2026", { align: AlignmentType.RIGHT, italic: true, spacingBefore: 300 }),
  new Paragraph({
    spacing: { before: 400 },
    tabStops: [{ type: "center", position: CM(16) }],
    children: [new TextRun({ text: "GIẢNG VIÊN HƯỚNG DẪN", bold: true, font: H.FONT, size: 26 }),
      new TextRun({ text: "\t", font: H.FONT }),
      new TextRun({ text: "SINH VIÊN", bold: true, font: H.FONT, size: 26 })],
  }),
  new Paragraph({
    spacing: { before: 0 },
    tabStops: [{ type: "center", position: CM(16) }],
    children: [new TextRun({ text: "(Ký, ghi rõ họ tên)", italics: true, font: H.FONT, size: 24 }),
      new TextRun({ text: "\t", font: H.FONT }),
      new TextRun({ text: "(Ký, ghi rõ họ tên)", italics: true, font: H.FONT, size: 24 })],
  }),
];

const camOn = [
  h1Plain("LỜI CẢM ƠN"),
  pIndent(`Em xin gửi lời cảm ơn chân thành đến ${GVHD} đã tận tình hướng dẫn, góp ý và đồng hành cùng em trong suốt quá trình thực hiện đồ án tốt nghiệp. Những nhận xét và định hướng của cô/thầy đã giúp em nhìn nhận rõ hơn những điểm còn thiếu sót trong thiết kế ban đầu và từng bước hoàn thiện hệ thống theo đúng mục tiêu đề ra.`),
  pIndent("Em cũng xin gửi lời cảm ơn tới tập thể quý thầy cô Khoa Công nghệ thông tin, Đại học Phenikaa đã truyền đạt kiến thức nền tảng về phân tích thiết kế hệ thống, lập trình di động, cơ sở dữ liệu và an toàn thông tin trong suốt quá trình học tập - đây chính là hành trang trực tiếp giúp em thực hiện được đồ án này."),
  pIndent("Do thời gian và kiến thức còn hạn chế, đồ án khó tránh khỏi những thiếu sót. Em rất mong nhận được sự góp ý của quý thầy cô để đồ án được hoàn thiện hơn. Em xin chân thành cảm ơn."),
];

const tomTat = [
  h1Plain("TÓM TẮT ĐỒ ÁN TỐT NGHIỆP"),
  pIndent("Đề tài \"Xây dựng ứng dụng mobile đa nền tảng theo dõi và phân tích quãng đường đi bộ tích hợp AI tư vấn sức khỏe\" hướng tới một thực tế là phần lớn người dùng phổ thông tại Việt Nam chưa hình thành thói quen vận động đều đặn, trong khi các công cụ theo dõi sức khỏe có sẵn trên thị trường hoặc đòi hỏi thiết bị đeo chuyên dụng, hoặc không đưa ra được lời khuyên gắn với dữ liệu vận động thực tế của từng cá nhân."),
  pIndent("Hệ thống được xây dựng theo kiến trúc ba lớp, gồm ứng dụng di động phát triển bằng Flutter chạy đồng thời trên Android và nền tảng Web, máy chủ ứng dụng viết bằng Spring Boot cung cấp REST API xác thực bằng JSON Web Token, và cơ sở dữ liệu PostgreSQL triển khai trên Amazon RDS. Hệ thống đo bước chân trực tiếp từ cảm biến phần cứng của thiết bị, tự tính toán phút hoạt động, lượng calo tiêu thụ và quãng đường ước tính, lưu trữ chi tiết theo từng giờ trong ngày, đồng thời tích hợp mô hình ngôn ngữ lớn Claude của Anthropic để sinh lời khuyên sức khỏe một lần dựa trên hồ sơ và 14 ngày dữ liệu vận động gần nhất của người dùng. Hệ thống còn cho phép người dùng kết bạn, xem bảng xếp hạng bước chân và chia sẻ tiến độ vận động trong ngày với bạn bè."),
  pIndent("Quá trình thực hiện gồm khảo sát hiện trạng, phân tích yêu cầu, thiết kế kiến trúc và cơ sở dữ liệu, cài đặt, kiểm thử và triển khai hệ thống lên hạ tầng Amazon Web Services thực tế, có thể truy cập công khai qua Internet."),
  pIndent("Kết quả là một ứng dụng hoàn chỉnh, chạy ổn định trên thiết bị Android thật và trên trình duyệt web, giải quyết đúng bài toán đặt ra: đo đạc vận động chính xác khi nhiều tài khoản cùng dùng chung một thiết bị, đưa ra số liệu phút hoạt động và calo gần với thực tế hơn so với cách tính tuyến tính đơn giản, và cung cấp lời khuyên sức khỏe có cơ sở từ dữ liệu thay vì nội dung chung chung."),
];

module.exports = { coverPage, camDoan, camOn, tomTat, STUDENT, MSSV, LOP, NGANH, KHOA, GVHD, TITLE_1, TITLE_2 };
