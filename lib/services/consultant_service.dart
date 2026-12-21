import 'api_client.dart';

class ConsultantService {
  static ConsultantService? _instance;
  static ConsultantService get instance => _instance ??= ConsultantService._();
  ConsultantService._();

  final _api = ApiClient.instance;

  /// Yêu cầu một bản tóm tắt lời khuyên one-shot dựa trên profile thực tế
  /// và lịch sử bước chân gần đây của user đang đăng nhập. Khác với hầu hết
  /// các service khác ở đây, hàm này rethrow [ApiException] thay vì trả về
  /// null khi thất bại - trường hợp cooldown (gọi lại quá sớm) mang một
  /// message thực sự hữu ích cho user, đáng hiển thị nguyên văn thay vì gộp
  /// thành lỗi chung chung.
  Future<String> getAdvice() async {
    final data = await _api.post('/consultant/advice');
    return data['advice'] as String? ?? '';
  }
}
