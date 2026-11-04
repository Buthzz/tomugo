import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../common/app_button.dart';
import '../common/app_text_field.dart';

/// Form register modular untuk TOMUGO
class RegisterForm extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool agreeToTerms;
  final bool isLoading;
  final VoidCallback onTogglePassword;
  final ValueChanged<bool?> onToggleTerms;
  final VoidCallback onSubmit;

  const RegisterForm({
    super.key,
    required this.nameController,
    required this.phoneController,
    required this.passwordController,
    required this.obscurePassword,
    required this.agreeToTerms,
    required this.isLoading,
    required this.onTogglePassword,
    required this.onToggleTerms,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          label: 'Nama Lengkap',
          hintText: 'Contoh: Zakaria Mujur',
          controller: nameController,
          prefixIcon: const Icon(Icons.person_outline_rounded,
              color: AppColors.textMuted),
        ),
        const SizedBox(height: 18),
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
          hintText: 'Minimal 8 karakter',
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
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: agreeToTerms,
                activeColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4)),
                onChanged: onToggleTerms,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi TOMUGO.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        AppButton(
          text: 'Daftar Sekarang',
          onPressed: onSubmit,
          isLoading: isLoading,
        ),
      ],
    );
  }
}
