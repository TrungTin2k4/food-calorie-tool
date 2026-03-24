// lib/screens/auth/register_screen.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import '../../core/network/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _register() async {
    if (_passwordController.text != _confirmPasswordController.text) {
      setState(() {
        _errorMessage = 'Mật khẩu không khớp';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiClient.post(
        '/register',
        body: json.encode({
          'name': _nameController.text,
          'email': _emailController.text,
          'password': _passwordController.text,
        }),
      );

      final data = json.decode(response.body);
      if (!mounted) return;

      if (response.statusCode == 201) {
        final navigator = Navigator.of(context);
        final messenger = ScaffoldMessenger.of(context);

        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(content: Text('Đăng ký thành công, hãy đăng nhập')),
        );
      } else {
        setState(() {
          _errorMessage = data['error'] ?? 'Đăng ký thất bại';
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: 48),
              _buildForm(),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary))
                  : PrimaryButton(
                      text: 'Sign Up',
                      onTap: _register,
                    ),
              const SizedBox(height: 48),
              const Row(
                children: [
                  Expanded(
                      child: Divider(color: AppColors.shadowDarkLighter)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'OR SIGN UP WITH',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textTertiary,
                          letterSpacing: 1.5),
                    ),
                  ),
                  Expanded(
                      child: Divider(color: AppColors.shadowDarkLighter)),
                ],
              ),
              const SizedBox(height: 32),
              _buildSocialLogins(),
              const SizedBox(height: 48),
              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        NeuIconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              size: 20, color: AppColors.textPrimary),
          onTap: () => Navigator.pop(context),
        ),
        const Expanded(
          child: Center(
            child: Text('Create Account',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
          ),
        ),
        const SizedBox(width: 64), // Balance spacing
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputLabel('FULL NAME'),
        NeuInput(
          hintText: 'Alex Green',
          prefixIcon: Icons.person_outline,
          controller: _nameController,
        ),
        const SizedBox(height: 24),
        _buildInputLabel('EMAIL'),
        NeuInput(
          hintText: 'hello@greeni.app',
          prefixIcon: Icons.mail_outline,
          controller: _emailController,
        ),
        const SizedBox(height: 24),
        _buildInputLabel('PASSWORD'),
        NeuInput(
          hintText: '••••••••',
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          controller: _passwordController,
          suffixIcon: const Icon(Icons.visibility_outlined,
              color: AppColors.textTertiary, size: 20),
        ),
        const SizedBox(height: 24),
        _buildInputLabel('CONFIRM PASSWORD'),
        NeuInput(
          hintText: '••••••••',
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          controller: _confirmPasswordController,
          suffixIcon: const Icon(Icons.visibility_outlined,
              color: AppColors.textTertiary, size: 20),
        ),
      ],
    );
  }

  Widget _buildInputLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
            letterSpacing: 1.5),
      ),
    );
  }

  Widget _buildSocialLogins() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        NeuIconButton(
            icon: const Icon(Icons.g_mobiledata, size: 48, color: Colors.blue),
            onTap: () {}),
        const SizedBox(width: 24),
        NeuIconButton(
            icon:
                const Icon(Icons.apple, size: 32, color: AppColors.textPrimary),
            onTap: () {}),
        const SizedBox(width: 24),
        NeuIconButton(
            icon: const Icon(Icons.mail_outline,
                size: 28, color: AppColors.textPrimary),
            onTap: () {}),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Already have an account? ',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Text('Log In',
                  style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
            ),
          ],
        ),
        const SizedBox(height: 32),
        const Text(
          'By signing up, you agree to our Terms of Service and Privacy Policy.',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: AppColors.textTertiary, fontSize: 10, height: 1.5),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}
