import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart' show supabase, themeNotifier;
import '../models/profile.dart';
import '../providers/profile_providers.dart';
import '../providers/service_providers.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String? _avatarUrl;
  bool? _isAdmin;
  String? _email;
  bool _loading = true;
  bool _uploadingAvatar = false;
  String? _loadError;
  bool _seeded = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _seedFrom(Profile? profile) {
    if (_seeded) return;
    final user = supabase.auth.currentUser;
    _email = user?.email;
    if (profile != null) {
      _nameCtrl.text = profile.fullName ?? '';
      _phoneCtrl.text = profile.phone ?? '';
      _avatarUrl = profile.avatarUrl;
      _isAdmin = profile.isAdmin;
    }
    _loading = false;
    _seeded = true;
  }

  Future<void> _uploadAvatar() async {
    final file = await ref.read(imageServiceProvider).pickSingle();
    if (file == null) return;

    setState(() => _uploadingAvatar = true);
    try {
      final uid = AuthSession.requireId();
      final urls = await ref.read(imageServiceProvider).uploadAll([file], uid);
      final newAvatarUrl = urls.first;

      await supabase
          .from('profiles')
          .update({'avatar_url': newAvatarUrl})
          .eq('id', uid);
      if (!mounted) return;
      setState(() => _avatarUrl = newAvatarUrl);
      showSuccessSnack(context, 'Profile picture updated');
      ref.invalidate(profileProvider);
    } catch (error) {
      if (mounted) {
        showErrorSnack(context, 'Could not upload photo. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _saveProfile() async {
    final uid = AuthSession.requireId();
    try {
      await supabase
          .from('profiles')
          .update({
            'full_name': _nameCtrl.text.trim(),
            'phone': _phoneCtrl.text.trim(),
          })
          .eq('id', uid);
      if (mounted) showSuccessSnack(context, 'Profile details saved');
      ref.invalidate(profileProvider);
    } catch (error) {
      if (mounted) showErrorSnack(context, 'Could not save. Please try again.');
    }
  }

  Future<void> _sendPasswordResetEmail() async {
    if (_email == null) return;
    try {
      await supabase.auth.resetPasswordForEmail(
        _email!,
        redirectTo: kIsWeb ? Uri.base.origin : null,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Email sent'),
          content: Text(
            'A password reset link has been sent to $_email. '
            'Please check your inbox.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted)
        showErrorSnack(context, 'Could not send reset email: $error');
    }
  }

  Future<void> _changeTheme(ThemeMode mode) async {
    themeNotifier.value = mode;
    final prefs = await SharedPreferences.getInstance();
    switch (mode) {
      case ThemeMode.light:
        await prefs.setString('app_theme', 'light');
      case ThemeMode.dark:
        await prefs.setString('app_theme', 'dark');
      case ThemeMode.system:
        await prefs.remove('app_theme');
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    profileAsync.whenData(_seedFrom);

    if (profileAsync.hasError) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: const Text('My Profile'),
        ),
        body: AppErrorState(
          message: profileAsync.error.toString(),
          onRetry: () {
            setState(() {
              _loading = true;
              _seeded = false;
            });
            ref.invalidate(profileProvider);
          },
        ),
      );
    }

    if (_loading) {
      return const Scaffold(body: AppLoading());
    }

    final scheme = context.colors;
    final text = context.texts;

    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: const Text('My Profile'),
        ),
        body: AppErrorState(
          message: _loadError,
          onRetry: () {
            setState(() {
              _loading = true;
              _seeded = false;
            });
            ref.invalidate(profileProvider);
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('My Profile'),
      ),
      body: AppContent(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Stack(
                  children: [
                    AppAvatar(
                      name: _nameCtrl.text,
                      imageProvider: _avatarUrl == null
                          ? null
                          : CachedNetworkImageProvider(_avatarUrl!),
                      radius: 50,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: scheme.primary,
                        child: _uploadingAvatar
                            ? Padding(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                child: CircularProgressIndicator(
                                  color: scheme.onPrimary,
                                  strokeWidth: 2,
                                ),
                              )
                            : IconButton(
                                tooltip: 'Change profile photo',
                                icon: Icon(
                                  Icons.camera_alt,
                                  size: 18,
                                  color: scheme.onPrimary,
                                ),
                                onPressed: _uploadAvatar,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppSurfaceCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Email address'),
                  subtitle: Text(_email ?? ''),
                  trailing: _isAdmin == true
                      ? AppStatusChip(
                          label: 'ADMIN',
                          tone: AppStatusTone.info,
                          icon: Icons.shield_outlined,
                        )
                      : null,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppSurfaceCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('App theme'),
                  subtitle: const Text('Light, dark, or match the system'),
                  trailing: DropdownButton<ThemeMode>(
                    value: themeNotifier.value,
                    underline: const SizedBox.shrink(),
                    onChanged: (mode) {
                      if (mode != null) _changeTheme(mode);
                    },
                    items: [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.brightness_auto,
                              size: 18,
                              color: context.colors.onSurface,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            const Text('System'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.light_mode,
                              size: 18,
                              color: context.colors.onSurface,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            const Text('Light'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.dark_mode,
                              size: 18,
                              color: context.colors.onSurface,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            const Text('Dark'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppSectionHeader(title: 'Your details'),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone number'),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _saveProfile,
                  child: const Text('Save details'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.lock_outline),
                  onPressed: _sendPasswordResetEmail,
                  label: const Text('Send password reset email'),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Signed in as ${_email ?? 'unknown'}',
                style: text.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
