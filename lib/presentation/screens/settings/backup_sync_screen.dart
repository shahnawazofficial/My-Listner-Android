import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:go_router/go_router.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/extensions/context_extension.dart';
import 'package:my_listener/data/database/app_database.dart';
import 'package:my_listener/data/database/database_provider.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';
import 'package:my_listener/core/services/supabase_service.dart';
import 'package:my_listener/core/services/sync_service.dart';

class BackupSyncScreen extends ConsumerStatefulWidget {
  const BackupSyncScreen({super.key});

  @override
  ConsumerState<BackupSyncScreen> createState() => _BackupSyncScreenState();
}

class _BackupSyncScreenState extends ConsumerState<BackupSyncScreen> {
  bool _isLoading = true;
  bool _isSyncing = false;
  bool _isOnline = false;
  bool _isLoggedIn = false;
  DateTime? _lastSyncTime;
  int _pendingCount = 0;
  int _syncedCount = 0;
  double _storageMB = 0.0;

  // Auth form states
  bool _isRegisterMode = false;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _authLoading = false;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _loadSyncData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadSyncData() async {
    setState(() => _isLoading = true);
    final db = ref.read(databaseProvider);
    final cloud = ref.read(supabaseServiceProvider);
    final prefs = ref.read(sharedPreferencesProvider);

    // Get table counts
    int pending = 0;
    int synced = 0;

    try {
      final entriesPending = await (db.select(db.diaryEntries)..where((t) => t.syncStatus.equals('pending'))).get();
      final entriesSynced = await (db.select(db.diaryEntries)..where((t) => t.syncStatus.equals('synced'))).get();
      pending += entriesPending.length;
      synced += entriesSynced.length;

      final attachmentsPending = await (db.select(db.attachments)..where((t) => t.syncStatus.equals('pending'))).get();
      final attachmentsSynced = await (db.select(db.attachments)..where((t) => t.syncStatus.equals('synced'))).get();
      pending += attachmentsPending.length;
      synced += attachmentsSynced.length;

      final tagsPending = await (db.select(db.tags)..where((t) => t.syncStatus.equals('pending'))).get();
      final tagsSynced = await (db.select(db.tags)..where((t) => t.syncStatus.equals('synced'))).get();
      pending += tagsPending.length;
      synced += tagsSynced.length;

      final booksPending = await (db.select(db.books)..where((t) => t.syncStatus.equals('pending'))).get();
      final booksSynced = await (db.select(db.books)..where((t) => t.syncStatus.equals('synced'))).get();
      pending += booksPending.length;
      synced += booksSynced.length;

      final chaptersPending = await (db.select(db.bookChapters)..where((t) => t.syncStatus.equals('pending'))).get();
      final chaptersSynced = await (db.select(db.bookChapters)..where((t) => t.syncStatus.equals('synced'))).get();
      pending += chaptersPending.length;
      synced += chaptersSynced.length;
    } catch (_) {}

    // Get storage size
    double sizeMB = 0.0;
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(appDir.path, 'attachments'));
      if (dir.existsSync()) {
        int bytes = 0;
        await for (final file in dir.list(recursive: true)) {
          if (file is File) bytes += await file.length();
        }
        sizeMB = bytes / (1024 * 1024);
      }
    } catch (_) {}

    final online = await cloud.hasInternet();
    final loggedIn = await cloud.isLoggedIn();
    final lastSyncStr = prefs.getString('last_sync_time');

    if (mounted) {
      setState(() {
        _pendingCount = pending;
        _syncedCount = synced;
        _storageMB = sizeMB;
        _isOnline = online;
        _isLoggedIn = loggedIn;
        _lastSyncTime = lastSyncStr != null ? DateTime.tryParse(lastSyncStr) : null;
        _isLoading = false;
      });
    }
  }

  Future<void> _triggerSyncNow() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    
    final syncService = ref.read(syncServiceProvider);
    await syncService.triggerSync();
    
    await _loadSyncData();
    if (mounted) {
      setState(() => _isSyncing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Sync completed!'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _triggerRestoreNow() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    
    try {
      final syncService = ref.read(syncServiceProvider);
      await syncService.restoreData();
      await _loadSyncData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Restore completed successfully! 📥'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restore failed: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _handleEmailAuth() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _authLoading = true;
      _authError = null;
    });

    final cloud = ref.read(supabaseServiceProvider);
    try {
      if (_isRegisterMode) {
        await cloud.signUp(
          email: _emailController.text,
          password: _passwordController.text,
          name: _nameController.text,
        );
      } else {
        await cloud.login(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      // Success: refresh screen
      await _loadSyncData();
      _triggerSyncNow(); // Sync immediately after login
    } catch (e) {
      setState(() {
        _authError = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _authLoading = false);
      }
    }
  }

  Future<void> _handleGoogleAuth() async {
    setState(() {
      _authLoading = true;
      _authError = null;
    });

    final cloud = ref.read(supabaseServiceProvider);
    try {
      final success = await cloud.signInWithGoogle();
      if (success) {
        // Wait briefly for OAuth redirect callback (simulated or real callback handles it)
        await _loadSyncData();
      }
    } catch (e) {
      setState(() {
        _authError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _authLoading = false);
      }
    }
  }

  Future<void> _handleLogout() async {
    final cloud = ref.read(supabaseServiceProvider);
    await cloud.logout();
    await _loadSyncData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0C1327) : Colors.grey[50],
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0C1327) : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: isDark ? Colors.white : Colors.black87),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Backup & Sync',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status card
                  _buildStatusCard(isDark),
                  const SizedBox(height: 24),

                  if (_isLoggedIn) ...[
                    // Sync statistics
                    _buildStatsCard(isDark),
                    const SizedBox(height: 24),

                    // Sync action button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: _isSyncing ? null : _triggerSyncNow,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: _isSyncing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync_rounded),
                        label: Text(
                          _isSyncing ? 'Syncing...' : 'Sync Now',
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Restore action button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton.icon(
                        onPressed: _isSyncing ? null : _triggerRestoreNow,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: _isSyncing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.download_rounded),
                        label: Text(
                          _isSyncing ? 'Restoring...' : 'Restore Data',
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Logout option
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton.icon(
                        onPressed: _handleLogout,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text(
                          'Disconnect Account',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Auth Form
                    _buildAuthCard(isDark),
                  ],
                ],
              ),
            ),
    );
  }

  // ─── STATUS CARD ───────────────────────────────────────────────────────────

  Widget _buildStatusCard(bool isDark) {
    String statusTitle = 'Offline Mode';
    String statusSubtitle = 'Data is saved locally on your device.';
    Color badgeColor = Colors.grey;
    IconData statusIcon = Icons.cloud_off_rounded;

    if (_isLoggedIn) {
      if (_isOnline) {
        statusTitle = 'Connected & Synced';
        statusSubtitle = 'All changes are automatically backing up.';
        badgeColor = Colors.green;
        statusIcon = Icons.cloud_done_rounded;
      } else {
        statusTitle = 'Waiting for Connection';
        statusSubtitle = 'Sync will resume when internet is available.';
        badgeColor = Colors.amber;
        statusIcon = Icons.cloud_queue_rounded;
      }
    }

    final userEmail = ref.read(supabaseServiceProvider).currentUser?.email;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2D50) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(20) : Colors.grey[200]!,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 30 : 10),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: badgeColor.withAlpha(30),
              shape: BoxShape.circle,
            ),
            child: Icon(statusIcon, color: badgeColor, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusTitle,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isLoggedIn && userEmail != null ? '$userEmail\n$statusSubtitle' : statusSubtitle,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    color: isDark ? Colors.white60 : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── STATS CARD ────────────────────────────────────────────────────────────

  Widget _buildStatsCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2D50) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(20) : Colors.grey[200]!,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 30 : 10),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sync Summary',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const Divider(height: 24, thickness: 1),
          _buildStatRow('Pending Uploads', '$_pendingCount items', _pendingCount > 0 ? Colors.amber : Colors.grey),
          const SizedBox(height: 12),
          _buildStatRow('Synced Cloud Items', '$_syncedCount items', Colors.green),
          const SizedBox(height: 12),
          _buildStatRow('Storage Used', '${_storageMB.toStringAsFixed(2)} MB', Colors.blue),
          const SizedBox(height: 12),
          _buildStatRow(
            'Last Backup',
            _lastSyncTime != null ? _formatDateTime(_lastSyncTime!) : 'Never',
            Colors.grey,
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: color,
          ),
        ),
      ],
    );
  }

  // ─── AUTHENTICATION CARD ───────────────────────────────────────────────────

  Widget _buildAuthCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2D50) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(20) : Colors.grey[200]!,
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isRegisterMode ? 'Create Cloud Account' : 'Connect to Cloud Backup',
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isRegisterMode
                  ? 'Sign up to keep your journal entries securely backed up in the cloud.'
                  : 'Log in to sync your entries, photos, and drawings across all your devices.',
              style: TextStyle(
                fontFamily: 'Nunito',
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),

            if (_authError != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _authError!,
                        style: const TextStyle(color: Colors.red, fontFamily: 'Nunito', fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (_isRegisterMode) ...[
              TextFormField(
                controller: _nameController,
                style: const TextStyle(fontFamily: 'Nunito'),
                decoration: _inputDecoration('Full Name', Icons.person_outline, isDark),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter name' : null,
              ),
              const SizedBox(height: 16),
            ],

            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(fontFamily: 'Nunito'),
              decoration: _inputDecoration('Email Address', Icons.email_outlined, isDark),
              validator: (val) => val == null || !val.contains('@') ? 'Please enter valid email' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _passwordController,
              obscureText: true,
              style: const TextStyle(fontFamily: 'Nunito'),
              decoration: _inputDecoration('Password', Icons.lock_outline, isDark),
              validator: (val) => val == null || val.length < 6 ? 'Password must be at least 6 characters' : null,
            ),
            const SizedBox(height: 20),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _authLoading ? null : _handleEmailAuth,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _authLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        _isRegisterMode ? 'Sign Up' : 'Log In',
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Google OAuth Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton(
                onPressed: _authLoading ? null : _handleGoogleAuth,
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? Colors.white : Colors.black87,
                  side: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/google_logo.png', // Fallback or direct icon
                      height: 24,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.g_mobiledata, size: 28),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Continue with Google',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Toggle mode
            Center(
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _isRegisterMode = !_isRegisterMode;
                    _authError = null;
                  });
                },
                child: Text(
                  _isRegisterMode ? 'Already have an account? Log In' : 'Create an account instead',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon, bool isDark) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w500),
      prefixIcon: Icon(icon, color: Colors.grey),
      filled: true,
      fillColor: isDark ? const Color(0xFF0C1327) : Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  // ─── HELPER FORMATTING ─────────────────────────────────────────────────────

  String _formatDateTime(DateTime dt) {
    final month = _monthName(dt.month);
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$month ${dt.day}, $hour:$minute';
  }

  String _monthName(int m) {
    const names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return names[m - 1];
  }
}
