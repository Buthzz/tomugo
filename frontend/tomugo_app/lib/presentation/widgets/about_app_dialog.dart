import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';

/// Dialog informasi versi Frontend & Backend (live `/health`) beserta tim pengembang TOMUGO.
class AboutAppDialog extends StatefulWidget {
  final Future<Map<String, dynamic>> Function()? healthFetcher;

  const AboutAppDialog({super.key, this.healthFetcher});

  @override
  State<AboutAppDialog> createState() => _AboutAppDialogState();
}

class _AboutAppDialogState extends State<AboutAppDialog> {
  static const List<_DeveloperInfo> _developers = [
    _DeveloperInfo(
      name: 'Muhammad Fajar Nugroho',
      role: 'Backend Lead & QA Engineer',
      email: 'fajar@tomugo.com',
      avatarLetter: 'F',
      accentColor: AppColors.primary,
    ),
    _DeveloperInfo(
      name: 'Zakaria Mujur Prasetyo',
      role: 'UI/UX & Frontend Lead',
      email: 'zakaria@tomugo.com',
      avatarLetter: 'Z',
      accentColor: Colors.teal,
    ),
    _DeveloperInfo(
      name: 'Rafli Khiyanuran B',
      role: 'Scrum Master',
      email: 'rafli@tomugo.com',
      avatarLetter: 'R',
      accentColor: Colors.deepPurple,
    ),
    _DeveloperInfo(
      name: 'Aslih Maulana Syadat',
      role: 'Product Owner & System Analyst',
      email: 'aslih@tomugo.com',
      avatarLetter: 'A',
      accentColor: Colors.indigo,
    ),
  ];

  bool _isLoadingBackend = true;
  String? _backendVersion;
  String? _databaseStatus;
  bool _backendError = false;

  @override
  void initState() {
    super.initState();
    _loadBackendVersion();
  }

  Future<void> _loadBackendVersion() async {
    setState(() {
      _isLoadingBackend = true;
      _backendError = false;
    });

    try {
      final raw = widget.healthFetcher != null
          ? await widget.healthFetcher!()
          : await HttpApiClient().get(
              ApiConstants.health,
              timeout: const Duration(seconds: 6),
            );
      final data = raw['data'] is Map<String, dynamic>
          ? raw['data'] as Map<String, dynamic>
          : raw;
      final version = data['version']?.toString().trim() ?? '';
      final db = data['database']?.toString().trim() ?? '';
      if (!mounted) return;
      setState(() {
        _isLoadingBackend = false;
        _backendError = version.isEmpty;
        _backendVersion = version.isNotEmpty ? version : null;
        _databaseStatus = db.isNotEmpty ? db : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingBackend = false;
        _backendError = true;
        _backendVersion = null;
        _databaseStatus = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final backendText = _isLoadingBackend
        ? 'Memeriksa versi server...'
        : (_backendError || _backendVersion == null)
            ? 'Tidak terhubung (offline)'
            : _databaseStatus != null
                ? 'v$_backendVersion · Online (DB $_databaseStatus)'
                : 'v$_backendVersion · Online';

    return AlertDialog(
      key: const ValueKey('about_app_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.storefront_rounded, color: AppColors.primary, size: 26),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tentang TOMUGO',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.local_grocery_store_rounded,
                        color: AppColors.primary,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'TOMUGO Mobile & POS',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Frontend ${AppConfig.frontendVersionLabel}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Versi Aplikasi & Layanan:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _VersionRow(
                      label: 'Frontend (App)',
                      value: AppConfig.frontendVersionLabel,
                      valueKey: const ValueKey('about_frontend_version'),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: _VersionRow(
                            label: 'Backend (API)',
                            value: backendText,
                            valueKey: const ValueKey('about_backend_version'),
                            valueColor: _backendError
                                ? AppColors.danger
                                : (_isLoadingBackend
                                    ? AppColors.textSecondary
                                    : AppColors.success),
                          ),
                        ),
                        if (!_isLoadingBackend && _backendError)
                          TextButton(
                            onPressed: _loadBackendVersion,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Coba Lagi',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tim Pengembang:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              for (int i = 0; i < _developers.length; i++) ...[
                _DeveloperCard(info: _developers[i]),
                if (i < _developers.length - 1) const SizedBox(height: 8),
              ],
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teknologi & Layanan Terintegrasi:',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '• Frontend: Flutter 3.38+ (Cross-Platform Mobile)\n'
                      '• Backend: Golang 1.26+ (RESTful API Gin)\n'
                      '• Database: PostgreSQL 18 Alpine (Relational DB)\n'
                      '• Media: Cloudflare R2 S3-Compatible WebP Storage\n'
                      '• Payment & Shipping: Duitku & Biteship',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}

class _VersionRow extends StatelessWidget {
  final String label;
  final String value;
  final Key? valueKey;
  final Color? valueColor;

  const _VersionRow({
    required this.label,
    required this.value,
    this.valueKey,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            value,
            key: valueKey,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _DeveloperInfo {
  final String name;
  final String role;
  final String email;
  final String avatarLetter;
  final Color accentColor;

  const _DeveloperInfo({
    required this.name,
    required this.role,
    required this.email,
    required this.avatarLetter,
    required this.accentColor,
  });
}

class _DeveloperCard extends StatelessWidget {
  final _DeveloperInfo info;

  const _DeveloperCard({required this.info});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: info.accentColor.withValues(alpha: 0.15),
            child: Text(
              info.avatarLetter,
              style: TextStyle(
                color: info.accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.name,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  info.role,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: info.accentColor,
                  ),
                ),
                Text(
                  info.email,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
