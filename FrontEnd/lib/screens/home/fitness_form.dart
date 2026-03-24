// lib/screens/home/fitness_form.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_client.dart';
import '../../theme/neumorphic_theme.dart';
import 'meal_suggestion_screen.dart';

class FitnessForm extends StatefulWidget {
  const FitnessForm({super.key});

  @override
  State<FitnessForm> createState() => _FitnessFormState();
}

class _FitnessFormState extends State<FitnessForm> {
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  int? targetCaloriesPerDay;
  // THÊM: Biến kiểm tra trạng thái loading cho giao diện
  bool _isLoadingTarget = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _fetchTargetCalories();
  }

  Future<void> _loadInitialData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final weight = prefs.getDouble('weight');
    final height = prefs.getDouble('height');
    if (weight != null) {
      _weightController.text = weight.toString();
    }
    if (height != null) {
      _heightController.text = height.toString();
    }
  }

  // CẬP NHẬT: Hàm fetch Calo, gửi đầy đủ thông số mới lên API
  Future<void> _fetchTargetCalories() async {
    if (!mounted) return;

    setState(() {
      _isLoadingTarget = true;
    });

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();

      // Đọc TẤT CẢ thông tin cần thiết
      final weight = prefs.getDouble('weight') ?? 80;
      final height = prefs.getDouble('height') ?? 170;
      final activityLevel = prefs.getString('activity_level') ?? 'infrequent';

      // THÊM: Đọc Tuổi, Giới tính, và Sở thích/Dị ứng
      final age = prefs.getInt('age') ?? 30;
      final gender = prefs.getString('gender') ?? 'male';
      final dislikes = {
        'dislikedMeals': prefs.getStringList('dislikedMeals') ?? [],
        'dislikedGroups': prefs.getStringList('dislikedGroups') ?? [],
        'dislikedIngredients': prefs.getStringList('dislikedIngredients') ?? [],
        'dislikedBreakfastGroups':
            prefs.getStringList('dislikedBreakfastGroups') ?? [],
      };

      final response = await ApiClient.post(
        '/suggest-meals',
        // GỬI ĐẦY ĐỦ THÔNG SỐ
        body: json.encode({
          'weight': weight,
          'height': height,
          'activity_level': activityLevel,
          'age': age,
          'gender': gender,
          'dislikes':
              dislikes, // Gửi dislikes (dù API không dùng, nhưng giữ cấu trúc)
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            targetCaloriesPerDay = data['targetCaloriesPerDay'] as int?;
          });
        }
      }
    } catch (e) {
      // Bỏ qua lỗi
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingTarget = false;
        });
      }
    }
  }

  Future<void> _submitData() async {
    FocusScope.of(context).unfocus();
    final weight = double.tryParse(_weightController.text);
    final height = double.tryParse(_heightController.text);

    if (weight != null && height != null) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('weight', weight);
      await prefs.setDouble('height', height);

      // Cập nhật lại calo mục tiêu sau khi lưu
      _fetchTargetCalories();

      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const MealSuggestionScreen(),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số hợp lệ')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    DateTime now = DateTime.now();
    DateTime startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    List<Map<String, String>> days = List.generate(7, (index) {
      DateTime day = startOfWeek.add(Duration(days: index));
      String dayName = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][index];
      String dayNumber = day.day.toString().padLeft(2, '0');
      return {'name': dayName, 'number': dayNumber, 'fullDate': day.toString()};
    });

    return Scaffold(
      backgroundColor: NeumorphicTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundImage: NetworkImage(
                'https://th.bing.com/th/id/OIP.wA89MvVAO9j0EZY0nNFdKQHaHa?w=150&h=150&c=7&rs=1&qlt=90&o=6&dpr=1.5&pid=ImgDetMain',
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Greeni',
              style: TextStyle(
                color: NeumorphicTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none,
                color: NeumorphicTheme.textPrimary),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Fitness Overview',
              style: NeumorphicTheme.titleStyle,
            ),
            const SizedBox(height: 24),

            // Week Days
            SizedBox(
              height: 70,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 7,
                itemBuilder: (context, index) {
                  DateTime day = DateTime.parse(days[index]['fullDate']!);
                  bool isSelected = day.day == now.day &&
                      day.month == now.month &&
                      day.year == now.year;
                  return GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: 55,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? NeumorphicTheme.primary
                            : NeumorphicTheme.cardColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow:
                            isSelected ? NeumorphicTheme.softShadows : [],
                        border: isSelected
                            ? null
                            : Border.all(
                                color: NeumorphicTheme.background, width: 2),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              days[index]['name']!,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : NeumorphicTheme.textSecondary,
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              days[index]['number']!,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : NeumorphicTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 32),

            NeuCard(
              child: Column(
                children: [
                  const Text(
                    'Daily Calorie Goal',
                    style: TextStyle(
                      color: NeumorphicTheme.textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Circular Progress
                        SizedBox(
                          width: 200,
                          height: 200,
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: NeumorphicTheme.background,
                              boxShadow: [
                                BoxShadow(
                                  color: Color.fromRGBO(0, 0, 0, 0.05),
                                  offset: Offset(4, 4),
                                  blurRadius: 10,
                                ),
                                BoxShadow(
                                  color: Colors.white,
                                  offset: Offset(-4, -4),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(12),
                            child: _isLoadingTarget
                                ? const CircularProgressIndicator(
                                    strokeWidth: 15,
                                    color: NeumorphicTheme.primary)
                                : CircularProgressIndicator(
                                    value:
                                        (targetCaloriesPerDay ?? 1672) / 3000,
                                    strokeWidth: 15,
                                    backgroundColor: Colors.transparent,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                            NeumorphicTheme.primary),
                                  ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isLoadingTarget
                                  ? '---'
                                  : (targetCaloriesPerDay ?? 1672).toString(),
                              style: const TextStyle(
                                color: NeumorphicTheme.textPrimary,
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text(
                              'kcal',
                              style: TextStyle(
                                color: NeumorphicTheme.textSecondary,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            NeuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Update Body Stats',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: NeumorphicTheme.textSecondary)),
                  const SizedBox(height: 16),
                  Container(
                    decoration: NeumorphicTheme.inputDecoration,
                    child: TextField(
                      controller: _weightController,
                      decoration: const InputDecoration(
                        labelText: 'Weight (kg)',
                        border: InputBorder.none,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: NeumorphicTheme.inputDecoration,
                    child: TextField(
                      controller: _heightController,
                      decoration: const InputDecoration(
                        labelText: 'Height (cm)',
                        border: InputBorder.none,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            NeuButton(
              text: 'View Meal Suggestions',
              onPressed: _submitData,
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }
}
