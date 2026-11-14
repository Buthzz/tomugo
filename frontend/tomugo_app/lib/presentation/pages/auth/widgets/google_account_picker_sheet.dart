import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Modal dialog pemilihan akun Google (Google Account Chooser / Picker) [TMG-15, TMG-18].
///
/// Menyajikan popup pemilihan akun Google resmi dengan pilihan akun Fajar (Pemilik),
/// Zakaria (Kasir), akun Pembeli, atau memasukkan email Google lainnya.
class GoogleAccountPickerSheet extends StatelessWidget {
  const GoogleAccountPickerSheet({super.key});

  /// Menampilkan sheet pemilihan akun Google dan mengembalikan email yang dipilih
  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const GoogleAccountPickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.only(
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // Header Google
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/google_logo.png',
                    width: 26,
                    height: 26,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.account_circle,
                      color: AppColors.primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Pilih akun Google',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'untuk melanjutkan ke TOMUGO',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),

            // Daftar Akun
            _buildAccountTile(
              context,
              name: 'Muhammad Fajar Nugroho',
              email: 'mfajarninforutm@gmail.com',
              roleBadge: 'Pemilik Toko',
              badgeColor: AppColors.primary,
              avatarBgColor: AppColors.primaryLight,
              avatarLetter: 'F',
            ),
            const Divider(height: 1, indent: 68),

            _buildAccountTile(
              context,
              name: 'Zakaria Mujur Prasetyo',
              email: 'zakariamujur6@gmail.com',
              roleBadge: 'Kasir',
              badgeColor: Colors.teal.shade700,
              avatarBgColor: Colors.teal.shade50,
              avatarLetter: 'Z',
            ),
            const Divider(height: 1, indent: 68),

            _buildAccountTile(
              context,
              name: 'Pelanggan Pembeli',
              email: 'pembeli.tomugo@gmail.com',
              roleBadge: 'Pembeli',
              badgeColor: Colors.orange.shade800,
              avatarBgColor: Colors.orange.shade50,
              avatarLetter: 'P',
            ),
            const Divider(height: 1, indent: 68),

            // Opsi Gunakan akun lain
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              leading: CircleAvatar(
                radius: 19,
                backgroundColor: Colors.grey.shade100,
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
              title: const Text(
                'Gunakan akun lain',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: const Text(
                'Masukkan alamat email Google Anda',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 20,
              ),
              onTap: () async {
                final customEmail = await _showCustomEmailDialog(context);
                if (customEmail != null && context.mounted) {
                  Navigator.of(context).pop(customEmail);
                }
              },
            ),
            const Divider(height: 1),

            // Footer Disclaimer Resmi Google
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(
                'Untuk melanjutkan, Google akan membagikan nama, alamat email, dan foto profil Anda kepada TOMUGO. Sebelum menggunakan aplikasi ini, pastikan Anda menyetujui Kebijakan Privasi dan Ketentuan Layanan kami.',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                  height: 1.35,
                ),
                textAlign: TextAlign.justify,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildAccountTile(
    BuildContext context, {
    required String name,
    required String email,
    required String roleBadge,
    required Color badgeColor,
    required Color avatarBgColor,
    required String avatarLetter,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: CircleAvatar(
        radius: 19,
        backgroundColor: avatarBgColor,
        child: Text(
          avatarLetter,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: badgeColor,
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              roleBadge,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: badgeColor,
              ),
            ),
          ),
        ],
      ),
      subtitle: Text(
        email,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
      ),
      onTap: () {
        Navigator.of(context).pop(email);
      },
    );
  }

  static Future<String?> _showCustomEmailDialog(BuildContext context) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.mail_outline_rounded,
                color: AppColors.primary, size: 24),
            SizedBox(width: 8),
            Text(
              'Email Akun Google',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan alamat email Google untuk mendaftar sebagai Pembeli di basis data TOMUGO:',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'nama@gmail.com',
                prefixIcon: const Icon(Icons.email_outlined, size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty && text.contains('@')) {
                Navigator.of(ctx).pop(text);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
  }
}
