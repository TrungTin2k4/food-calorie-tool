// lib/screens/auth/login_screen.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/profile_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

import '../home/home_screen.dart';
import '../setup/personal_info_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.loginRequest,
    this.syncProfileOverride,
    this.homeBuilder,
    this.personalInfoBuilder,
    this.registerBuilder,
    this.showBackgroundImage = true,
  });

  final Future<http.Response> Function(String email, String password)?
      loginRequest;
  final Future<void> Function()? syncProfileOverride;
  final WidgetBuilder? homeBuilder;
  final WidgetBuilder? personalInfoBuilder;
  final WidgetBuilder? registerBuilder;
  final bool showBackgroundImage;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await (widget.loginRequest?.call(
            _emailController.text,
            _passwordController.text,
          ) ??
          ApiClient.post(
            '/login',
            body: json.encode({
              'email': _emailController.text,
              'password': _passwordController.text,
            }),
          ));

      final data = json.decode(response.body);
      if (!mounted) return;

      if (response.statusCode == 200) {
        final token = data['token']?.toString();

        if (token == null || token.isEmpty) {
          setState(() {
            _errorMessage = 'Phản hồi đăng nhập không có token hợp lệ';
          });
          return;
        }

        await AuthService.storeAuthPayload(data);
        await (widget.syncProfileOverride?.call() ??
            ProfileService.syncProfileToLocal());
        await ProfileService.syncPreferencesToLocal();
        await NotificationService.scheduleFromPreferences();

        SharedPreferences prefs = await SharedPreferences.getInstance();

        // ✅ KIỂM TRA: Nếu user này đã có dữ liệu, GIỮ NGUYÊN
        bool surveyCompleted = prefs.getBool('survey_completed') ?? false;

        // ✅ ĐIỀU HƯỚNG dựa trên survey_completed
        if (!mounted) return;

        if (surveyCompleted) {
          AppNavigation.goToHome(
            context,
            fallbackBuilder:
                widget.homeBuilder ?? (context) => const HomeScreen(),
          );
        } else {
          AppNavigation.goToSetup(
            context,
            fallbackBuilder: widget.personalInfoBuilder ??
                (context) => const PersonalInfoScreen(),
          );
        }
      } else {
        setState(() {
          _errorMessage = data['error'] ?? 'Đăng nhập thất bại';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Không thể kết nối tới server: $e';
      });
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
      body: Stack(
        children: [
          // Background blurred image
          if (widget.showBackgroundImage)
            Positioned.fill(
              child: Opacity(
                opacity: 0.1,
                child: Image.network(
                  'https://lh3.googleusercontent.com/aida-public/AB6AXuCCnDzx-5bkPYHaLqFrIhEyRIkOVpH5iRihoOkjlZzyYFvgXvgWelcTBMiVsDGORE6Pdo686YI5y0FkOKlfq2mk_LAmmeBBEzwVfu1tQQEppR__Z7IzIGlrB_6A_pbWd3kHgC34_Kh9hc_LzuPU925OHcv2s7xpTxWfdaYOg-LtIEP0tjvOCF9QY6i5jNUbZtLhbyq4N2JesfnEsVuHmO30pn8UIeFTjI2Fcq-q8N6bUJoLRfZdUQ1d7IspL5a6G_cziyEV1gKSgqlo',
                  fit: BoxFit.cover,
                ),
              ),
            ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 64),
                  // App Logo / Header
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.eco, color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Greeni',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Nourish your body, love your life',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Form Fields
                  _buildForm(),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ],

                  const SizedBox(height: 32),

                  _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary))
                      : PrimaryButton(
                          text: 'Sign In',
                          onTap: _login,
                        ),

                  const SizedBox(height: 32),

                  // Divider
                  const Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.shadowDark)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'OR CONTINUE WITH',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.shadowDark)),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Social Login
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      NeuIconButton(
                        icon: const Icon(Icons.apple, size: 32),
                        onTap: () {},
                      ),
                      const SizedBox(width: 32),
                      NeuIconButton(
                        icon: const Icon(Icons.g_mobiledata,
                            size: 48, color: Colors.blue),
                        onTap: () {},
                      ),
                    ],
                  ),

                  const SizedBox(height: 48),

                  // Footer
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'New to Greeni? ',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 14),
                      ),
                      GestureDetector(
                        onTap: () {
                          AppNavigation.pushRegister(
                            context,
                            fallbackBuilder: widget.registerBuilder ??
                                (context) => const RegisterScreen(),
                          );
                        },
                        child: const Text(
                          'Create Account',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'EMAIL ADDRESS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        NeuInput(
          hintText: 'hello@greeni.com',
          prefixIcon: Icons.mail_outline,
          controller: _emailController,
        ),
        const SizedBox(height: 24),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PASSWORD',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        NeuInput(
          hintText: '••••••••',
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          controller: _passwordController,
          suffixIcon: const Icon(Icons.visibility_outlined,
              color: AppColors.textTertiary, size: 20),
        ),
        const SizedBox(height: 12),
        const Align(
          alignment: Alignment.centerRight,
          child: Text(
            'Forgot Password?',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
