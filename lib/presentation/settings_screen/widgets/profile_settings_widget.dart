import 'package:flutter/material.dart';

import '../../../services/api_client.dart';
import '../../../services/profile_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/avatar_circle.dart';
import 'avatar_picker_dialog.dart';

/// Thẻ Profile trong Settings - tự quản lý, khác với mọi section khác trên
/// màn hình này: nó tự fetch và lưu dữ liệu của mình trực tiếp qua
/// [ProfileService] thay vì là một controlled widget được [SettingsScreen]
/// cha truyền dữ liệu vào rồi lưu qua nút Save toàn màn hình đó.
/// Khi thu gọn hiển thị avatar + username + EDIT; chạm EDIT mở rộng thành
/// form đầy đủ với nút SAVE riêng, chỉ bật khi có gì đó thực sự thay đổi.
/// Gender được hiển thị nhưng không bao giờ chỉnh sửa được ở đây - app này
/// chưa từng có trình chỉnh gender phía Settings, chỉ có lựa chọn một lần
/// duy nhất lúc profile-setup.
class ProfileSettingsWidget extends StatefulWidget {
  const ProfileSettingsWidget({super.key});

  @override
  State<ProfileSettingsWidget> createState() => _ProfileSettingsWidgetState();
}

class _ProfileSettingsWidgetState extends State<ProfileSettingsWidget>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  bool _loading = true;
  bool _saving = false;
  String? _errorMessage;
  UserProfile? _profile;
  String? _avatarId;

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _ageController;
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  late final TextEditingController _descriptionController;

  // Điều khiển trực tiếp quá trình chuyển đổi collapsed<->expanded (0 =
  // collapsed, 1 = expanded) thay vì dựa vào các controller riêng cho từng
  // entry của AnimatedSwitcher - xem doc của _buildAnimatedCard để biết lý
  // do: để animation đóng được sắp xếp đúng trình tự, cần biết chính xác giá
  // trị đang di chuyển theo hướng nào và điều khiển opacity của cả hai
  // children từ cùng một con số duy nhất, trong khi phải vật lộn với cơ chế
  // forward/reverse nội bộ (và không được tài liệu hóa đầy đủ) của
  // AnimatedSwitcher khiến việc làm đúng mà không nhìn thấy gì trở nên dễ vỡ.
  late final AnimationController _expandController;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _nameController = TextEditingController();
    _usernameController = TextEditingController();
    _ageController = TextEditingController();
    _weightController = TextEditingController();
    _heightController = TextEditingController();
    _descriptionController = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _expandController.dispose();
    _nameController.dispose();
    _usernameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final profile = await ProfileService.instance.fetchProfile();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _resetFieldsFromProfile();
      _loading = false;
    });
  }

  void _resetFieldsFromProfile() {
    final p = _profile;
    _nameController.text = p?.fullName ?? '';
    _usernameController.text = p?.username ?? '';
    _ageController.text = p?.age?.toString() ?? '';
    _weightController.text = p?.weightKg?.toStringAsFixed(1) ?? '';
    _heightController.text = p?.heightCm?.toStringAsFixed(0) ?? '';
    _descriptionController.text = p?.description ?? '';
    _avatarId = p?.avatarId;
  }

  bool get _hasChanges {
    final p = _profile;
    if (p == null) return false;
    return _nameController.text.trim() != p.fullName ||
        _usernameController.text.trim() != (p.username ?? '') ||
        _ageController.text.trim() != (p.age?.toString() ?? '') ||
        _weightController.text.trim() != (p.weightKg?.toStringAsFixed(1) ?? '') ||
        _heightController.text.trim() != (p.heightCm?.toStringAsFixed(0) ?? '') ||
        _descriptionController.text.trim() != (p.description ?? '') ||
        (_avatarId ?? 'default') != (p.avatarId ?? 'default');
  }

  // Cơ chế phát hiện chạm-ra-ngoài của TapRegion lắng nghe sự kiện pointer-down
  // trên toàn cục, chứ không chỉ trong subtree riêng của widget này - một
  // thao tác chạm bên trong Dialog của avatar picker (một route/overlay
  // riêng) vẫn được tính là "ra ngoài" và nếu không chặn lại sẽ làm thẻ thu
  // gọn và bỏ các thay đổi trong khi picker đang mở. Được chặn trong suốt
  // thời gian dialog đó còn hiển thị.
  bool _pickerOpen = false;

  void _startEditing() {
    setState(() => _expanded = true);
    _expandController.forward();
  }

  void _cancelEditing() {
    if (_pickerOpen) return;
    setState(() {
      _resetFieldsFromProfile();
      _expanded = false;
      _errorMessage = null;
    });
    _expandController.reverse();
  }

  Future<void> _pickAvatar() async {
    _pickerOpen = true;
    final selected = await showAvatarPickerDialog(context, currentAvatarId: _avatarId);
    _pickerOpen = false;
    if (selected != null) {
      setState(() => _avatarId = selected);
    }
  }

  Future<void> _save() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      setState(() => _errorMessage = 'Username is required');
      return;
    }

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    final updated = UserProfile(
      id: _profile?.id ?? '',
      email: _profile?.email ?? '',
      username: username,
      fullName: _nameController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      avatarId: _avatarId ?? 'default',
      age: int.tryParse(_ageController.text.trim()),
      weightKg: double.tryParse(_weightController.text.trim()),
      heightCm: double.tryParse(_heightController.text.trim()),
      gender: _profile?.gender,
      profileCompleted: _profile?.profileCompleted ?? true,
      stepGoal: _profile?.stepGoal,
      activeMinutesGoal: _profile?.activeMinutesGoal,
      calorieGoal: _profile?.calorieGoal,
    );

    try {
      await ProfileService.instance.saveProfile(updated);
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _saving = false;
        _expanded = false;
      });
      _expandController.reverse();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMessage = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.overlay(context, 15), width: 1),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return TapRegion(
      enabled: _expanded,
      onTapOutside: (_) => _cancelEditing(),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.overlay(context, 15), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderRow(),
            const SizedBox(height: 12),
            _buildAnimatedCard(),
          ],
        ),
      ),
    );
  }

  /// Điều khiển nội dung và kích thước collapsed<->expanded của thẻ trực
  /// tiếp từ giá trị của [_expandController] (0=collapsed, 1=expanded) -
  /// không dùng AnimatedSwitcher. Mở ra chạy một crossfade đồng thời đơn
  /// giản. Đóng lại được cố ý sắp xếp theo trình tự: nội dung expanded mờ
  /// dần khi giá trị giảm từ 1.0 xuống 0.55, sau đó - chỉ khi nó đã biến mất
  /// hoàn toàn - nội dung collapsed (username) mới hiện dần khi giá trị giảm
  /// tiếp từ 0.45 xuống 0.0, với một khoảng trống nhỏ quanh điểm giữa mà
  /// không nội dung nào được render. Chỉ một trong hai nội dung thực sự được
  /// build tại một thời điểm (không xếp chồng cả hai ở các mức opacity khác
  /// nhau), nên không có khả năng nội dung sắp hiện bị che khuất bởi nội
  /// dung cũ đang mờ dần nhưng chưa biến mất hẳn - đây chính là kiểu lỗi
  /// khiến hai lần thử trước đó (kết hợp curve thông qua các animation
  /// riêng cho từng entry của AnimatedSwitcher) không thực sự hiện ra hiệu
  /// ứng fade in nào, dù tính toán trên giấy trông có vẻ đúng.
  ///
  /// Avatar là phần duy nhất được loại trừ khỏi toàn bộ cơ chế này: nó là
  /// phần tử duy nhất có vị trí và kích thước không đổi giữa hai layout, nên
  /// nó được build một lần, nằm hoàn toàn ngoài phần animated, luôn hiển thị
  /// và giữ nguyên vị trí suốt thời gian thay vì mờ đi rồi hiện lại cùng mọi
  /// thứ khác. Chỉ có badge edit của nó (chỉ có khi expanded) vẫn fade cùng
  /// phần còn lại của nội dung expanded.
  Widget _buildAnimatedCard() {
    return AnimatedBuilder(
      animation: _expandController,
      builder: (context, _) {
        final t = _expandController.value;
        final double expandedOpacity;
        final double collapsedOpacity;
        final bool showExpanded;
        if (_expanded) {
          expandedOpacity = t;
          collapsedOpacity = 1 - t;
          showExpanded = true;
        } else {
          expandedOpacity = ((t - 0.55) / 0.45).clamp(0.0, 1.0);
          collapsedOpacity = ((0.45 - t) / 0.45).clamp(0.0, 1.0);
          showExpanded = t > 0.45;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildAvatarArea(
                  showEditBadge: showExpanded,
                  badgeOpacity: expandedOpacity,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: showExpanded
                      ? Opacity(
                          opacity: expandedOpacity,
                          child: _GlassTextField(
                            controller: _nameController,
                            label: 'Full Name',
                            keyboardType: TextInputType.name,
                            onChanged: (_) => setState(() {}),
                          ),
                        )
                      : Opacity(
                          opacity: collapsedOpacity,
                          child: Text(
                            _profile?.username ?? '',
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: showExpanded
                  ? Opacity(
                      opacity: expandedOpacity,
                      child: _buildExpandedFormRest(),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAvatarArea({required bool showEditBadge, required double badgeOpacity}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AvatarCircle(avatarId: _avatarId, displayName: _nameController.text, size: 56),
        if (showEditBadge)
          Positioned(
            right: -2,
            bottom: -2,
            child: Opacity(
              opacity: badgeOpacity,
              child: GestureDetector(
                onTap: _pickAvatar,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.stepsGreen,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.surface,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.edit,
                    size: 12,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.black
                        : Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeaderRow() {
    return Row(
      children: [
        _sectionLabel(context, 'PROFILE'),
        const Spacer(),
        if (_saving)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else
          TextButton(
            onPressed: _expanded ? (_hasChanges ? _save : null) : _startEditing,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              _expanded ? 'SAVE' : 'EDIT',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _expanded && !_hasChanges
                    ? AppTheme.textDisabled(context)
                    : AppTheme.stepsGreen,
                letterSpacing: 0.5,
              ),
            ),
          ),
      ],
    );
  }

  /// Toàn bộ nội dung của form expanded nằm bên dưới hàng đầu tiên (hàng đó
  /// nằm trong [_buildAnimatedCard] cùng với avatar cố định) - gồm Username,
  /// Age/Weight/Height, Gender, Description, và thông báo lỗi nếu có.
  Widget _buildExpandedFormRest() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GlassTextField(
            controller: _usernameController,
            label: 'Username',
            keyboardType: TextInputType.text,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _GlassTextField(
                  controller: _ageController,
                  label: 'Age',
                  suffix: 'yrs',
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _GlassTextField(
                  controller: _weightController,
                  label: 'Weight',
                  suffix: 'kg',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _GlassTextField(
                  controller: _heightController,
                  label: 'Height',
                  suffix: 'cm',
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildGenderDisplay(),
          const SizedBox(height: 12),
          _GlassTextField(
            controller: _descriptionController,
            label: 'Description',
            keyboardType: TextInputType.multiline,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 12,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGenderDisplay() {
    final gender = _profile?.gender;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.overlay(context, 10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.overlay(context, 20), width: 1),
      ),
      child: Row(
        children: [
          Text(
            'Gender',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 12,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const Spacer(),
          Text(
            gender?.isNotEmpty == true ? gender! : 'Not set',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

}

Widget _sectionLabel(BuildContext context, String text) {
  return Text(
    text,
    style: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppTheme.textSecondary(context),
      letterSpacing: 1.2,
    ),
  );
}

class _GlassTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? suffix;
  final TextInputType keyboardType;
  final int maxLines;
  final ValueChanged<String> onChanged;

  const _GlassTextField({
    required this.controller,
    required this.label,
    this.suffix,
    required this.keyboardType,
    this.maxLines = 1,
    required this.onChanged,
  });

  @override
  State<_GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<_GlassTextField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: _focused
            ? AppTheme.overlay(context, 20)
            : AppTheme.overlay(context, 10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focused
              ? AppTheme.stepsGreen.withAlpha(128)
              : AppTheme.overlay(context, 20),
          width: 1,
        ),
      ),
      child: Focus(
        onFocusChange: (f) => setState(() => _focused = f),
        child: TextField(
          controller: widget.controller,
          keyboardType: widget.keyboardType,
          maxLines: widget.maxLines,
          onChanged: widget.onChanged,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            labelText: widget.label,
            labelStyle: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 12,
              color: _focused
                  ? AppTheme.stepsGreen
                  : AppTheme.textSecondary(context),
            ),
            suffixText: widget.suffix,
            suffixStyle: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 12,
              color: AppTheme.textSecondary(context),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        ),
      ),
    );
  }
}
