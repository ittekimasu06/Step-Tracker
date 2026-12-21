import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/activity_estimator.dart';
import '../../services/api_client.dart';
import '../../services/goal_notifications_service.dart';
import '../../services/profile_service.dart';
import '../../services/settings_dirty_state.dart';
import '../../theme/app_theme.dart';
import './widgets/account_settings_widget.dart';
import './widgets/appearance_settings_widget.dart';
import './widgets/goal_settings_widget.dart';
import './widgets/notification_settings_widget.dart';
import './widgets/profile_settings_widget.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _stepGoal = kDefaultStepGoal;
  int _activeTimeGoal = kDefaultActiveMinutesGoal;
  int _calorieGoal = kDefaultCalorieGoal;

  // Các toggle Notification - khác với Goals bên dưới, các toggle này có hiệu
  // lực ngay khi chạm (lưu thẳng vào SharedPreferences qua
  // GoalNotificationsService, được đọc trực tiếp bởi các kiểm tra ngưỡng mục
  // tiêu của background service) thay vì chờ nút Save toàn màn hình, giống
  // cách toggle theme của Appearance đã hoạt động trong màn hình này. Được
  // load một lần trong _loadNotificationPrefs, hoàn toàn không nằm trong
  // [_GoalsSnapshot]/[_hasUnsavedChanges].
  bool _goalReminders = true;
  bool _goalCompletedEnabled = true;

  bool _isSavingProfile = false;

  // Snapshot của lần load/lưu gần nhất mà mọi field ở trên được so sánh vào
  // để tính [_hasUnsavedChanges] - được làm mới khi load lần đầu và sau mỗi
  // lần lưu thành công. Profile (name/age/weight/height/username/v.v.) bị
  // loại trừ có chủ đích - giờ nó đã tự quản lý trong ProfileSettingsWidget
  // với nút Save inline riêng, hoàn toàn không thuộc Save toàn màn hình này.
  _GoalsSnapshot _lastSaved = const _GoalsSnapshot(
    stepGoal: kDefaultStepGoal,
    activeTimeGoal: kDefaultActiveMinutesGoal,
    calorieGoal: kDefaultCalorieGoal,
  );

  bool get _hasUnsavedChanges =>
      _stepGoal != _lastSaved.stepGoal ||
      _activeTimeGoal != _lastSaved.activeTimeGoal ||
      _calorieGoal != _lastSaved.calorieGoal;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadNotificationPrefs();
    SettingsDirtyState.instance.registerDiscardHandler(_discardChanges);
  }

  @override
  void dispose() {
    SettingsDirtyState.instance.unregisterDiscardHandler();
    super.dispose();
  }

  /// Được [SettingsDirtyState] gọi sau khi user xác nhận discard, từ
  /// leave-tab guard của [AppNavigation] - đặt lại mọi field đang theo dõi
  /// về đúng snapshot đã load/lưu gần nhất.
  void _discardChanges() {
    if (!mounted) return;
    setState(() {
      _stepGoal = _lastSaved.stepGoal;
      _activeTimeGoal = _lastSaved.activeTimeGoal;
      _calorieGoal = _lastSaved.calorieGoal;
    });
  }

  void _takeSnapshot() {
    _lastSaved = _GoalsSnapshot(
      stepGoal: _stepGoal,
      activeTimeGoal: _activeTimeGoal,
      calorieGoal: _calorieGoal,
    );
  }

  Future<void> _loadProfile() async {
    final profile = await ProfileService.instance.fetchProfile();
    if (!mounted) return;
    setState(() {
      if (profile != null) {
        _stepGoal = profile.stepGoal ?? kDefaultStepGoal;
        _activeTimeGoal = profile.activeMinutesGoal ?? kDefaultActiveMinutesGoal;
        _calorieGoal = profile.calorieGoal ?? kDefaultCalorieGoal;
      }
      _takeSnapshot();
    });
  }

  Future<void> _loadNotificationPrefs() async {
    final reminders = await GoalNotificationsService.remindersEnabled();
    final completed = await GoalNotificationsService.completedEnabled();
    if (!mounted) return;
    setState(() {
      _goalReminders = reminders;
      _goalCompletedEnabled = completed;
    });
  }

  Future<bool> _confirmDiscardDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Discard Changes?',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
            color: Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
        content: Text(
          'You have unsaved changes on this screen. Leaving now will discard them.',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(fontFamily: 'Manrope', color: AppTheme.textSecondary(ctx)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Discard',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: Theme.of(ctx).colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    // Được đồng bộ ở mỗi lần rebuild thay vì truyền qua từng callback
    // onChanged riêng lẻ ở trên - đơn giản hơn, và mỗi thay đổi field dù sao
    // cũng đã tự trigger rebuild qua setState của nó rồi. An toàn khi set
    // đồng bộ ở đây: SettingsDirtyState không có listener nào rebuild lại gì
    // một cách reactive (AppNavigation chỉ đọc .value tại thời điểm chạm),
    // nên không thể gây ra vấn đề setState-during-build.
    SettingsDirtyState.instance.value = _hasUnsavedChanges;
    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final discard = await _confirmDiscardDialog();
        if (discard && mounted) {
          SettingsDirtyState.instance.discard();
          if (context.mounted) Navigator.of(context).pop();
        }
      },
      child: Scaffold(
      // Chỉ áp dụng cho web - header vẫn là một hàng tràn viền nằm ngoài scroll view
      // (SliverConstrainedCrossAxis chỉ giới hạn chiều rộng của sliver chứ không
      // căn giữa nó - một Column riêng mới thực sự căn giữa phần nội dung bị giới hạn),
      // trong khi mobile vẫn giữ nguyên layout CustomScrollView ban đầu với
      // header là sliver đầu tiên, không thay đổi.
      body: SafeArea(
        bottom: false,
        child: kIsWeb
            ? Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1040),
                        child: CustomScrollView(
                          slivers: _buildContentSlivers(themeProvider),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader(context)),
                  ..._buildContentSlivers(themeProvider),
                ],
              ),
      ),
      ),
    );
  }

  List<Widget> _buildContentSlivers(ThemeProvider themeProvider) {
    return [
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: ProfileSettingsWidget(),
        ),
      ),
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: AccountSettingsWidget(),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: GoalSettingsWidget(
            stepGoal: _stepGoal,
            activeTimeGoal: _activeTimeGoal,
            calorieGoal: _calorieGoal,
            onStepGoalChanged: (v) => setState(() => _stepGoal = v),
            onActiveTimeChanged: (v) =>
                setState(() => _activeTimeGoal = v),
            onCalorieGoalChanged: (v) => setState(() => _calorieGoal = v),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: AppearanceSettingsWidget(
            themeMode: themeProvider.themeMode,
            onThemeModeChanged: themeProvider.setThemeMode,
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: NotificationSettingsWidget(
            goalReminders: _goalReminders,
            vibrationFeedback: _goalCompletedEnabled,
            onGoalRemindersChanged: (v) {
              setState(() => _goalReminders = v);
              GoalNotificationsService.setRemindersEnabled(v);
            },
            onVibrationChanged: (v) {
              setState(() => _goalCompletedEnabled = v);
              GoalNotificationsService.setCompletedEnabled(v);
            },
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          child: _buildDangerZone(context),
        ),
      ),
    ];
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.go(AppRoutes.activityDashboardScreen),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: AppTheme.textBright(context),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Settings',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const Spacer(),
          _isSavingProfile
              ? const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.stepsGreen,
              ),
            ),
          )
              : TextButton(
            onPressed: _hasUnsavedChanges ? _saveSettings : null,
            child: Text(
              'Save',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _hasUnsavedChanges
                    ? AppTheme.stepsGreen
                    : AppTheme.textDisabled(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerZone(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: error.withAlpha(77),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DANGER ZONE',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: error,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => _showSignOutDialog(context),
            borderRadius: BorderRadius.circular(10),
            splashColor: error.withAlpha(26),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: error.withAlpha(38),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.logout_rounded,
                      color: error,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sign Out',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: error,
                          ),
                        ),
                        Text(
                          'Sign out of your account',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 11,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textMuted(context),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 16),
          InkWell(
            onTap: () => _showResetDialog(context),
            borderRadius: BorderRadius.circular(10),
            splashColor: error.withAlpha(26),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: error.withAlpha(38),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.restart_alt_rounded,
                      color: error,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reset All Goals',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: error,
                          ),
                        ),
                        Text(
                          'Restore default step, time, and calorie targets',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 11,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textMuted(context),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 16),
          InkWell(
            onTap: () => _showDeleteAccountDialog(context),
            borderRadius: BorderRadius.circular(10),
            splashColor: error.withAlpha(26),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: error.withAlpha(38),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.delete_forever_rounded,
                      color: error,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delete Account',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: error,
                          ),
                        ),
                        Text(
                          'Permanently delete your account and all data',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 11,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textMuted(context),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 16),
          InkWell(
            onTap: () => _showCloseAppDialog(context),
            borderRadius: BorderRadius.circular(10),
            splashColor: error.withAlpha(26),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: error.withAlpha(38),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.power_settings_new_rounded,
                      color: error,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Close App',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: error,
                          ),
                        ),
                        Text(
                          'Stop background activity tracking and exit',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 11,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textMuted(context),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Chỉ lưu Goals - hai toggle Notification đã tự lưu ngay khi chạm (xem
  /// callback onChanged của chúng), giống Appearance, và Profile không còn
  /// được đụng tới ở đây nữa - nó tự quản lý trong ProfileSettingsWidget với
  /// nút Save inline riêng. Mọi field để null bên dưới sẽ không bị thay đổi
  /// ở phía server, theo quy ước partial-update của ProfileService.
  Future<void> _saveSettings() async {
    if (!_hasUnsavedChanges) return;
    setState(() => _isSavingProfile = true);

    final request = UserProfile(
      id: '',
      email: '',
      fullName: '',
      profileCompleted: true,
      stepGoal: _stepGoal,
      activeMinutesGoal: _activeTimeGoal,
      calorieGoal: _calorieGoal,
    );

    var success = true;
    try {
      await ProfileService.instance.saveProfile(request);
    } on ApiException {
      success = false;
    }

    if (!mounted) return;
    setState(() {
      _isSavingProfile = false;
      if (success) _takeSnapshot();
    });
    SettingsDirtyState.instance.value = _hasUnsavedChanges;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Settings saved successfully' : 'Failed to save settings',
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: success
            ? AppTheme.stepsGreen
            : Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showResetDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Reset Goals?',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
            color: Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
        content: Text(
          'This will restore default targets:\n• Steps: 6,000/day\n• Active time: 90 min/day\n• Calories: 500 kcal/day',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: AppTheme.textSecondary(ctx),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _stepGoal = kDefaultStepGoal;
                _activeTimeGoal = kDefaultActiveMinutesGoal;
                _calorieGoal = kDefaultCalorieGoal;
              });
              Navigator.of(ctx).pop();
            },
            child: Text(
              'Reset',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: Theme.of(ctx).colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Sign Out?',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
            color: Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
        content: Text(
          'You will be returned to the login screen.',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: AppTheme.textSecondary(ctx),
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await context.read<AuthProvider>().signOut();
              if (mounted) context.go(AppRoutes.loginScreen);
            },
            child: Text(
              'Sign Out',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: Theme.of(ctx).colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete Account?',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
            color: Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
        content: Text(
          'This action is permanent and cannot be undone. Your account and all associated data will be deleted.',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: AppTheme.textSecondary(ctx),
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _deleteAccount();
            },
            child: Text(
              'Delete',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: Theme.of(ctx).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount() async {
    final success = await context.read<AuthProvider>().deleteAccount();

    if (!mounted) return;

    if (success) {
      context.go(AppRoutes.loginScreen);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Failed to delete account. Please try again.',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showCloseAppDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Close App?',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
            color: Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
        content: Text(
          'This stops background activity tracking and exits the app. '
          'Reopening the app resumes tracking.',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: AppTheme.textSecondary(ctx),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _closeApp();
            },
            child: Text(
              'Close App',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: Theme.of(ctx).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dừng background tracking service (cùng event 'stop' mà AuthProvider gửi
  /// khi sign-out) trước khi thoát, để không có gì tiếp tục chạy sau khi
  /// user đã chủ động yêu cầu đóng app - mở lại app sau đó sẽ tự bắt đầu
  /// tracking lại (re-baselining thay vì backfill khoảng trống - xem doc của
  /// StepTracker.start), giống như bất kỳ lần khởi động mới nào khác.
  void _closeApp() {
    if (!kIsWeb && Platform.isAndroid) {
      FlutterBackgroundService().invoke('stop');
    }
    SystemNavigator.pop();
  }
}

/// Các giá trị đã load/lưu gần nhất mà dirty-check của [_SettingsScreenState]
/// so sánh với trạng thái hiện tại - xem [_SettingsScreenState._hasUnsavedChanges].
class _GoalsSnapshot {
  final int stepGoal;
  final int activeTimeGoal;
  final int calorieGoal;

  const _GoalsSnapshot({
    required this.stepGoal,
    required this.activeTimeGoal,
    required this.calorieGoal,
  });
}
