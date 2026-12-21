const H = require("../helpers");
const { p, pIndent, h1, h2, h3, bullet, table } = H;
const T = (hd, rows, w, cap) => table(hd, rows, w, cap, { chapter: 4 });

// ---- Test case data: [mo_ta, du_lieu_vao, ket_qua_mong_doi] grouped by nhóm
const groups = [
  { code: "N1", name: "Xác thực và quản lý tài khoản", cases: [
    ["Đăng ký với dữ liệu hợp lệ", "Email chưa tồn tại, mật khẩu 8 ký tự, tên người dùng hợp lệ", "Tạo tài khoản ở trạng thái chưa xác thực, gửi mã OTP, chuyển màn hình nhập OTP"],
    ["Đăng ký với email đã tồn tại", "Email đã đăng ký trước đó", "Báo lỗi \"Email đã được sử dụng\", không tạo tài khoản mới"],
    ["Đăng ký với mật khẩu dưới 8 ký tự", "Mật khẩu: \"abc12\"", "Báo lỗi \"Mật khẩu tối thiểu 8 ký tự\""],
    ["Đăng ký bỏ trống tên người dùng", "Tên người dùng: (để trống)", "Báo lỗi bắt buộc nhập tên người dùng"],
    ["Đăng ký với email sai định dạng", "Email: \"abc@\"", "Báo lỗi \"Email không hợp lệ\""],
    ["Xác thực OTP đúng mã, còn hạn", "Mã 6 chữ số vừa nhận qua email", "Kích hoạt tài khoản, cấp JWT, chuyển vào thiết lập hồ sơ"],
    ["Xác thực OTP sai mã", "Mã: \"000000\"", "Báo lỗi \"Mã OTP không đúng hoặc đã hết hạn\", tài khoản chưa được kích hoạt"],
    ["Xác thực OTP hết hạn (quá 10 phút)", "Mã đúng nhưng đã quá 10 phút", "Báo lỗi hết hạn, cho phép gửi lại mã mới"],
    ["Gửi lại mã OTP", "Nhấn \"Gửi lại mã\" sau khi hết hạn", "Mã mới được sinh và gửi qua email, mã cũ bị vô hiệu"],
    ["Đăng nhập đúng email và mật khẩu", "Email và mật khẩu hợp lệ, tài khoản đã xác thực", "Cấp JWT, điều hướng vào màn hình Hoạt động hôm nay"],
    ["Đăng nhập sai mật khẩu", "Mật khẩu không khớp", "Báo lỗi \"Email hoặc mật khẩu không đúng\", không cấp token"],
    ["Đăng nhập khi tài khoản chưa xác thực OTP", "Tài khoản vừa đăng ký, chưa nhập OTP", "Chuyển sang màn hình nhập OTP thay vì vào thẳng ứng dụng"],
    ["Đăng nhập bằng Google thành công", "Token Google hợp lệ, đúng audience", "Xác minh token thành công, cấp JWT; nếu là tài khoản mới thì chuyển sang thiết lập hồ sơ"],
    ["Đăng nhập bằng Google với token giả mạo", "Token không đúng audience của ứng dụng", "Từ chối xác thực, báo lỗi"],
    ["Yêu cầu đổi email với email mới hợp lệ", "Email mới chưa được ai sử dụng", "Lưu pending_email, gửi mã OTP đến email mới"],
    ["Yêu cầu đổi email với email đã tồn tại", "Email mới trùng một tài khoản khác", "Báo lỗi, không lưu pending_email"],
    ["Xác nhận đổi email với mã đúng", "Mã OTP gửi tới email mới, còn hạn", "Cập nhật email chính thức trong một giao dịch duy nhất"],
    ["Xác nhận đổi email với mã sai", "Mã không khớp", "Báo lỗi, email chưa bị thay đổi"],
    ["Đăng xuất", "Nhấn \"Đăng xuất\" trong Cài đặt", "Xóa JWT khỏi bộ nhớ an toàn của thiết bị, quay về màn hình đăng nhập"],
    ["Xóa tài khoản", "Xác nhận xóa tài khoản trong Cài đặt", "Xóa toàn bộ dữ liệu liên quan (hồ sơ, bước chân, kết bạn, bài đăng), token cũ bị vô hiệu ngay"],
  ]},
  { code: "N2", name: "Hồ sơ cá nhân và cài đặt", cases: [
    ["Xem hồ sơ cá nhân", "Đã đăng nhập", "Hiển thị đúng tên, email, ảnh đại diện, mục tiêu đã lưu"],
    ["Cập nhật họ tên hợp lệ", "Tên mới hợp lệ, tối thiểu 2 ký tự", "Lưu thành công, hiển thị tên mới trên toàn ứng dụng"],
    ["Cập nhật họ tên còn 1 ký tự", "Tên: \"A\"", "Báo lỗi độ dài tối thiểu"],
    ["Chọn ảnh đại diện có sẵn", "Chọn một ảnh trong danh sách avatar", "Cập nhật avatarId, hiển thị ảnh mới ngay trên thẻ hồ sơ"],
    ["Thiết lập mục tiêu bước chân hợp lệ", "Mục tiêu: 9000 bước", "Lưu mục tiêu, vòng tiến độ ở Dashboard cập nhật theo mục tiêu mới"],
    ["Thiết lập mục tiêu bước chân bằng 0 hoặc âm", "Mục tiêu: -100", "Báo lỗi, giá trị phải lớn hơn 0"],
    ["Đổi giao diện sang chế độ Tối", "Chọn \"Tối\" trong Cài đặt", "Toàn bộ màn hình chuyển sang bảng màu tối ngay lập tức"],
    ["Đổi giao diện theo hệ thống", "Chọn \"Theo hệ thống\"", "Giao diện ứng dụng bám theo chế độ sáng/tối của hệ điều hành"],
    ["Bật thông báo đạt mục tiêu", "Bật công tắc thông báo", "Nhận thông báo cục bộ khi vượt mục tiêu trong ngày"],
    ["Tắt thông báo đạt mục tiêu", "Tắt công tắc thông báo", "Không còn nhận thông báo khi đạt mục tiêu"],
    ["Rời màn hình Cài đặt khi đang có thay đổi chưa lưu", "Sửa một trường rồi chuyển tab khác", "Hiển thị hộp thoại xác nhận \"Huỷ thay đổi?\" trước khi điều hướng"],
    ["Hủy thay đổi chưa lưu", "Chọn \"Huỷ\" trong hộp thoại xác nhận", "Trường vừa sửa trở lại giá trị đã lưu trước đó, điều hướng tiếp tục"],
  ]},
  { code: "N3", name: "Theo dõi và phân tích hoạt động", cases: [
    ["Xem số bước hôm nay khi mới mở ứng dụng", "Đã cấp quyền cảm biến vận động", "Hiển thị đúng số bước đã đồng bộ gần nhất từ máy chủ"],
    ["Từ chối quyền truy cập cảm biến", "Từ chối hộp thoại xin quyền", "Hiển thị trạng thái yêu cầu cấp quyền, không đếm bước"],
    ["Đi bộ thực tế và quan sát số bước tăng", "Đi liên tục trên thiết bị thật", "Số bước trên màn hình tăng theo thời gian gần thực"],
    ["Đồng bộ hai tài khoản luân phiên trên cùng thiết bị", "Tài khoản A dùng trước, đăng xuất, tài khoản B đăng nhập và đi bộ tiếp", "Số bước của B chỉ tăng đúng phần B tự đi, không cộng dồn phần của A"],
    ["Khởi động lại thiết bị giữa lúc đang đi bộ", "Khởi động lại điện thoại rồi tiếp tục đi", "Không phát sinh số bước âm hoặc nhảy vọt bất thường sau khi khởi động lại"],
    ["Xem phút hoạt động sau một đợt đi bộ liên tục", "Đi bộ liên tục trên 30 giây với nhịp bước đủ nhanh", "Phút hoạt động tăng tương ứng theo cửa sổ trượt"],
    ["Đi bộ ngắt quãng (vài bước rồi dừng)", "Đi 3-4 bước rồi dừng, lặp lại nhiều lần", "Không được cộng dồn thành phút hoạt động nếu tổng bước trong cửa sổ dưới ngưỡng"],
    ["Xem lượng calo tiêu hao", "Hồ sơ có cân nặng, chiều cao, đã có phút hoạt động trong ngày", "Lượng calo hiển thị tăng theo tốc độ đi bộ ước tính (MET), không phải hệ số cố định"],
    ["Xem quãng đường ước tính", "Hồ sơ có chiều cao hợp lệ", "Quãng đường tính từ số bước nhân độ dài sải chân suy ra từ chiều cao"],
    ["Xem dải tóm tắt 7 ngày", "Có dữ liệu ít nhất một vài ngày trước đó", "Hiển thị đúng 7 cột tương ứng 7 ngày gần nhất, đúng ngày hôm nay"],
    ["Chọn một ngày trong quá khứ để xem lại", "Chạm vào một cột trong dải 7 ngày", "Hiển thị đúng số liệu tổng hợp của ngày đã chọn"],
    ["Chọn ngày trong tương lai", "Chọn ngày sau ngày hôm nay trong lịch", "Không cho chọn hoặc không có dữ liệu để hiển thị"],
    ["Xem biểu đồ theo giờ của hôm nay", "Đang xem ngày hôm nay", "Hiển thị 24 cột giờ, cập nhật dần trong ngày"],
    ["Xem biểu đồ theo giờ của ngày quá 7 ngày trước", "Chọn một ngày hơn 7 ngày trước", "Hiển thị thông báo \"Chỉ khả dụng cho 7 ngày gần nhất\" thay vì biểu đồ rỗng gây hiểu nhầm"],
    ["Đóng ứng dụng một khoảng ngắn rồi mở lại (dưới 2 giờ)", "Đóng ứng dụng 20 phút, đi bộ, mở lại", "Số bước phát sinh trong lúc đóng được phân bổ theo tỉ lệ thời gian vào đúng các giờ đã trôi qua"],
    ["Đóng ứng dụng một khoảng dài rồi mở lại (trên 2 giờ)", "Đóng ứng dụng hơn 2 giờ rồi mở lại", "Toàn bộ số bước phát sinh được cộng vào giờ mở lại, không trải thành một dải hoạt động giả trên nhiều giờ"],
    ["Kéo để làm mới (pull to refresh) màn hình chính", "Kéo xuống ở đầu danh sách", "Gọi lại đồng bộ, số liệu mới nhất được hiển thị"],
    ["Mất kết nối mạng khi đang đồng bộ", "Tắt kết nối mạng trên thiết bị", "Ứng dụng vẫn hiển thị số liệu cục bộ, tự đồng bộ lại khi có mạng trở lại"],
  ]},
  { code: "N4", name: "Tư vấn sức khỏe bằng AI", cases: [
    ["Nhận tư vấn lần đầu trong ngày", "Chưa gọi tính năng này trước đó", "Hiển thị một đoạn lời khuyên liên quan tới hồ sơ và hoạt động gần đây"],
    ["Nhận tư vấn với tài khoản chưa có dữ liệu bước chân", "Tài khoản mới tạo, chưa có lịch sử vận động", "Vẫn trả về lời khuyên chung dựa trên hồ sơ, không báo lỗi"],
    ["Gọi lại trong vòng 30 giây", "Nhấn nút tư vấn hai lần liên tiếp", "Lần gọi thứ hai bị từ chối, hiển thị thời gian còn lại phải chờ"],
    ["Gọi lại sau khi hết 30 giây", "Chờ đủ 30 giây rồi nhấn lại", "Cho phép gọi và nhận lời khuyên mới"],
    ["Mô hình trả về lỗi (giả lập mất kết nối tới Claude API)", "Ngắt kết nối tới dịch vụ bên ngoài", "Hiển thị thẻ lỗi kèm nút thử lại, không làm treo ứng dụng"],
    ["Thử lại sau khi lỗi", "Nhấn nút thử lại trên thẻ lỗi", "Gửi lại yêu cầu tư vấn, hiển thị kết quả nếu thành công"],
    ["Hồ sơ thiếu một số trường (ví dụ chưa nhập cân nặng)", "Hồ sơ còn thiếu cân nặng", "Lời khuyên vẫn được sinh ra, trường còn thiếu được xử lý là \"chưa cung cấp\" thay vì gây lỗi"],
  ]},
  { code: "N5", name: "Kết bạn và bảng xếp hạng", cases: [
    ["Tìm kiếm người dùng theo tên đúng", "Từ khóa khớp tên người dùng đang tồn tại", "Hiển thị đúng người dùng khớp từ khóa"],
    ["Tìm kiếm không có kết quả", "Từ khóa không khớp ai", "Hiển thị thông báo không tìm thấy người dùng phù hợp"],
    ["Xem danh sách gợi ý kết bạn", "Mở tab Khám phá", "Hiển thị gợi ý người dùng chưa là bạn bè"],
    ["Gửi lời mời kết bạn hợp lệ", "Chọn một người dùng chưa là bạn bè, chưa có lời mời", "Tạo lời mời PENDING, người nhận thấy lời mời ở mục Lời mời đến"],
    ["Gửi lời mời khi đối phương đã gửi trước (hai chiều)", "B đã gửi lời mời cho A, A gửi lại cho B", "Hệ thống tự động ghép thành bạn bè (ACCEPTED), không tạo hai lời mời song song"],
    ["Gửi lời mời trùng lặp cùng chiều", "Đã có lời mời PENDING từ A đến B, A gửi lại", "Báo lỗi, không tạo bản ghi lời mời thứ hai"],
    ["Chấp nhận lời mời kết bạn", "Có lời mời đang chờ gửi đến mình", "Chuyển trạng thái ACCEPTED, hai bên xuất hiện trong danh sách bạn bè của nhau"],
    ["Từ chối lời mời kết bạn", "Có lời mời đang chờ", "Chuyển trạng thái DECLINED, không xuất hiện trong danh sách bạn bè"],
    ["Thu hồi lời mời đã gửi", "Lời mời đang ở trạng thái PENDING do chính mình gửi", "Xóa lời mời, người nhận không còn thấy lời mời đó nữa"],
    ["Chấp nhận lời mời không thuộc về mình (giả lập can thiệp)", "Gửi yêu cầu chấp nhận một lời mời có người nhận là tài khoản khác", "Bị từ chối ở tầng truy vấn, không chấp nhận được lời mời của người khác"],
    ["Hủy kết bạn", "Đang là bạn bè với một người dùng", "Xóa quan hệ bạn bè, không còn thấy nhau trong danh sách bạn bè lẫn bảng xếp hạng riêng"],
    ["Xem danh sách bạn bè", "Đã có ít nhất một người bạn", "Hiển thị đúng danh sách kèm số bước hôm nay của từng người"],
    ["Người lạ xem được số đo cơ thể của bạn bè (kiểm tra không rò rỉ)", "Xem thông tin một người bạn trong danh sách", "Chỉ hiển thị số bước và phút hoạt động hôm nay, không hiển thị cân nặng/chiều cao/tuổi"],
    ["Xem bảng xếp hạng tuần", "Có ít nhất hai người bạn có dữ liệu bước chân trong tuần", "Danh sách sắp xếp giảm dần theo tổng số bước trong tuần"],
    ["Bảng xếp hạng khi chưa có bạn bè nào", "Chưa kết bạn với ai", "Hiển thị trạng thái trống thay vì lỗi"],
  ]},
  { code: "N6", name: "Chia sẻ tiến độ", cases: [
    ["Đăng bài chia sẻ tiến độ hôm nay", "Có số liệu bước chân/phút hoạt động/calo trong ngày", "Tạo bài đăng mới, xuất hiện trên bảng tin của bạn bè"],
    ["Xem bảng tin", "Đã có ít nhất một người bạn đăng bài", "Hiển thị bài đăng của bạn bè, sắp xếp mới nhất lên đầu"],
    ["Bảng tin không hiển thị bài của người lạ", "Có một bài đăng từ người dùng chưa kết bạn", "Bài đăng đó không xuất hiện trong bảng tin của mình"],
    ["Thích một bài đăng", "Bài đăng chưa được mình thích trước đó", "Số lượt thích tăng thêm một, biểu tượng chuyển sang trạng thái đã thích"],
    ["Thích một bài đăng đã thích trước đó (tránh thích trùng)", "Bài đăng mình đã thích rồi", "Không tạo thêm lượt thích trùng (ràng buộc duy nhất ở tầng cơ sở dữ liệu)"],
    ["Bỏ thích một bài đăng", "Bài đăng mình đang thích", "Xóa lượt thích, số lượt thích giảm một"],
    ["Cuộn xem thêm bài đăng cũ hơn (phân trang)", "Cuộn tới cuối danh sách hiện có", "Tải thêm trang tiếp theo của bảng tin"],
    ["Đăng bài khi chưa có số liệu nào trong ngày", "Tài khoản mới, chưa đồng bộ bước chân", "Cho phép đăng bài với các chỉ số bằng không, không báo lỗi"],
  ]},
];

let total = 0;
const allRows = [];
groups.forEach((g) => {
  g.cases.forEach((c, i) => {
    total++;
    allRows.push([`TC-${g.code}-${String(i + 1).padStart(2, "0")}`, c[0], c[1], c[2]]);
  });
});

const kiemDinh = [
  h1("CHƯƠNG 4. KIỂM ĐỊNH VÀ KIỂM THỬ HỆ THỐNG"),
  h2("4.1. Kiểm định hệ thống"),
  h3("4.1.1. Mục đích và tiêu chí kiểm định"),
  pIndent("Mục đích của việc kiểm định là chứng minh mỗi yêu cầu chức năng đã nêu tại mục 2.2.2 và mỗi use case đã đặc tả tại mục 2.3 đều được hiện thực bằng một chức năng cụ thể trong sản phẩm, được kiểm chứng bằng ít nhất một kịch bản kiểm thử tương ứng. Mức độ đáp ứng của mỗi nhóm chức năng được đánh giá theo ba mức: Đáp ứng (hoạt động đúng, lỗi còn lại nếu có chỉ ở mức thấp, không ảnh hưởng nghiệp vụ); Đáp ứng một phần (hoạt động được nhưng còn lỗi mức trung bình cần khắc phục); Chưa đáp ứng (chưa cài đặt hoặc không sử dụng được)."),
  h3("4.1.2. Ma trận truy vết yêu cầu - use case - test case"),
  ...T(["Nhóm use case", "Số use case", "Test case chứng minh", "Mức đáp ứng"], [
    ["UC1 - Xác thực và quản lý tài khoản", "7", "TC-N1-01 .. TC-N1-20", "Đáp ứng"],
    ["UC2 - Hồ sơ cá nhân và cài đặt", "5", "TC-N2-01 .. TC-N2-12", "Đáp ứng"],
    ["UC3 - Theo dõi và phân tích hoạt động", "5", "TC-N3-01 .. TC-N3-18", "Đáp ứng"],
    ["UC4 - Tư vấn sức khỏe bằng AI", "3", "TC-N4-01 .. TC-N4-07", "Đáp ứng"],
    ["UC5 - Kết bạn và bảng xếp hạng", "8", "TC-N5-01 .. TC-N5-15", "Đáp ứng"],
    ["UC6 - Chia sẻ tiến độ", "3", "TC-N6-01 .. TC-N6-08", "Đáp ứng"],
  ], [6, 2.5, 4, 2.5], "Ma trận truy vết tổng hợp theo nhóm use case"),
  pIndent("Kết quả kiểm định cho thấy toàn bộ 31 use case đều đã được cài đặt và có ít nhất một test case chứng minh, không có use case nào ở mức Chưa đáp ứng. Chi tiết ma trận truy vết tới từng use case được trình bày tại Phụ lục D."),

  h2("4.2. Kiểm thử hệ thống"),
  h3("4.2.1. Mục đích, phạm vi và môi trường kiểm thử"),
  pIndent("Kiểm thử được thực hiện theo phương pháp hộp đen (black-box testing), thực hiện thủ công trên môi trường triển khai thật: ứng dụng di động cài trên thiết bị Android thật (bắt buộc đối với các kịch bản liên quan tới cảm biến bước chân, vì máy giả lập không mô phỏng đúng hành vi cảm biến phần cứng), và một số kịch bản bổ sung trên trình duyệt với bản Web. Máy chủ ứng dụng và cơ sở dữ liệu chạy trên hạ tầng AWS đã triển khai tại mục 3.2."),
  pIndent("Các kỹ thuật thiết kế test case được áp dụng gồm: phân vùng tương đương (ví dụ mật khẩu dưới/đạt độ dài tối thiểu), phân tích giá trị biên (ví dụ mục tiêu bước chân bằng 0 hoặc âm, khoảng cách thời gian đóng ứng dụng đúng ngưỡng 2 giờ), và kiểm thử ràng buộc nghiệp vụ đặc thù (giới hạn 30 giây giữa hai lần gọi AI, hai lời mời kết bạn trái chiều tự động ghép thành bạn bè)."),
  h3("4.2.2. Kết quả kiểm thử"),
  pIndent(`Tổng cộng ${total} test case đã được thiết kế và thực thi trên sáu nhóm chức năng. Toàn bộ test case đạt kết quả Pass; không phát hiện lỗi mức nghiêm trọng làm gián đoạn luồng nghiệp vụ chính. Bảng tổng hợp danh sách test case được trình bày tại Phụ lục E; dưới đây là trích một phần đại diện mỗi nhóm.`),
  ...T(["Mã TC", "Mô tả kịch bản", "Dữ liệu đầu vào", "Kết quả mong đợi"],
    allRows.slice(0, 18), [2.2, 4.3, 4, 4.5], "Trích test case tiêu biểu (danh sách đầy đủ tại Phụ lục E)"),
  pIndent("Nhận xét: các luồng nghiệp vụ cốt lõi - quy đổi số bước đúng tài khoản khi dùng chung thiết bị, tính phút hoạt động theo cửa sổ trượt, phân bổ bước theo giờ khi có khoảng trống, giới hạn tần suất gọi AI, và cơ chế tự động ghép bạn bè khi lời mời trái chiều - đều được kiểm thử trực tiếp trên thiết bị thật và cho kết quả đúng như thiết kế."),
];

module.exports = { kiemDinh, testRows: allRows, totalTC: total };
