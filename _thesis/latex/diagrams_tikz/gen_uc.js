const fs = require("fs");

function actor(name, x, y) {
  return `
\\begin{scope}[shift={(${x},${y})}]
  \\draw[thick] (0,0.9) circle (0.3);
  \\draw[thick] (0,0.6) -- (0,-0.3);
  \\draw[thick] (-0.4,0.3) -- (0.4,0.3);
  \\draw[thick] (0,-0.3) -- (-0.35,-0.9);
  \\draw[thick] (0,-0.3) -- (0.35,-0.9);
  \\node[align=center, font=\\small, yshift=-1.25cm] {${name}};
\\end{scope}`;
}

function ucDiagram(file, title, actorLabel, items, secondary, secondaryLinks) {
  const n = items.length;
  const boxH = n * 1.05 + 0.8;
  const boxW = 8.6;
  let s = `\\documentclass[border=6pt]{standalone}\n\\input{style.tex}\n\\begin{document}\n\\begin{tikzpicture}\n`;
  s += `\\node[groupbox, minimum width=${boxW}cm, minimum height=${boxH}cm] (sysbox) at (5.6,${boxH / 2 - 0.4}) {};\n`;
  s += `\\node[font=\\bfseries\\small, anchor=south] at ($(sysbox.north)+(0,4pt)$) {${title}};\n`;
  s += actor(actorLabel, 0, boxH / 2 - 0.4) + "\n";
  items.forEach((it, i) => {
    const y = boxH - 1.0 - i * 1.05;
    s += `\\node[ellipse, draw, fill=blue!6, minimum width=6.4cm, minimum height=0.85cm, align=center, font=\\scriptsize] (uc${i}) at (5.6,${y}) {\\textbf{${it[0]}}. ${it[1]}};\n`;
    s += `\\draw[black!60] (1.3,${boxH / 2 - 0.4}) -- (uc${i}.west);\n`;
  });
  if (secondary) {
    s += actor(secondary, 11.4, boxH / 2 - 0.4) + "\n";
    (secondaryLinks || []).forEach((i) => {
      s += `\\draw[black!60] (uc${i}.east) -- (9.9,${boxH / 2 - 0.4});\n`;
    });
  }
  s += `\\end{tikzpicture}\n\\end{document}\n`;
  fs.writeFileSync(file, s);
}

// ---- 6 group diagrams ----
ucDiagram("uc1_auth.tex", "UC1 - Xác thực và quản lý tài khoản", "Người dùng", [
  ["UC1.1", "Đăng ký tài khoản bằng email"], ["UC1.2", "Xác thực tài khoản bằng mã OTP"],
  ["UC1.3", "Đăng nhập bằng email và mật khẩu"], ["UC1.4", "Đăng nhập bằng Google"],
  ["UC1.5", "Đổi địa chỉ email"], ["UC1.6", "Đăng xuất"], ["UC1.7", "Xóa tài khoản"],
  ["UC1.8", "Quên mật khẩu"],
], "Hệ thống\\\\(gửi OTP)", [0, 1, 7]);

ucDiagram("uc2_profile.tex", "UC2 - Hồ sơ cá nhân và cài đặt", "Người dùng", [
  ["UC2.1", "Xem và cập nhật hồ sơ cá nhân"], ["UC2.2", "Chọn ảnh đại diện"],
  ["UC2.3", "Thiết lập mục tiêu vận động"],
  ["UC2.4", "Chọn giao diện sáng - tối - theo hệ thống"], ["UC2.5", "Bật/tắt thông báo đạt mục tiêu"],
], null);

ucDiagram("uc3_activity.tex", "UC3 - Theo dõi và phân tích hoạt động", "Người dùng", [
  ["UC3.1", "Xem số bước chân hôm nay theo thời gian thực"],
  ["UC3.2", "Xem phút hoạt động, calo và quãng đường"],
  ["UC3.3", "Xem dải tóm tắt 7 ngày gần nhất"], ["UC3.4", "Chọn ngày bất kỳ để xem lại lịch sử"],
  ["UC3.5", "Xem biểu đồ chi tiết theo từng giờ"],
], null);

ucDiagram("uc4_consultant.tex", "UC4 - Tư vấn sức khỏe bằng AI", "Người dùng", [
  ["UC4.1", "Yêu cầu nhận tư vấn sức khỏe"], ["UC4.2", "Xem lời khuyên do AI tạo ra"], ["UC4.3", "Thử lại khi có lỗi"],
], "Gemini\\\\(mô hình AI)", [0]);

ucDiagram("uc5_friends.tex", "UC5 - Kết bạn và bảng xếp hạng", "Người dùng", [
  ["UC5.1", "Tìm kiếm người dùng theo tên"], ["UC5.2", "Khám phá gợi ý kết bạn"],
  ["UC5.3", "Gửi lời mời kết bạn"], ["UC5.4", "Chấp nhận / từ chối lời mời"],
  ["UC5.5", "Thu hồi lời mời đã gửi"], ["UC5.6", "Hủy kết bạn"],
  ["UC5.7", "Xem danh sách bạn bè"], ["UC5.8", "Xem bảng xếp hạng bước chân"],
], null);

ucDiagram("uc6_share.tex", "UC6 - Chia sẻ tiến độ", "Người dùng", [
  ["UC6.1", "Đăng bài chia sẻ tiến độ trong ngày"], ["UC6.2", "Xem bảng tin của bạn bè"],
  ["UC6.3", "Thích / bỏ thích bài đăng"],
], null);

// ---- overview ----
function ucOverview() {
  const groups = [
    "UC1 - Xác thực và quản lý tài khoản",
    "UC2 - Hồ sơ cá nhân và cài đặt",
    "UC3 - Theo dõi và phân tích hoạt động",
    "UC4 - Tư vấn sức khỏe bằng AI",
    "UC5 - Kết bạn và bảng xếp hạng",
    "UC6 - Chia sẻ tiến độ",
  ];
  let s = `\\documentclass[border=6pt]{standalone}\n\\input{style.tex}\n\\begin{document}\n\\begin{tikzpicture}\n`;
  s += `\\node[groupbox, minimum width=8.4cm, minimum height=7.2cm] (sysbox) at (5.6,3.4) {};\n`;
  s += `\\node[font=\\bfseries\\small, anchor=south] at ($(sysbox.north)+(0,4pt)$) {Hệ thống Steptrack};\n`;
  s += actor("Người dùng", 0, 3.4) + "\n";
  s += actor("Hệ thống /\\\\AI tư vấn", 11.2, 3.4) + "\n";
  groups.forEach((g, i) => {
    const y = 6.3 - i * 1.15;
    s += `\\node[ellipse, draw, fill=blue!6, minimum width=6.2cm, minimum height=0.9cm, align=center, font=\\scriptsize] (g${i}) at (5.6,${y}) {${g}};\n`;
    s += `\\draw[black!60] (1.3,3.4) -- (g${i}.west);\n`;
  });
  s += `\\draw[black!60] (g0.east) -- (9.9,3.4);\n`;
  s += `\\draw[black!60] (g3.east) -- (9.9,3.4);\n`;
  s += `\\end{tikzpicture}\n\\end{document}\n`;
  fs.writeFileSync("uc_overview.tex", s);
}
ucOverview();

console.log("wrote 7 use-case diagram sources");
