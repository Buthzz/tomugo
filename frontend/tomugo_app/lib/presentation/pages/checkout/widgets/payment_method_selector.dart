import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Komponen Pemilihan Metode Pembayaran Dinamis (TMG-118 Frame 01 / ADR-006)
class PaymentMethodSelector extends StatelessWidget {
  final String
      selectedMethod; // 'qris', 'va_bca', 'va_mandiri', 'va_bri', 'va_bni'
  final ValueChanged<String> onMethodChanged;

  const PaymentMethodSelector({
    super.key,
    required this.selectedMethod,
    required this.onMethodChanged,
  });

  bool get isQRIS => selectedMethod == 'qris';
  bool get isVA => selectedMethod.startsWith('va_');

  String get selectedBank {
    if (selectedMethod == 'va_mandiri') return 'Mandiri';
    if (selectedMethod == 'va_bri') return 'BRI';
    if (selectedMethod == 'va_bni') return 'BNI';
    return 'BCA';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Kartu QRIS Dinamis
        _buildMethodCard(
          key: const ValueKey('payment_card_qris'),
          isSelected: isQRIS,
          onTap: () => onMethodChanged('qris'),
          icon: Icons.qr_code_2_rounded,
          title: 'QRIS Dinamis',
          badgeText: 'Rekomendasi',
          badgeBgColor: const Color(0xFFE0F2FE),
          badgeTextColor: const Color(0xFF0284C7),
          description:
              'Scan instan via BCA Mobile, Livin\' Mandiri, BRImo, BNI, GoPay, OVO, DANA, ShopeePay. Tanpa biaya admin.',
          child: isQRIS
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Text(
                          'QRIS NASIONAL',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : null,
        ),
        const SizedBox(height: 10),

        // 2. Kartu Transfer Bank (Virtual Account)
        _buildMethodCard(
          key: const ValueKey('payment_card_va'),
          isSelected: isVA,
          onTap: () {
            if (!isVA) onMethodChanged('va_bca');
          },
          icon: Icons.account_balance_outlined,
          title: 'Transfer Bank (Virtual Account)',
          badgeText: 'Verifikasi Otomatis',
          badgeBgColor: const Color(0xFFDCFCE7),
          badgeTextColor: const Color(0xFF16A34A),
          description:
              'Dapatkan nomor rekening Virtual Account khusus. Verifikasi pembayaran otomatis dalam 1 menit.',
          child: isVA
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pilih Bank Tujuan:',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          _buildBankChip('BCA', 'va_bca'),
                          _buildBankChip('Mandiri', 'va_mandiri'),
                          _buildBankChip('BRI', 'va_bri'),
                          _buildBankChip('BNI', 'va_bni'),
                        ],
                      ),
                    ],
                  ),
                )
              : null,
        ),
        const SizedBox(height: 10),

        // 3. Kartu COD (Bayar Tunai di Tempat) - Dinonaktifkan (Sprint 3 Scope)
        Opacity(
          opacity: 0.6,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.payments_outlined,
                    size: 20,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          const Text(
                            'Bayar di Tempat (COD)',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Belum Tersedia',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Metode COD sedang dipersiapkan untuk sprint berikutnya.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.block_rounded,
                  size: 18,
                  color: Color(0xFFCBD5E1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMethodCard({
    Key? key,
    required bool isSelected,
    required VoidCallback onTap,
    required IconData icon,
    required String title,
    required String badgeText,
    required Color badgeBgColor,
    required Color badgeTextColor,
    required String description,
    Widget? child,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F9FD) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryLight
                        : AppColors.backgroundLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color:
                        isSelected ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeBgColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              badgeText,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: badgeTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color:
                      isSelected ? AppColors.primary : const Color(0xFF94A3B8),
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
            if (child != null) child,
          ],
        ),
      ),
    );
  }

  Widget _buildBankChip(String bankName, String methodValue) {
    final isCurrent = selectedMethod == methodValue;
    return ChoiceChip(
      label: Text(bankName),
      selected: isCurrent,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.bold,
        color: isCurrent ? Colors.white : AppColors.textPrimary,
      ),
      side: BorderSide(
        color: isCurrent ? AppColors.primary : AppColors.border,
      ),
      onSelected: (_) => onMethodChanged(methodValue),
    );
  }
}
