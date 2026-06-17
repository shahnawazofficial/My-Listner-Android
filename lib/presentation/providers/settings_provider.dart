import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

class AppSettings {
  final String moodStyle; // 'default', 'kawaii', 'neon', 'classic'
  final bool notificationsEnabled;
  final String notificationTime; // '20:00' (HH:mm)
  final String firstDayOfWeek; // 'auto', 'sunday', 'monday', 'saturday'
  final String dateFormat; // 'dd MMM, yyyy', 'dd/MM/yyyy', 'MM/dd/yyyy', 'yyyy-MM-dd', 'MMM dd, yyyy'
  final String timeFormat; // 'default', '12h', '24h'
  final bool attachmentTimeReminder;
  final bool skipMoodSelectionPage;
  final bool keepPreviousBackground;
  final bool keepPreviousTemplate;
  final bool showOnThisDay;
  final String language; // 'en', 'es', 'fr', 'de', 'hi'

  const AppSettings({
    required this.moodStyle,
    required this.notificationsEnabled,
    required this.notificationTime,
    required this.firstDayOfWeek,
    required this.dateFormat,
    required this.timeFormat,
    required this.attachmentTimeReminder,
    required this.skipMoodSelectionPage,
    required this.keepPreviousBackground,
    required this.keepPreviousTemplate,
    required this.showOnThisDay,
    required this.language,
  });

  AppSettings copyWith({
    String? moodStyle,
    bool? notificationsEnabled,
    String? notificationTime,
    String? firstDayOfWeek,
    String? dateFormat,
    String? timeFormat,
    bool? attachmentTimeReminder,
    bool? skipMoodSelectionPage,
    bool? keepPreviousBackground,
    bool? keepPreviousTemplate,
    bool? showOnThisDay,
    String? language,
  }) {
    return AppSettings(
      moodStyle: moodStyle ?? this.moodStyle,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationTime: notificationTime ?? this.notificationTime,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
      dateFormat: dateFormat ?? this.dateFormat,
      timeFormat: timeFormat ?? this.timeFormat,
      attachmentTimeReminder: attachmentTimeReminder ?? this.attachmentTimeReminder,
      skipMoodSelectionPage: skipMoodSelectionPage ?? this.skipMoodSelectionPage,
      keepPreviousBackground: keepPreviousBackground ?? this.keepPreviousBackground,
      keepPreviousTemplate: keepPreviousTemplate ?? this.keepPreviousTemplate,
      showOnThisDay: showOnThisDay ?? this.showOnThisDay,
      language: language ?? this.language,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier(this._prefs) : super(_loadInitialSettings(_prefs));

  final SharedPreferences _prefs;

  // Keys
  static const String _keyMoodStyle = 'settings_mood_style';
  static const String _keyNotificationsEnabled = 'settings_notifications_enabled';
  static const String _keyNotificationTime = 'settings_notification_time';
  static const String _keyFirstDayOfWeek = 'settings_first_day_of_week';
  static const String _keyDateFormat = 'settings_date_format';
  static const String _keyTimeFormat = 'settings_time_format';
  static const String _keyAttachmentTimeReminder = 'settings_attachment_time_reminder';
  static const String _keySkipMoodSelectionPage = 'settings_skip_mood_selection';
  static const String _keyKeepPreviousBackground = 'settings_keep_prev_background';
  static const String _keyKeepPreviousTemplate = 'settings_keep_prev_template';
  static const String _keyShowOnThisDay = 'settings_show_on_this_day';
  static const String _keyLanguage = 'settings_language';

  static AppSettings _loadInitialSettings(SharedPreferences prefs) {
    return AppSettings(
      moodStyle: prefs.getString(_keyMoodStyle) ?? 'default',
      notificationsEnabled: prefs.getBool(_keyNotificationsEnabled) ?? true,
      notificationTime: prefs.getString(_keyNotificationTime) ?? '20:00',
      firstDayOfWeek: prefs.getString(_keyFirstDayOfWeek) ?? 'auto',
      dateFormat: prefs.getString(_keyDateFormat) ?? 'dd MMM, yyyy',
      timeFormat: prefs.getString(_keyTimeFormat) ?? 'default',
      attachmentTimeReminder: prefs.getBool(_keyAttachmentTimeReminder) ?? true,
      skipMoodSelectionPage: prefs.getBool(_keySkipMoodSelectionPage) ?? false,
      keepPreviousBackground: prefs.getBool(_keyKeepPreviousBackground) ?? false,
      keepPreviousTemplate: prefs.getBool(_keyKeepPreviousTemplate) ?? false,
      showOnThisDay: prefs.getBool(_keyShowOnThisDay) ?? true,
      language: prefs.getString(_keyLanguage) ?? 'en',
    );
  }

  Future<void> updateMoodStyle(String value) async {
    state = state.copyWith(moodStyle: value);
    await _prefs.setString(_keyMoodStyle, value);
  }

  Future<void> updateNotificationsEnabled(bool value) async {
    state = state.copyWith(notificationsEnabled: value);
    await _prefs.setBool(_keyNotificationsEnabled, value);
  }

  Future<void> updateNotificationTime(String value) async {
    state = state.copyWith(notificationTime: value);
    await _prefs.setString(_keyNotificationTime, value);
  }

  Future<void> updateFirstDayOfWeek(String value) async {
    state = state.copyWith(firstDayOfWeek: value);
    await _prefs.setString(_keyFirstDayOfWeek, value);
  }

  Future<void> updateDateFormat(String value) async {
    state = state.copyWith(dateFormat: value);
    await _prefs.setString(_keyDateFormat, value);
  }

  Future<void> updateTimeFormat(String value) async {
    state = state.copyWith(timeFormat: value);
    await _prefs.setString(_keyTimeFormat, value);
  }

  Future<void> updateAttachmentTimeReminder(bool value) async {
    state = state.copyWith(attachmentTimeReminder: value);
    await _prefs.setBool(_keyAttachmentTimeReminder, value);
  }

  Future<void> updateSkipMoodSelectionPage(bool value) async {
    state = state.copyWith(skipMoodSelectionPage: value);
    await _prefs.setBool(_keySkipMoodSelectionPage, value);
  }

  Future<void> updateKeepPreviousBackground(bool value) async {
    state = state.copyWith(keepPreviousBackground: value);
    await _prefs.setBool(_keyKeepPreviousBackground, value);
  }

  Future<void> updateKeepPreviousTemplate(bool value) async {
    state = state.copyWith(keepPreviousTemplate: value);
    await _prefs.setBool(_keyKeepPreviousTemplate, value);
  }

  Future<void> updateShowOnThisDay(bool value) async {
    state = state.copyWith(showOnThisDay: value);
    await _prefs.setBool(_keyShowOnThisDay, value);
  }

  Future<void> updateLanguage(String value) async {
    state = state.copyWith(language: value);
    await _prefs.setString(_keyLanguage, value);
  }
}

final settingsProvider = StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AppSettingsNotifier(prefs);
});
