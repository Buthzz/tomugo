// Halaman Lengkapi Profil untuk Pengguna Akun Google Baru / Profil Belum Lengkap
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/auth_user_model.dart';
import '../../controllers/auth_controller.dart';
import '../../widgets/curved_wave_header.dart';
import '../home/home_page.dart';
import '../owner/owner_main_screen.dart';
import 'widgets/auth_state_feedback.dart';

class CompleteProfilePage extends StatefulWidget {
  final AuthUser? initialUser;
  final String? onboardingToken;
  final bool returnToCaller;

  const CompleteProfilePage({
    super.key,
    this.initialUser,
    this.onboardingToken,
    this.returnToCaller = false,
  });

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  late final String _email;
  UserRole _selectedRole = UserRole.buyer;
  bool _agreedToTerms = false;
  bool _isLoading = false;
  String? _errorMessage;

  final AuthController _authController = AuthController();

  @override
  void initState() {
    super.initState();
    final user = widget.initialUser ?? _authController.pendingGoogleUser;
    _email = user?.email.trim() ?? '';
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() => _errorMessage = null);

    if (!_agreedToTerms) {
      setState(() {
        _errorMessage =
            'Anda wajib menyetujui Syarat & Ketentuan dan Kebijakan Privasi.';
      });
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    final cleanPhone = _phoneController.text.trim();
    final result = await _authController.completeProfile(
      name: _nameController.text.trim(),
      email: _email,
      phoneNumber: cleanPhone,
      role: _selectedRole,
      agreedToTerms: _agreedToTerms,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.status == AuthStatus.authenticated) {
      if (widget.returnToCaller) {
        Navigator.of(context).pop(true);
        return;
      }

      // Navigasi murni mengikuti peran yang dikembalikan server (bukan asumsi klien)
      final serverRole = result.user?.role ?? UserRole.unknown;
      if (serverRole == UserRole.owner || serverRole == UserRole.admin) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const OwnerMainScreen(initialIndex: 0),
          ),
          (route) => false,
        );
      } else if (serverRole == UserRole.cashier) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const OwnerMainScreen(initialIndex: 1),
          ),
          (route) => false,
        );
      } else if (serverRole == UserRole.buyer) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const HomePage(),
          ),
          (route) => false,
        );
      } else {
        setState(() {
          _errorMessage =
              'Peran akun tidak dikenali oleh server. Silakan hubungi administrator.';
        });
      }
    } else {
      setState(() {
        _errorMessage = result.errorMessage ?? 'Gagal menyimpan profil.';
      });
    }
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Syarat & Ketentuan TOMUGO',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        content: const SingleChildScrollView(
          child: Text(
            '1. Akun TOMUGO digunakan untuk bertransaksi atau mengelola toko kelontong mitra secara sah.\n\n'
            '2. Data identitas Google dan nomor kontak disimpan secara aman sesuai Kebijakan Privasi.\n\n'
            '3. Pengguna bertanggung jawab menjaga keamanan perangkat masing-masing.\n\n'
            '4. Hak cipta dan desain antarmuka TOMUGO dilindungi.',
            style: TextStyle(
                fontSize: 14, height: 1.5, color: AppColors.textSecondary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CurvedWaveHeader(
              height: 180,
              showBackButton: Navigator.of(context).canPop(),
              onBackPressed: () => Navigator.of(context).pop(),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lengkapi Profil',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Satu langkah lagi untuk mulai bertransaksi di ekosistem TOMUGO.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Error Feedback Banner
                    if (_errorMessage != null)
                      AuthFeedbackBanner(
                        title: 'Perhatian',
                        message: _errorMessage!,
                        isError: true,
                        onClose: () => setState(() => _errorMessage = null),
                      ),

                    // Field Email (Read-Only dari Akun Google)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 4,
                      children: [
                        const Text(
                          'Alamat Email',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color:
                                    AppColors.secondary.withValues(alpha: 0.5)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  size: 13, color: AppColors.primaryDark),
                              SizedBox(width: 4),
                              Text(
                                'Terverifikasi via Google',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.email_outlined,
                              size: 20, color: AppColors.textMuted),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _email,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const Icon(Icons.lock_outline_rounded,
                              size: 18, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Field Nama Lengkap
                    const Text(
                      'Nama Lengkap',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.person_outline_rounded,
                            color: AppColors.textMuted),
                        hintText: 'Contoh: Zakaria Mujur',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama lengkap wajib diisi.';
                        }
                        if (value.trim().length < 3) {
                          return 'Nama lengkap minimal 3 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),

                    // Field Nomor HP
                    const Text(
                      'Nomor HP',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        prefixIcon: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          child: const Text(
                            '+62',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        hintText: '812 3456 7890',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nomor HP wajib diisi.';
                        }
                        final clean = value.replaceAll(RegExp(r'\s+'), '');
                        if (!RegExp(r'^(8\d{8,12}|08\d{8,12})$')
                            .hasMatch(clean)) {
                          return 'Format nomor HP Indonesia tidak valid (cth: 81234567890).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),

                    // Pilihan Peran Pengguna (Hanya Pembeli & Pemilik Toko)
                    const Text(
                      'Pilih Peran Akun',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tentukan cara Anda menggunakan aplikasi TOMUGO.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: _buildRoleCard(
                            role: UserRole.buyer,
                            title: 'Pembeli',
                            subtitle: 'Belanja harian dari toko sekitar',
                            icon: Icons.shopping_basket_outlined,
                            isSelected: _selectedRole == UserRole.buyer,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildRoleCard(
                            role: UserRole.owner,
                            title: 'Pemilik Toko',
                            subtitle: 'Kelola stok, barang, dan kasir',
                            icon: Icons.storefront_outlined,
                            isSelected: _selectedRole == UserRole.owner,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Checkbox Persetujuan Syarat & Ketentuan
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: _agreedToTerms,
                            activeColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            onChanged: (val) {
                              setState(() => _agreedToTerms = val ?? false);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _agreedToTerms = !_agreedToTerms);
                            },
                            child: Wrap(
                              children: [
                                const Text(
                                  'Saya menyetujui ',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _showTermsDialog,
                                  child: const Text(
                                    'Syarat & Ketentuan',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                const Text(
                                  ' serta ',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _showTermsDialog,
                                  child: const Text(
                                    'Kebijakan Privasi',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                const Text(
                                  ' TOMUGO.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),

                    // Tombol Submit Utama: Lengkapi Profil
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Lengkapi Profil',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required UserRole role,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() => _selectedRole = role);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryLight.withValues(alpha: 0.6)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2.0 : 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  size: 24,
                  color:
                      isSelected ? AppColors.primary : AppColors.textSecondary,
                ),
                if (isSelected)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color:
                    isSelected ? AppColors.primaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: isSelected
                    ? AppColors.textPrimary.withValues(alpha: 0.8)
                    : AppColors.textSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
