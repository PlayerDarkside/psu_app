import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/student_profile.dart';
import '../models/teacher_profile.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/push_token_service.dart';
import '../services/session_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final User user;
  final User? currentUser;

  const ProfileScreen({super.key, required this.user, this.currentUser});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late User _user;
  late User _currentUser;
  late Future<_ProfileData> profileFuture;

  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploadingAvatar = false;
  bool _isResettingPassword = false;

  bool get _isAdmin {
    final role = _user.role.toUpperCase();
    return role == 'ADMIN' || role == 'ADMINISTRATOR';
  }

  bool get _isTeacher => _user.role.toUpperCase() == 'TEACHER';

  bool get _isStudent => _user.role.toUpperCase() == 'STUDENT';

  bool get _isOwnProfile => _currentUser.id == _user.id;

  String get _visibleAvatarUrl {
    final avatarUrl = _user.avatarUrl.trim();
    if (avatarUrl.contains('/api/uploads/user-avatars/')) {
      return avatarUrl;
    }

    return '';
  }

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _currentUser = widget.currentUser ?? widget.user;
    profileFuture = _loadProfile();
  }

  Future<_ProfileData> _loadProfile() async {
    if (_isStudent) {
      return _ProfileData(
        studentProfile: await ApiService.getStudentProfile(_user.id),
      );
    }

    if (_isTeacher) {
      return _ProfileData(
        teacherProfile: await ApiService.getTeacherProfile(_user.id),
      );
    }

    return const _ProfileData();
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final file = await _imagePicker.pickImage(source: source, imageQuality: 85);
    if (!mounted || file == null) return;

    setState(() => _isUploadingAvatar = true);

    try {
      final avatarUrl = await ApiService.uploadUserAvatar(
        userId: _user.id,
        requesterId: _currentUser.id,
        fileName: file.name,
        bytes: await file.readAsBytes(),
      );
      final updatedUser = _user.copyWith(avatarUrl: avatarUrl);
      await SessionService.saveUser(updatedUser);

      if (!mounted) return;
      setState(() {
        _user = updatedUser;
        _isUploadingAvatar = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Аватарка обновлена')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось обновить аватарку')),
      );
    }
  }

  void _showAvatarSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Выбрать из галереи'),
              onTap: () {
                Navigator.pop(context);
                _pickAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Сделать фото'),
              onTap: () {
                Navigator.pop(context);
                _pickAvatar(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resetPassword() async {
    final newPassword = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _PasswordResetSheet(),
    );
    if (newPassword == null) return;

    setState(() => _isResettingPassword = true);
    try {
      final success = await ApiService.resetUserPassword(
        userId: _user.id,
        requesterId: _currentUser.id,
        newPassword: newPassword,
      );
      if (!mounted) return;
      setState(() => _isResettingPassword = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? 'Пароль обновлен' : 'Не удалось обновить пароль',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isResettingPassword = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось обновить пароль')),
      );
    }
  }

  Future<void> _logout() async {
    await PushTokenService.stop();
    await SessionService.clear();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_isOwnProfile ? 'Профиль' : 'Профиль пользователя'),
      ),
      body: FutureBuilder<_ProfileData>(
        future: profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final profileData = snapshot.data ?? const _ProfileData();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _ProfileAvatar(
                  avatarUrl: _visibleAvatarUrl,
                  initials: _initials(_user.name),
                  isUploading: _isUploadingAvatar,
                  onTap: _isOwnProfile && !_isUploadingAvatar
                      ? _showAvatarSourceSheet
                      : null,
                ),
                const SizedBox(height: 18),
                Text(
                  _user.name,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  _user.role,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 28),
                _ProfileInfoCard(rows: _buildProfileRows(profileData)),
                if (_isOwnProfile) ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _isResettingPassword ? null : _resetPassword,
                      icon: _isResettingPassword
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_reset_rounded),
                      label: const Text(
                        'Сбросить пароль',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text(
                        'Выйти из аккаунта',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.error,
                        foregroundColor: colorScheme.onError,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  List<_ProfileInfoRowData> _buildProfileRows(_ProfileData profileData) {
    final rows = <_ProfileInfoRowData>[
      _ProfileInfoRowData('Email', _user.email),
    ];

    if (_isAdmin) {
      return rows;
    }

    if (_isTeacher) {
      rows.add(
        _ProfileInfoRowData(
          'Институт/факультет',
          _notEmpty(profileData.teacherProfile?.department),
        ),
      );
      return rows;
    }

    if (_isStudent) {
      rows.addAll([
        _ProfileInfoRowData(
          'Институт/факультет',
          _notEmpty(profileData.studentProfile?.faculty),
        ),
        _ProfileInfoRowData(
          'Группа',
          _notEmpty(profileData.studentProfile?.groupName),
        ),
        _ProfileInfoRowData(
          'Курс',
          profileData.studentProfile == null
              ? 'Не указано'
              : profileData.studentProfile!.course.toString(),
        ),
      ]);
    }

    return rows;
  }

  String _notEmpty(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Не указано';
    }

    return value.trim();
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.trim().isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return '?';
    }

    final first = parts.first.substring(0, 1).toUpperCase();
    if (parts.length == 1) {
      return first;
    }

    return '$first${parts[1].substring(0, 1).toUpperCase()}';
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String avatarUrl;
  final String initials;
  final bool isUploading;
  final VoidCallback? onTap;

  const _ProfileAvatar({
    required this.avatarUrl,
    required this.initials,
    required this.isUploading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.8),
              ),
            ),
            child: CircleAvatar(
              radius: 55,
              backgroundColor: colorScheme.primary,
              backgroundImage:
                  avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
              child: _buildAvatarChild(colorScheme),
            ),
          ),
          Positioned(
            right: 2,
            bottom: 2,
            child: onTap == null
                ? const SizedBox.shrink()
                : Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.surface, width: 3),
                    ),
                    child: Icon(
                      Icons.photo_camera_rounded,
                      size: 18,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget? _buildAvatarChild(ColorScheme colorScheme) {
    if (isUploading) {
      return CircularProgressIndicator(color: colorScheme.onPrimary);
    }
    if (avatarUrl.isNotEmpty) {
      return null;
    }

    return Text(
      initials,
      style: TextStyle(
        color: colorScheme.onPrimary,
        fontSize: 34,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _PasswordResetSheet extends StatefulWidget {
  const _PasswordResetSheet();

  @override
  State<_PasswordResetSheet> createState() => _PasswordResetSheetState();
}

class _PasswordResetSheetState extends State<_PasswordResetSheet> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorText;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _passwordController.text.trim();
    final confirmation = _confirmController.text.trim();

    if (password.length < 6) {
      setState(() => _errorText = 'Пароль должен быть не короче 6 символов');
      return;
    }

    if (password != confirmation) {
      setState(() => _errorText = 'Пароли не совпадают');
      return;
    }

    Navigator.pop(context, password);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Сброс пароля',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Новый пароль',
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              obscureText: _obscurePassword,
              decoration: const InputDecoration(labelText: 'Повторите пароль'),
              onSubmitted: (_) => _submit(),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Сохранить пароль'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileInfoCard extends StatelessWidget {
  final List<_ProfileInfoRowData> rows;

  const _ProfileInfoCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.18 : 0.04,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            _ProfileInfoRow(row: rows[i]),
            if (i != rows.length - 1)
              Divider(
                height: 28,
                color: colorScheme.outlineVariant.withValues(alpha: 0.75),
              ),
          ],
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final _ProfileInfoRowData row;

  const _ProfileInfoRow({required this.row});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            row.label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: Text(
            row.value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileInfoRowData {
  final String label;
  final String value;

  const _ProfileInfoRowData(this.label, this.value);
}

class _ProfileData {
  final StudentProfile? studentProfile;
  final TeacherProfile? teacherProfile;

  const _ProfileData({this.studentProfile, this.teacherProfile});
}
