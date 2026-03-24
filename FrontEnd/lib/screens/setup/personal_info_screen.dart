// lib/screens/setup/personal_info_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/services/profile_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';
import '../home/home_screen.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({
    super.key,
    this.syncProfileOverride,
    this.updateProfileOverride,
    this.preferencesOverride,
    this.homeBuilder,
  });

  final Future<void> Function()? syncProfileOverride;
  final Future<bool> Function(Map<String, dynamic> payload)?
      updateProfileOverride;
  final Future<SharedPreferences> Function()? preferencesOverride;
  final WidgetBuilder? homeBuilder;

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();

  String? _gender;
  String? _goal;
  String? _activityLevel;
  String? _freeTime;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await (widget.syncProfileOverride?.call() ??
        ProfileService.syncProfileToLocal());
    SharedPreferences prefs = await (widget.preferencesOverride?.call() ??
        SharedPreferences.getInstance());
    if (mounted) {
      setState(() {
        _ageController.text = (prefs.getInt('age') ?? 0) > 0
            ? (prefs.getInt('age')).toString()
            : '';
        _weightController.text = (prefs.getDouble('weight') ?? 0.0) > 0
            ? (prefs.getDouble('weight')).toString()
            : '';
        _heightController.text = (prefs.getDouble('height') ?? 0.0) > 0
            ? (prefs.getDouble('height')).toString()
            : '';
        _gender = prefs.getString('gender');
        _goal = prefs.getString('goal');
        _activityLevel = prefs.getString('activity_level');
        _freeTime = prefs.getString('free_time');
      });
    }
  }

  Future<void> _submitInfo() async {
    final age = int.tryParse(_ageController.text);
    final weight = double.tryParse(_weightController.text);
    final height = double.tryParse(_heightController.text);

    if (age == null ||
        weight == null ||
        height == null ||
        _gender == null ||
        _activityLevel == null ||
        _freeTime == null ||
        _goal == null) {
      setState(() {
        _errorMessage =
            'Vui lòng nhập đầy đủ và hợp lệ (bao gồm Tuổi và Giới tính)';
      });
      return;
    }
    if (age < 12 || age > 100) {
      setState(() {
        _errorMessage = 'Tuổi không hợp lệ.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final payload = {
        'age': age,
        'gender': _gender,
        'goal': _goal,
        'weight': weight,
        'height': height,
        'activityLevel': _activityLevel,
        'freeTime': _freeTime,
        'surveyCompleted': true,
        'startDate': DateTime.now().toIso8601String(),
      };
      final success = await (widget.updateProfileOverride?.call(payload) ??
          ProfileService.updateProfile(payload));

      if (!success) {
        throw Exception('Không thể đồng bộ hồ sơ lên server');
      }

      if (!mounted) return;

      AppNavigation.goToHome(
        context,
        fallbackBuilder: widget.homeBuilder ?? (context) => const HomeScreen(),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Lỗi khi lưu thông tin: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    _buildTitle(),
                    const SizedBox(height: 40),
                    _buildBasicInfoGroup(),
                    const SizedBox(height: 32),
                    _buildGenderGroup(),
                    const SizedBox(height: 32),
                    _buildGoalGroup(),
                    const SizedBox(height: 32),
                    _buildActivityGroup(),
                    const SizedBox(height: 32),
                    _buildFreeTimeGroup(),
                    const SizedBox(height: 16),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          color: AppColors.background.withValues(alpha: 0.95),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: _buildStickyButton(),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NeuIconButton(
              icon: const Icon(Icons.arrow_back),
              onTap: () => Navigator.pop(context)),
          const Text('Greeni',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
          const SizedBox(width: 48), // Balance nav
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return const Column(
      children: [
        Text('Tell us about yourself',
            style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary)),
        SizedBox(height: 8),
        Text('Step 1 of 3: Personal Information',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildBasicInfoGroup() {
    return Column(
      children: [
        _buildInputCard('AGE', '25', _ageController),
        const SizedBox(height: 16),
        _buildInputCard('WEIGHT (KG)', '70', _weightController),
        const SizedBox(height: 16),
        _buildInputCard('HEIGHT (CM)', '175', _heightController),
      ],
    );
  }

  Widget _buildInputCard(
      String label, String placeholder, TextEditingController controller) {
    return NeuCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textTertiary,
                  letterSpacing: 1.5)),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary),
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              hintText: placeholder,
              hintStyle: const TextStyle(color: AppColors.textTertiary),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildGoalGroup() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('What is your goal?',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        _buildGoalCard(
            'Lose Weight',
            'Burn fat and feel lighter',
            Icons.trending_down,
            _goal == 'lose',
            () => setState(() => _goal = 'lose')),
        const SizedBox(height: 12),
        _buildGoalCard(
            'Maintain',
            'Keep current weight and health',
            Icons.balance,
            _goal == 'maintain',
            () => setState(() => _goal = 'maintain')),
        const SizedBox(height: 12),
        _buildGoalCard(
            'Gain Muscle',
            'Build strength and definition',
            Icons.fitness_center,
            _goal == 'gain',
            () => setState(() => _goal = 'gain')),
      ],
    );
  }

  Widget _buildGenderGroup() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gender',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildChoiceCard(
                'Male',
                _gender == 'male',
                () => setState(() => _gender = 'male'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildChoiceCard(
                'Female',
                _gender == 'female',
                () => setState(() => _gender = 'female'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoalCard(String title, String subtitle, IconData icon,
      bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primaryLight : Colors.transparent,
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(
                color: AppColors.shadowDarkLighter,
                offset: Offset(4, 4),
                blurRadius: 8),
            BoxShadow(
                color: AppColors.shadowLight,
                offset: Offset(-4, -4),
                blurRadius: 8),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryLight.withValues(alpha: 0.2)
                    : AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  color:
                      isSelected ? AppColors.primary : AppColors.textSecondary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle,
                  color: AppColors.primary, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityGroup() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Exercise Frequently?',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                child: _buildChoiceCard('Yes', _activityLevel == 'frequent',
                    () => setState(() => _activityLevel = 'frequent'))),
            const SizedBox(width: 16),
            Expanded(
                child: _buildChoiceCard('No', _activityLevel == 'infrequent',
                    () => setState(() => _activityLevel = 'infrequent'))),
          ],
        )
      ],
    );
  }

  Widget _buildFreeTimeGroup() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Free time per day',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        _buildChoiceCard('Under 30 mins', _freeTime == 'under_30',
            () => setState(() => _freeTime = 'under_30')),
        const SizedBox(height: 12),
        _buildChoiceCard('30 - 60 mins', _freeTime == '30_to_60',
            () => setState(() => _freeTime = '30_to_60')),
        const SizedBox(height: 12),
        _buildChoiceCard('Over 60 mins', _freeTime == 'over_60',
            () => setState(() => _freeTime = 'over_60')),
      ],
    );
  }

  Widget _buildChoiceCard(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: isSelected
            ? BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primaryLight, width: 2),
                boxShadow: const [
                  BoxShadow(
                      color: AppColors.shadowDarkLighter,
                      offset: Offset(4, 4),
                      blurRadius: 8),
                  BoxShadow(
                      color: AppColors.shadowLight,
                      offset: Offset(-4, -4),
                      blurRadius: 8),
                ],
              )
            : BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.transparent, width: 2),
                boxShadow: const [
                  BoxShadow(
                      color: AppColors.shadowDarkLighter,
                      offset: Offset(4, 4),
                      blurRadius: 8),
                  BoxShadow(
                      color: AppColors.shadowLight,
                      offset: Offset(-4, -4),
                      blurRadius: 8),
                ],
              ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimary)),
            if (isSelected)
              const Icon(Icons.check_circle,
                  color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStickyButton() {
    return _isLoading
        ? const SizedBox(
            height: 56,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        : PrimaryButton(
            text: 'Complete Setup',
            onTap: _submitInfo,
          );
  }

  @override
  void dispose() {
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }
}
