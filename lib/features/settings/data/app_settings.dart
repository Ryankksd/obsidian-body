import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers.dart';

/// Preferências do aparelho (não sincronizadas).
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.dark,
    this.biometricLock = false,
    this.remindersEnabled = false,
    this.reminderDays = const {1, 3, 5},
    this.reminderHour = 18,
    this.reminderMinute = 0,
    this.restTimerSound = true,
    this.barWeight = 20,
  });

  final ThemeMode themeMode;
  final bool biometricLock;
  final bool remindersEnabled;
  final Set<int> reminderDays;
  final int reminderHour;
  final int reminderMinute;
  final bool restTimerSound;
  final double barWeight;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? biometricLock,
    bool? remindersEnabled,
    Set<int>? reminderDays,
    int? reminderHour,
    int? reminderMinute,
    bool? restTimerSound,
    double? barWeight,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        biometricLock: biometricLock ?? this.biometricLock,
        remindersEnabled: remindersEnabled ?? this.remindersEnabled,
        reminderDays: reminderDays ?? this.reminderDays,
        reminderHour: reminderHour ?? this.reminderHour,
        reminderMinute: reminderMinute ?? this.reminderMinute,
        restTimerSound: restTimerSound ?? this.restTimerSound,
        barWeight: barWeight ?? this.barWeight,
      );

  static AppSettings load(SharedPreferences p) => AppSettings(
        themeMode: switch (p.getString('theme_mode')) {
          'light' => ThemeMode.light,
          'system' => ThemeMode.system,
          _ => ThemeMode.dark,
        },
        biometricLock: p.getBool('biometric_lock') ?? false,
        remindersEnabled: p.getBool('reminders_enabled') ?? false,
        reminderDays: (p.getStringList('reminder_days') ?? const ['1', '3', '5']).map(int.parse).toSet(),
        reminderHour: p.getInt('reminder_hour') ?? 18,
        reminderMinute: p.getInt('reminder_minute') ?? 0,
        restTimerSound: p.getBool('rest_sound') ?? true,
        barWeight: p.getDouble('bar_weight') ?? 20,
      );

  Future<void> save(SharedPreferences p) async {
    await p.setString('theme_mode', themeMode.name);
    await p.setBool('biometric_lock', biometricLock);
    await p.setBool('reminders_enabled', remindersEnabled);
    await p.setStringList('reminder_days', reminderDays.map((e) => '$e').toList());
    await p.setInt('reminder_hour', reminderHour);
    await p.setInt('reminder_minute', reminderMinute);
    await p.setBool('rest_sound', restTimerSound);
    await p.setDouble('bar_weight', barWeight);
  }
}

class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => AppSettings.load(ref.watch(sharedPreferencesProvider));

  Future<void> update(AppSettings Function(AppSettings) change) async {
    state = change(state);
    await state.save(ref.read(sharedPreferencesProvider));
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(AppSettingsNotifier.new);
