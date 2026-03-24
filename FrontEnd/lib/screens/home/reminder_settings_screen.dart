import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/notification_service.dart';
import '../../core/services/profile_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({
    super.key,
    this.preferencesOverride,
    this.updatePreferencesOverride,
    this.scheduleRemindersOverride,
  });

  final Future<SharedPreferences> Function()? preferencesOverride;
  final Future<bool> Function(Map<String, dynamic> payload)?
      updatePreferencesOverride;
  final Future<void> Function(Map<String, dynamic> reminders)?
      scheduleRemindersOverride;

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  bool _breakfastEnabled = true;
  String _breakfastTime = '07:00';
  bool _lunchEnabled = true;
  String _lunchTime = '12:00';
  bool _dinnerEnabled = true;
  String _dinnerTime = '19:00';
  bool _workoutEnabled = false;
  String _workoutTime = '18:00';
  bool _waterEnabled = false;
  double _waterIntervalMinutes = 120;
  double _waterStartHour = 9;
  double _waterEndHour = 21;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadReminderSettings();
  }

  Future<void> _loadReminderSettings() async {
    final prefs = await (widget.preferencesOverride?.call() ??
        SharedPreferences.getInstance());

    if (!mounted) return;
    setState(() {
      _breakfastEnabled = prefs.getBool('reminder_breakfast_enabled') ?? true;
      _breakfastTime = prefs.getString('reminder_breakfast_time') ?? '07:00';
      _lunchEnabled = prefs.getBool('reminder_lunch_enabled') ?? true;
      _lunchTime = prefs.getString('reminder_lunch_time') ?? '12:00';
      _dinnerEnabled = prefs.getBool('reminder_dinner_enabled') ?? true;
      _dinnerTime = prefs.getString('reminder_dinner_time') ?? '19:00';
      _workoutEnabled = prefs.getBool('reminder_workout_enabled') ?? false;
      _workoutTime = prefs.getString('reminder_workout_time') ?? '18:00';
      _waterEnabled = prefs.getBool('reminder_water_enabled') ?? false;
      _waterIntervalMinutes =
          (prefs.getInt('reminder_water_interval_minutes') ?? 120).toDouble();
      _waterStartHour =
          (prefs.getInt('reminder_water_start_hour') ?? 9).toDouble();
      _waterEndHour =
          (prefs.getInt('reminder_water_end_hour') ?? 21).toDouble();
    });
  }

  Map<String, dynamic> _buildReminderPayload() {
    return {
      'breakfastEnabled': _breakfastEnabled,
      'breakfastTime': _breakfastTime,
      'lunchEnabled': _lunchEnabled,
      'lunchTime': _lunchTime,
      'dinnerEnabled': _dinnerEnabled,
      'dinnerTime': _dinnerTime,
      'workoutEnabled': _workoutEnabled,
      'workoutTime': _workoutTime,
      'waterEnabled': _waterEnabled,
      'waterIntervalMinutes': _waterIntervalMinutes.toInt(),
      'waterStartHour': _waterStartHour.toInt(),
      'waterEndHour': _waterEndHour.toInt(),
    };
  }

  Future<void> _pickTime(
      {required String title, required ValueChanged<String> onSelected}) async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: now,
      helpText: title,
    );

    if (picked == null || !mounted) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => onSelected(value));
  }

  Future<void> _saveReminders() async {
    setState(() => _isSaving = true);

    final reminders = _buildReminderPayload();
    final success = await (widget.updatePreferencesOverride
            ?.call({'reminders': reminders}) ??
        ProfileService.updatePreferences({'reminders': reminders}));

    if (success) {
      await (widget.scheduleRemindersOverride?.call(reminders) ??
          NotificationService.scheduleFromSettings(reminders));
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Reminder settings saved successfully.'
            : 'Unable to save reminder settings.'),
        backgroundColor: success ? AppColors.primary : Colors.red,
      ),
    );
  }

  Widget _buildTimeTile({
    required String title,
    required bool enabled,
    required String time,
    required ValueChanged<bool> onToggle,
    required VoidCallback onPickTime,
  }) {
    return NeuCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              Switch(
                value: enabled,
                onChanged: onToggle,
                activeThumbColor: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            enabled ? 'Scheduled at $time' : 'Disabled',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: NeuButton(
              onTap: enabled ? onPickTime : null,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                'Change Time',
                style: TextStyle(
                  color: enabled ? AppColors.primary : AppColors.textTertiary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Reminder Settings',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MEAL REMINDERS',
                style: TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              _buildTimeTile(
                title: 'Breakfast Reminder',
                enabled: _breakfastEnabled,
                time: _breakfastTime,
                onToggle: (value) => setState(() => _breakfastEnabled = value),
                onPickTime: () => _pickTime(
                  title: 'Breakfast time',
                  onSelected: (value) => _breakfastTime = value,
                ),
              ),
              const SizedBox(height: 12),
              _buildTimeTile(
                title: 'Lunch Reminder',
                enabled: _lunchEnabled,
                time: _lunchTime,
                onToggle: (value) => setState(() => _lunchEnabled = value),
                onPickTime: () => _pickTime(
                  title: 'Lunch time',
                  onSelected: (value) => _lunchTime = value,
                ),
              ),
              const SizedBox(height: 12),
              _buildTimeTile(
                title: 'Dinner Reminder',
                enabled: _dinnerEnabled,
                time: _dinnerTime,
                onToggle: (value) => setState(() => _dinnerEnabled = value),
                onPickTime: () => _pickTime(
                  title: 'Dinner time',
                  onSelected: (value) => _dinnerTime = value,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'WORKOUT REMINDER',
                style: TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              _buildTimeTile(
                title: 'Workout Reminder',
                enabled: _workoutEnabled,
                time: _workoutTime,
                onToggle: (value) => setState(() => _workoutEnabled = value),
                onPickTime: () => _pickTime(
                  title: 'Workout time',
                  onSelected: (value) => _workoutTime = value,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'HYDRATION REMINDER',
                style: TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              NeuCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Water Reminder',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Switch(
                          value: _waterEnabled,
                          onChanged: (value) =>
                              setState(() => _waterEnabled = value),
                          activeThumbColor: AppColors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _waterEnabled
                          ? 'Every ${_waterIntervalMinutes.toInt()} mins from ${_waterStartHour.toInt()}:00 to ${_waterEndHour.toInt()}:00'
                          : 'Disabled',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Interval (minutes): ${_waterIntervalMinutes.toInt()}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Slider(
                      value: _waterIntervalMinutes,
                      min: 30,
                      max: 240,
                      divisions: 7,
                      onChanged: _waterEnabled
                          ? (value) =>
                              setState(() => _waterIntervalMinutes = value)
                          : null,
                    ),
                    Text(
                      'Start Hour: ${_waterStartHour.toInt()}:00',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Slider(
                      value: _waterStartHour,
                      min: 0,
                      max: 22,
                      divisions: 22,
                      onChanged: _waterEnabled
                          ? (value) => setState(() => _waterStartHour = value)
                          : null,
                    ),
                    Text(
                      'End Hour: ${_waterEndHour.toInt()}:00',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Slider(
                      value: _waterEndHour,
                      min: _waterStartHour,
                      max: 23,
                      divisions: 23,
                      onChanged: _waterEnabled
                          ? (value) => setState(() => _waterEndHour = value)
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (_isSaving)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              else
                PrimaryButton(
                  text: 'Save Reminder Settings',
                  onTap: _saveReminders,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
