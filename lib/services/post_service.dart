import 'api_client.dart';

/// Các post chia sẻ tiến độ trên Connect tab - mô phỏng chính xác pattern của
/// [FriendService] (singleton, response dạng `Map<String, dynamic>` thô, unwrap
/// list theo named-key, để `ApiException` propagate cho caller tự bắt).
class PostService {
  static PostService? _instance;
  static PostService get instance => _instance ??= PostService._();
  PostService._();

  final _api = ApiClient.instance;

  /// Chia sẻ số bước/phút hoạt động/calo hiện tại của hôm nay (cùng goals của hôm nay)
  /// dưới dạng một snapshot đóng băng - [calorieCount] là giá trị duy nhất backend
  /// không tự tính được (xem doc của `PostCreateRequest` ở backend), nên được truyền
  /// từ đây bằng đúng con số đang hiển thị trên dashboard tại thời điểm share.
  Future<Map<String, dynamic>> createPost({required int calorieCount}) async {
    return _api.post('/posts', data: {'calorieCount': calorieCount});
  }

  Future<List<Map<String, dynamic>>> getFeed({int page = 0}) async {
    final data = await _api.get('/posts/feed?page=$page');
    return List<Map<String, dynamic>>.from(data['posts'] as List? ?? const []);
  }

  Future<void> likePost(String postId) async {
    await _api.post('/posts/$postId/like');
  }

  Future<void> unlikePost(String postId) async {
    await _api.delete('/posts/$postId/like');
  }
}
