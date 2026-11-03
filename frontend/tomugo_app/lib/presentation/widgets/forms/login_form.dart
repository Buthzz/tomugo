import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../common/app_button.dart';
import '../common/app_text_field.dart';

/// Form login modular untuk TOMUGO
class LoginForm extends StatelessWidget {
  final TextEditingController phoneController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool isLoading;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;
  final VoidCallback onForgotPassword;

  const LoginForm({
    super.key,
    required this.phoneController,
    required this.passwordController,
    required this.obscurePassword,
    required this.isLoading,
    required this.onTogglePassword,
    required this.onSubmit,
    required this.onForgotPassword,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          label: 'Nomor HP',
          hintText: '812 3456 7890',
          controller: phoneController,
          keyboardType: TextInputType.phone,
          prefixIcon: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: const Text(
              '+62',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        AppTextField(
          label: 'Kata Sandi',
          hintText: '••••••••',
          controller: passwordController,
          obscureText: obscurePassword,
          prefixIcon: const Icon(Icons.lock_outline_rounded,
              color: AppColors.textMuted),
          suffixIcon: IconButton(
            icon: Icon(
              obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppColors.textSecondary,
            ),
            onPressed: onTogglePassword,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onForgotPassword,
            child: const Text(
              'Lupa kata sandi?',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AppButton(
          text: 'Masuk',
          onPressed: onSubmit,
          isLoading: isLoading,
        ),
      ],
    );
  }
}
