const H = require("../helpers");
const { p, pIndent, h1, h2, h3, bullet, figure, table } = H;
const F = (name, cap, opts) => figure(name, cap, { chapter: 5, maxWidthPx: 480, ...opts });
const T = (hd, rows, w, cap) => table(hd, rows, w, cap, { chapter: 5 });

const chuong5 = [
  h1("CHƯƠNG 5. CÁC GIẢI PHÁP VÀ ĐÓNG GÓP NỔI BẬT"),

  h2("5.1. Mốc tham chiếu dùng chung thiết bị cho bài toán nhiều tài khoản"),
  h3("5.1.1. Vấn đề và thách thức"),
  pIndent("Cảm biến đếm bước phần cứng phổ biến trên Android (TYPE_STEP_COUNTER) trả về một giá trị cộng dồn duy nhất kể từ lần khởi động hệ điều hành gần nhất, không có khái niệm tài khoản. Nếu ứng dụng chỉ đơn giản lấy giá trị cảm biến hiện tại trừ đi một mốc đã lưu riêng cho từng tài khoản (mỗi tài khoản tự ghi nhớ \"giá trị cảm biến lúc tôi bắt đầu dùng hôm nay\"), thì khi hai tài khoản luân phiên sử dụng cùng một thiết bị, tài khoản đăng nhập sau sẽ vô tình cộng luôn cả phần bước mà tài khoản trước đó đã đi, vì cảm biến vẫn tiếp tục tăng trong lúc tài khoản kia đang hoạt động."),
  h3("5.1.2. Giải pháp"),
  pIndent("Hệ thống tách trạng thái theo dõi thành hai phần riêng biệt: một mốc tham chiếu (checkpoint) dùng chung cho toàn thiết bị, lưu giá trị cảm biến tại thời điểm gần nhất có bất kỳ tài khoản nào xử lý một sự kiện bước; và một tổng số bước riêng cho từng tài khoản, chỉ tăng thêm đúng phần chênh lệch phát sinh trong khoảng thời gian tài khoản đó đang là tài khoản đăng nhập. Mỗi khi xử lý một sự kiện bước, ứng dụng tính chênh lệch (delta) giữa giá trị cảm biến hiện tại và checkpoint, cộng delta vào tổng riêng của tài khoản đang đăng nhập, rồi cập nhật checkpoint bằng chính giá trị cảm biến vừa đọc - bất kể tài khoản nào đang hoạt động."),
  pIndent("Nhờ cách tách này, khi tài khoản B đăng nhập sau tài khoản A trên cùng thiết bị, checkpoint đã được A di chuyển tới đúng vị trí cảm biến tại thời điểm A dừng sử dụng; lần đọc đầu tiên của B sẽ cho ra delta bằng không (hoặc rất nhỏ nếu có độ trễ), không cộng nhầm phần A đã đi. Trường hợp thiết bị khởi động lại khiến cảm biến reset về 0 - lúc đó hiệu giữa cảm biến mới và checkpoint cũ sẽ ra một số âm - được phát hiện riêng và xử lý bằng cách coi giá trị cảm biến hiện tại là một mốc tham chiếu mới, thay vì trừ ra một delta âm vô nghĩa."),
  ...F("act_step_tracking.png", "Biểu đồ hoạt động cơ chế mốc tham chiếu dùng chung thiết bị"),
  h3("5.1.3. Kết quả đạt được"),
  pIndent("Giải pháp được kiểm thử trực tiếp trên hai tài khoản thật luân phiên trên cùng một thiết bị vật lý (mục 4.2), cho kết quả mỗi tài khoản chỉ tăng đúng phần mình tự đi, không cộng dồn chéo - kể cả khi chuyển tài khoản mà không khởi động lại ứng dụng."),

  h2("5.2. Cửa sổ trượt tính phút hoạt động"),
  h3("5.2.1. Vấn đề và thách thức"),
  pIndent("Cách làm phổ biến để xác định một phút có được tính là \"đang hoạt động\" hay không là gộp số bước theo từng phút lịch cố định (ví dụ 14:32:00 - 14:32:59) rồi so sánh tổng với một ngưỡng. Cách làm này có một điểm yếu cấu trúc: một đợt đi bộ liên tục nhưng rơi đúng vào ranh giới giữa hai phút lịch sẽ bị tách thành hai phần, mỗi phần có thể không đạt ngưỡng dù gộp lại là một đợt vận động hoàn toàn liên tục - và kết quả này phụ thuộc vào thời điểm theo đồng hồ mà người dùng tình cờ bắt đầu đi bộ, một yếu tố hoàn toàn nằm ngoài hành vi thực tế của người dùng."),
  h3("5.2.2. Giải pháp"),
  pIndent("Hệ thống thay thế bằng một cửa sổ trượt 30 giây: mỗi sự kiện bước được chấp nhận sẽ được thêm vào một danh sách mẫu gần nhất (thời điểm, số bước), các mẫu cũ hơn 30 giây so với hiện tại bị loại khỏi danh sách. Khi tổng số bước trong cửa sổ đạt ngưỡng tối thiểu, thời gian thực đã trôi qua kể từ mẫu liền trước được cộng vào một bộ đếm dồn (giới hạn không vượt quá độ rộng cửa sổ, để một khoảng dừng dài không bị tính oan là đang hoạt động); mỗi khi bộ đếm dồn vượt mốc 60.000 mili-giây, một phút hoạt động được ghi nhận, phần dư được giữ lại cho vòng tính tiếp theo."),
  pIndent("Cách làm này không phụ thuộc vào việc một đợt đi bộ bắt đầu ở giây thứ mấy theo đồng hồ, và cho phép các đợt vận động ngắt quãng nhưng đủ dày đặc vẫn được cộng dồn thời gian hoạt động một cách liên tục, thay vì bị zero hóa oan vì rơi vào một phút lịch không đủ ngưỡng."),
  ...F("act_active_minutes.png", "Biểu đồ hoạt động tính phút hoạt động theo cửa sổ trượt"),
  h3("5.2.3. Kết quả đạt được"),
  pIndent("Giải pháp được xác nhận bằng kiểm thử thực tế với các đợt đi bộ ngắt quãng chủ ý (đi vài bước, dừng, đi tiếp): phút hoạt động được cộng dồn đúng theo tổng thời lượng vận động thực, không bị mất do rơi vào ranh giới phút lịch."),

  h2("5.3. Phân bổ bước chân theo giờ khi ứng dụng bị đóng một khoảng thời gian"),
  h3("5.3.1. Vấn đề và thách thức"),
  pIndent("Biểu đồ chi tiết theo giờ (mục 2.3, UC3.5) yêu cầu biết chính xác bước chân phát sinh trong từng khung giờ. Vấn đề nảy sinh khi ứng dụng bị đóng hoặc chuyển xuống nền một khoảng thời gian: cảm biến hệ điều hành vẫn tiếp tục đếm, nhưng ứng dụng chỉ nhận lại được một giá trị delta gộp lớn tại thời điểm mở lại, không biết chính xác bước chân đó rơi vào giờ nào trong khoảng đã trôi qua. Nếu quy ước đơn giản \"toàn bộ delta thuộc về giờ hiện tại lúc mở lại\", biểu đồ sẽ sai lệch đáng kể mỗi khi người dùng không mở ứng dụng liên tục."),
  h3("5.3.2. Giải pháp"),
  pIndent("Hệ thống lưu thêm thời điểm của lần ghi nhận checkpoint gần nhất bên cạnh bản thân giá trị checkpoint. Khi một delta lớn xuất hiện sau một khoảng thời gian đóng ứng dụng, hệ thống chia delta theo tỉ lệ thời gian giao nhau giữa khoảng [thời điểm checkpoint cũ, thời điểm hiện tại] với từng khung giờ mà khoảng đó đi qua, rồi cộng phần tương ứng vào đúng giờ đó. Để tránh tạo ra một dải \"hoạt động đều\" giả tạo khi khoảng trống quá dài (ví dụ tắt ứng dụng cả buổi), phép chia tỉ lệ chỉ áp dụng khi khoảng trống không vượt quá hai giờ; vượt quá mức này, toàn bộ delta được ghi nhận vào giờ nhận được thay vì trải đều một cách thiếu căn cứ."),
  ...F("seq_hourly_split.png", "Biểu đồ tuần tự phân bổ bước chân theo giờ khi có khoảng trống"),
  h3("5.3.3. Kết quả đạt được"),
  pIndent("Với khoảng trống ngắn đi qua một ranh giới giờ, dữ liệu được kiểm tra cho thấy delta được chia đúng tỉ lệ thời gian giữa hai giờ liên quan thay vì dồn hết vào một giờ; với khoảng trống dài, toàn bộ delta được ghi vào giờ mở lại, tránh hiển thị một dải vận động liên tục không có thật."),

  h2("5.4. Ước tính lượng calo tiêu hao theo chỉ số MET kết hợp năng lượng tiêu hao cơ bản"),
  h3("5.4.1. Vấn đề và thách thức"),
  pIndent("Cách tính phổ biến ở các ứng dụng đơn giản là gán một lượng calo cố định cho mỗi bước, không phân biệt tốc độ đi bộ nhanh hay chậm - hai người đi cùng số bước nhưng khác cường độ vận động lại tiêu hao năng lượng khác nhau rõ rệt. Ngoài ra, chỉ tính calo tiêu hao do vận động mà bỏ qua năng lượng tiêu hao cơ bản (năng lượng cơ thể tiêu hao ngay cả khi nghỉ ngơi) khiến con số \"tổng calo trong ngày\" không phản ánh đúng thực tế sinh lý, dẫn tới sai lệch lớn nếu người dùng muốn đối chiếu với tổng năng lượng tiêu hao thật."),
  h3("5.4.2. Giải pháp"),
  pIndent("Hệ thống tách lượng calo thành hai phần cộng lại: năng lượng tiêu hao cơ bản (BMR - Basal Metabolic Rate), tính theo công thức Mifflin-St Jeor dựa trên tuổi, cân nặng, chiều cao và giới tính của hồ sơ người dùng, nhân với tỉ lệ thời gian đã trôi qua trong ngày (một ngày đã qua tính đủ 24 giờ, ngày hôm nay chỉ tính tới thời điểm hiện tại, để không tính calo cho những giờ chưa diễn ra); và năng lượng tiêu hao do vận động, suy ra tốc độ đi bộ gần đúng từ nhịp bước thực tế (số bước chia cho số phút hoạt động đã được ghi nhận ở mục 5.2, không dùng định vị GPS vì lý do pin và quyền riêng tư), quy đổi sang chỉ số MET (Metabolic Equivalent of Task) theo một bảng tra tốc độ, rồi áp dụng công thức calo = MET × cân nặng × thời gian."),
  pIndent("Việc tính theo từng giờ rồi cộng lại (thay vì tính một lần trên tổng số bước và tổng phút hoạt động cả ngày) giúp tránh một sai lệch tinh vi: nếu gộp toàn ngày, một đợt đi bộ nhanh ngắn có thể bị pha loãng bởi hàng nghìn bước rời rạc không liên quan trong ngày, khiến tốc độ suy ra cho đợt đi nhanh đó bị tính sai lệch nghiêm trọng."),
  h3("5.4.3. Kết quả đạt được"),
  pIndent("Kết quả tính toán được đối chiếu bằng tay với dữ liệu thực tế (số bước, phút hoạt động, hồ sơ cân nặng/chiều cao) cho sai số nằm trong khoảng chấp nhận được, và lượng calo hiển thị tăng nhạy theo tốc độ đi bộ thực tế thay vì cố định theo từng bước."),

  h2("5.5. Mô hình bảo mật cho tính năng kết bạn và chia sẻ dữ liệu"),
  h3("5.5.1. Vấn đề và thách thức"),
  pIndent("Tính năng kết bạn là nơi đầu tiên trong hệ thống một người dùng có thể chạm tới dữ liệu của người dùng khác. Hai rủi ro cần xử lý: một người dùng có thể cố thao tác một lời mời kết bạn không thuộc về mình (ví dụ tự ý chấp nhận hoặc từ chối lời mời gửi cho người khác, nếu biết được mã định danh của lời mời đó); và hai người có thể vô tình gửi lời mời cho nhau cùng lúc, tạo ra hai bản ghi PENDING trái chiều thay vì một quan hệ bạn bè duy nhất."),
  h3("5.5.2. Giải pháp"),
  pIndent("Thay vì chấp nhận/từ chối lời mời bằng cách chỉ kiểm tra mã định danh lời mời rồi tra cứu, sau đó kiểm tra riêng \"người nhận có đúng là người gọi hay không\" bằng một điều kiện if có thể bị quên cài đặt, mọi câu truy vấn thao tác trên lời mời đều ràng buộc trực tiếp điều kiện người nhận ngay trong câu lệnh truy vấn cơ sở dữ liệu (ví dụ tìm theo đồng thời mã lời mời và đúng người nhận là người gọi). Nhờ vậy, một lời mời không thuộc về người gọi sẽ không khớp với điều kiện truy vấn và được xử lý giống hệt như trường hợp \"không tồn tại\", loại bỏ khả năng rò rỉ qua một nhánh kiểm tra quyền bị thiếu."),
  pIndent("Đối với vấn đề lời mời trái chiều, trước khi tạo một lời mời mới, hệ thống luôn kiểm tra trước xem chiều ngược lại đã tồn tại hay chưa; nếu có, lời mời đó được tự động chuyển sang trạng thái đã chấp nhận thay vì tạo thêm một bản ghi PENDING song song, bảo đảm tại mọi thời điểm chỉ tồn tại tối đa một bản ghi quan hệ cho mỗi cặp người dùng."),
  pIndent("Về phạm vi dữ liệu chia sẻ, danh sách bạn bè và bảng xếp hạng chỉ hiển thị số bước và phút hoạt động của ngày hiện tại, không bao giờ hiển thị số đo cơ thể (cân nặng, chiều cao, tuổi) hay các chỉ số suy ra từ số đo cơ thể của người khác (calo, quãng đường) - nguyên tắc chia sẻ ở mức tối thiểu cần thiết cho mục đích tạo động lực xã hội, không mở rộng sang dữ liệu nhạy cảm hơn mức cần thiết."),
  ...F("act_friend_request.png", "Biểu đồ hoạt động xử lý lời mời kết bạn an toàn"),
  h3("5.5.3. Kết quả đạt được"),
  pIndent("Các kịch bản kiểm thử tại mục 4.2 (nhóm N5) xác nhận: một yêu cầu chấp nhận lời mời không thuộc về người gọi bị từ chối; hai lời mời gửi trái chiều gần như đồng thời tự động ghép thành đúng một quan hệ bạn bè; và thông tin hiển thị cho bạn bè không bao gồm số đo cơ thể hay các chỉ số suy ra từ số đo cơ thể."),
];

module.exports = { chuong5 };
