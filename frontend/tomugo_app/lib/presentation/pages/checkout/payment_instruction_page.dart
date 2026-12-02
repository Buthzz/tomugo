import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/qr_gallery_saver.dart';
import '../../../data/models/duitku_invoice_model.dart';
import '../../../data/models/order_model.dart';
import '../../../data/repositories/payment_repository_impl.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../orders/order_detail_page.dart';

/// Halaman Instruksi Pembayaran & Verifikasi Transaksi (TMG-118 Frames 02, 03, 04, 05)
class PaymentInstructionPage extends StatefulWidget {
  final OrderModel order;

  const PaymentInstructionPage({
    super.key,
    required this.order,
  });

  @override
  State<PaymentInstructionPage> createState() => _PaymentInstructionPageState();
}

class _PaymentInstructionPageState extends State<PaymentInstructionPage> {
  late OrderModel _currentOrder;
  bool _isCheckingStatus = false;
  bool _isSavingQr = false;
  DuitkuInvoiceModel? _invoice;
  bool _isLoadingInvoice = false;
  String? _invoiceError;
  Timer? _countdownTimer;
  late DateTime _paymentDeadline;
  Duration _remainingTime = const Duration(minutes: 60);

  @override
  void initState() {
    super.initState();
    _currentOrder = widget.order;
    _paymentDeadline = _currentOrder.createdAt.add(const Duration(minutes: 60));
    _updateRemainingTime();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _updateRemainingTime();
    });
    _fetchPaymentInvoice();
  }

  void _updateRemainingTime() {
    final diff = _paymentDeadline.difference(DateTime.now());
    setState(() {
      _remainingTime = diff.isNegative ? Duration.zero : diff;
    });
  }

  String _formatCountdown(Duration d) {
    if (d <= Duration.zero) return 'Kedaluwarsa';
    final hours = d.inHours.toString().padLeft(2, '0');
    final mins = (d.inMinutes % 60).toString().padLeft(2, '0');
    final secs = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$mins:$secs';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchPaymentInvoice() async {
    if (_isPaid || _currentOrder.isSimulated) return;

    setState(() {
      _isLoadingInvoice = true;
      _invoiceError = null;
    });
    try {
      final token = AuthController().accessToken;
      final invoice = await PaymentRepositoryImpl().createQrisInvoice(
        orderId: _currentOrder.orderNumber,
        amount: _currentOrder.totalAmount,
        customerName: _currentOrder.buyerName,
        email: AuthController().currentUser?.email ?? '',
        productDetails: 'Pesanan #${_currentOrder.orderNumber}',
        paymentMethod: _currentOrder.paymentMethod,
        phoneNumber: _currentOrder.buyerPhone,
        token: token,
      );

      if (mounted) {
        setState(() {
          _invoice = invoice;
          _invoiceError = invoice == null
              ? 'Server belum mengembalikan tagihan pembayaran Duitku.'
              : null;
          _isLoadingInvoice = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _invoice = null;
          _invoiceError = e.toString().replaceFirst('Exception: ', '').trim();
          _isLoadingInvoice = false;
        });
      }
    }
  }

  bool get _isPaid =>
      _currentOrder.status == OrderStatus.paid ||
      _currentOrder.status == OrderStatus.processing ||
      _currentOrder.status == OrderStatus.shipped ||
      _currentOrder.status == OrderStatus.delivered;

  bool get _isQRIS {
    final method = _currentOrder.paymentMethod.trim().toLowerCase();
    // Kenali baik label aplikasi ('qris') maupun kode channel Duitku ('SP', 'NQ')
    // yang disimpan backend pada `orders.payment_method` (TMG-88).
    if (method.contains('qris') || method == 'sp' || method == 'nq') {
      return true;
    }
    if (_invoice != null &&
        _invoice!.qrString.isNotEmpty &&
        (_invoice!.vaNumber == null || _invoice!.vaNumber!.isEmpty)) {
      return true;
    }
    return false;
  }

  String get _bankName {
    final method = _currentOrder.paymentMethod.trim().toLowerCase();
    if (method.contains('mandiri') || method == 'm2') return 'Mandiri';
    if (method.contains('bri') || method == 'br') return 'BRI';
    if (method.contains('bni') || method == 'i1' || method == 'bn') {
      return 'BNI';
    }
    return 'BCA';
  }

  String get _vaNumber {
    final suffix = _currentOrder.buyerPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final cleanPhone =
        suffix.length >= 8 ? suffix.substring(suffix.length - 8) : '12345678';
    if (_bankName == 'BCA') return '8277 0$cleanPhone';
    if (_bankName == 'Mandiri') return '8950 0$cleanPhone';
    if (_bankName == 'BRI') return '1029 0$cleanPhone';
    return '9888 0$cleanPhone';
  }

  String get _displayVaNumber {
    if (_invoice?.vaNumber != null && _invoice!.vaNumber!.isNotEmpty) {
      return _invoice!.vaNumber!;
    }
    if (_currentOrder.isSimulated) {
      return _vaNumber;
    }
    return '';
  }

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveQrToGallery() async {
    if (_isSavingQr) return;
    final qrData = _invoice?.qrString.trim() ?? '';
    if (qrData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kode QR belum tersedia dari server. Muat ulang QRIS terlebih dahulu.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isSavingQr = true);
    try {
      await QrGallerySaver.saveQrToGallery(
        qrData: qrData,
        fileName: 'TOMUGO_QR_${_currentOrder.orderNumber}.png',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kode QR pembayaran berhasil disimpan ke Galeri (Pictures/TOMUGO).',
          ),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final cleanMsg = e.toString().replaceFirst('Exception: ', '').trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cleanMsg.isNotEmpty
                ? cleanMsg
                : 'Gagal menyimpan kode QR ke galeri.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingQr = false);
      }
    }
  }

  Future<void> _confirmSandboxOrCheckPayment() async {
    setState(() => _isCheckingStatus = true);

    String? verifyError;
    bool verified = false;
    try {
      final token = AuthController().accessToken;
      if (!_currentOrder.isSimulated) {
        try {
          verified = await PaymentRepositoryImpl().verifyOrderPayment(
            _currentOrder.id,
            token: token,
            confirmSandbox: true,
          );
        } catch (e) {
          final raw = e.toString().replaceFirst('Exception: ', '').trim();
          verifyError = raw.contains('FormatException') ||
                  raw.contains('Unexpected end of input')
              ? 'Server pembayaran Duitku sedang terkendala. Silakan coba lagi beberapa saat.'
              : raw;
        }
      }

      final updated = await CartController().getOrderById(_currentOrder.id);

      if (mounted) {
        setState(() {
          _isCheckingStatus = false;
          if (updated != null) {
            _currentOrder = updated;
          }
        });

        if (_isPaid) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Pembayaran berhasil dikonfirmasi! Pesanan siap diproses toko.',
              ),
              backgroundColor: Color(0xFF16A34A),
            ),
          );
        } else if (verified) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Pembayaran terkonfirmasi di server. Memuat ulang status pesanan...',
              ),
              backgroundColor: Color(0xFF16A34A),
            ),
          );
        } else if (verifyError != null && verifyError.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(verifyError),
              backgroundColor: AppColors.danger,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Pembayaran belum terdeteksi. Silakan coba lagi atau periksa koneksi.',
              ),
              backgroundColor: Color(0xFFEA580C),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCheckingStatus = false);
        final raw = e.toString().replaceFirst('Exception: ', '').trim();
        final friendly = raw.contains('FormatException') ||
                raw.contains('Unexpected end of input')
            ? 'Respons server pembayaran tidak lengkap. Silakan coba lagi.'
            : raw;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengonfirmasi pembayaran: $friendly'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          key: const ValueKey('payment_back_button'),
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _isPaid ? 'Pembayaran Berhasil' : 'Instruksi Pembayaran',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_rounded,
                color: AppColors.primary),
            tooltip: 'Rincian Pesanan',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => OrderDetailPage(order: _currentOrder),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            _buildStatusHeader(),
            const SizedBox(height: 16),

            // Rincian Tagihan Card
            _buildBillSummaryCard(),
            const SizedBox(height: 16),

            // Konten Khusus Berdasarkan Status: Lunas vs Belum Lunas
            if (_isPaid)
              _buildPaidSuccessView()
            else if (_isQRIS)
              _buildQRISView()
            else
              _buildVirtualAccountView(),

            const SizedBox(height: 24),

            // Tombol Aksi Bawah
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  /// Status Header (Menunggu Pembayaran vs Pembayaran Berhasil)
  Widget _buildStatusHeader() {
    if (_isPaid) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF86EFAC)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFF16A34A),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pembayaran Telah Diterima!',
                    key: ValueKey('payment_success_badge_text'),
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF15803D),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pesanan #${_currentOrder.orderNumber} sedang disiapkan oleh Toko Muttoyah.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF166534),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDBA74)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                color: Color(0xFFEA580C),
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Menunggu Pembayaran',
                  key: ValueKey('payment_pending_badge_text'),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFC2410C),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFED7AA)),
                ),
                child: Text(
                  _formatCountdown(_remainingTime),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFC2410C),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Selesaikan pembayaran sebelum batas waktu berakhir agar pesanan tidak dibatalkan otomatis.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.orange.shade900,
            ),
          ),
          if (_currentOrder.isSimulated) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Duitku Payment Gateway',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Ringkasan Total Tagihan
  Widget _buildBillSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Total Tagihan Pembayaran',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _copyToClipboard(
                  '${_currentOrder.totalAmount}',
                  'Nominal tagihan disalin!',
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded,
                          size: 14, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text(
                        'Salin Nominal',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _currentOrder.formattedTotalAmount,
            key: const ValueKey('instruction_total_amount_text'),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const Divider(height: 20),
          Row(
            children: [
              const Icon(Icons.storefront_rounded,
                  size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              const Text(
                'Penerima: ',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const Expanded(
                child: Text(
                  'Toko Muttoyah',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '#${_currentOrder.orderNumber}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Tampilan QRIS Dinamis
  Widget _buildQRISView() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header QRIS
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'QRIS',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'PEMBAYARAN NASIONAL',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'TOKO MUTTOYAH',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _invoice != null && _invoice!.reference.isNotEmpty
                ? 'Ref Duitku: ${_invoice!.reference}'
                : _currentOrder.isSimulated
                    ? 'NMID: ID1020039281720 • A01'
                    : _invoiceError != null
                        ? 'Gagal memuat tagihan QRIS dari server'
                        : 'Menghubungkan ke server Duitku...',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),

          // QR Code Graphic Container
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: _buildQRGraphic(),
          ),
          const SizedBox(height: 14),

          // Action Buttons: Simpan & Salin QR
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('save_qr_image_button'),
                  onPressed: (_isSavingQr ||
                          _invoice == null ||
                          _invoice!.qrString.isEmpty)
                      ? null
                      : _saveQrToGallery,
                  icon: _isSavingQr
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      : const Icon(Icons.download_rounded, size: 16),
                  label: Text(
                    _isSavingQr ? 'Menyimpan...' : 'Simpan QR',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('copy_qris_nmid_button'),
                  onPressed: (_invoice != null &&
                              _invoice!.qrString.isNotEmpty) ||
                          _currentOrder.isSimulated
                      ? () => _copyToClipboard(
                            _invoice != null && _invoice!.qrString.isNotEmpty
                                ? _invoice!.qrString
                                : 'ID1020039281720',
                            _invoice != null && _invoice!.qrString.isNotEmpty
                                ? 'Kode bayar QRIS disalin ke clipboard!'
                                : 'NMID Toko Muttoyah disalin ke clipboard!',
                          )
                      : null,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text(
                    'Salin NMID',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Langkah Pembayaran QRIS
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Cara Pembayaran QRIS:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildStepRow(
            '1',
            'Buka aplikasi m-Banking atau E-Wallet (BCA, Mandiri, BRI, BNI, GoPay, OVO, DANA, ShopeePay).',
          ),
          _buildStepRow('2', 'Pilih menu "Bayar" atau "Scan QRIS".'),
          _buildStepRow(
            '3',
            'Arahkan kamera ke kode QR di atas atau unggah gambar QR yang tersimpan.',
          ),
          _buildStepRow(
            '4',
            'Periksa nama penerima Toko Muttoyah dan nominal pembayaran, lalu masukkan PIN Anda.',
          ),
        ],
      ),
    );
  }

  /// Tampilan Virtual Account Bank
  Widget _buildVirtualAccountView() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_bankName Virtual Account',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Text(
                      'Duitku Sandbox Automated Verification',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          const Text(
            'Nomor Virtual Account:',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          if (_isLoadingInvoice && _displayVaNumber.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Membuat nomor Virtual Account dari server...',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (_displayVaNumber.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _invoiceError ??
                        'Nomor Virtual Account belum tersedia dari server Duitku.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _fetchPaymentInvoice,
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: const Text('Muat Ulang Virtual Account'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _displayVaNumber,
                      key: const ValueKey('instruction_va_number_text'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    key: const ValueKey('copy_va_button'),
                    onPressed: () => _copyToClipboard(
                      _displayVaNumber.replaceAll(' ', ''),
                      'Nomor Virtual Account disalin ke clipboard!',
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 14),
                    label: const Text('Salin'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const Text(
            'Panduan Transfer m-Banking:',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _buildStepRow('1', 'Buka aplikasi Mobile Banking $_bankName Anda.'),
          _buildStepRow(
            '2',
            'Pilih menu Transfer > Virtual Account atau Pembayaran > $_bankName VA.',
          ),
          _buildStepRow(
            '3',
            _displayVaNumber.isNotEmpty
                ? 'Masukkan nomor Virtual Account $_displayVaNumber di atas.'
                : 'Masukkan nomor Virtual Account yang tampil setelah tagihan dimuat.',
          ),
          _buildStepRow(
            '4',
            'Pastikan penerima adalah Toko Muttoyah dan nominal pembayaran tepat sama.',
          ),
          _buildStepRow('5', 'Masukkan PIN Anda dan konfirmasi transfer.'),
        ],
      ),
    );
  }

  /// Tampilan Transaksi Lunas / Berhasil
  Widget _buildPaidSuccessView() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              size: 56,
              color: Color(0xFF16A34A),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Pembayaran Berhasil Diverifikasi!',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pesanan #${_currentOrder.orderNumber} dengan total ${_currentOrder.formattedTotalAmount} telah lunas. Toko Muttoyah sedang memproses pesanan Anda.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// Tombol Aksi Bawah
  Widget _buildActionButtons() {
    return Column(
      children: [
        if (!_isPaid) ...[
          // Tombol konfirmasi pembayaran Sandbox / verifikasi ke server
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const ValueKey('check_payment_status_button'),
              onPressed:
                  _isCheckingStatus ? null : _confirmSandboxOrCheckPayment,
              icon: _isCheckingStatus
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(
                _isCheckingStatus ? 'Memproses Pembayaran...' : 'Sudah Bayar',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if ((_invoice?.paymentUrl.trim().isNotEmpty ?? false)) ...[
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                key: const ValueKey('copy_duitku_payment_url_button'),
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: _invoice!.paymentUrl.trim()),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Link pembayaran Duitku disalin. Buka di browser (atau demosuccesstransaction.aspx untuk VA) agar tercatat Lunas di Report/Mutasi Duitku.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.link_rounded, size: 17),
                label: const Text(
                  'Salin Link Simulator Duitku',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ],

        // Tombol Lihat Detail Pesanan
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            key: const ValueKey('view_order_detail_button'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => OrderDetailPage(order: _currentOrder),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 13),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Lihat Rincian Pesanan',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Kembali ke Beranda
        TextButton(
          key: const ValueKey('back_to_home_button'),
          onPressed: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          child: const Text(
            'Kembali ke Beranda Belanja',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepRow(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: const BoxDecoration(
              color: AppColors.backgroundLight,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Generator Visual QR Code Beresolusi Tinggi (Duitku QRIS / Simulasi Pengujian)
  Widget _buildQRGraphic() {
    // 1. Jika invoice Duitku sudah berhasil di-generate dan memiliki QR string nyata
    if (_invoice != null && _invoice!.qrString.isNotEmpty) {
      return SizedBox(
        width: 190,
        height: 190,
        child: QrImageView(
          data: _invoice!.qrString,
          version: QrVersions.auto,
          size: 190,
          backgroundColor: Colors.white,
          errorCorrectionLevel: QrErrorCorrectLevel.M,
        ),
      );
    }

    // 2. Jika dalam mode pengujian simulasi terisolasi
    if (_currentOrder.isSimulated) {
      return SizedBox(
        width: 190,
        height: 190,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(190, 190),
              painter: _QRPlaceholderPainter(),
            ),
            Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: const Center(
                child: Text(
                  'TMG',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 3. Jika invoice sedang diproses atau belum berhasil dimuat
    return SizedBox(
      width: 190,
      height: 190,
      child: Center(
        child: _isLoadingInvoice
            ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 12),
                  Text(
                    'Membuat invoice Duitku...',
                    style:
                        TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.cloud_off_rounded,
                      size: 40, color: AppColors.danger),
                  const SizedBox(height: 8),
                  Text(
                    _invoiceError ?? 'QRIS belum tersedia dari server',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.danger,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _fetchPaymentInvoice,
                    child: const Text('Muat Ulang QRIS',
                        style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Painter dekoratif pola QR Code
class _QRPlaceholderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintDark = Paint()..color = const Color(0xFF0F172A);

    // Corner Squares (Position Detection Patterns)
    void drawPositionSquare(double x, double y) {
      // Kotak luar
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 44, 44),
          const Radius.circular(6),
        ),
        paintDark,
      );
      // Ruang kosong tengah
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 7, y + 7, 30, 30),
          const Radius.circular(4),
        ),
        Paint()..color = Colors.white,
      );
      // Kotak titik dalam
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 14, y + 14, 16, 16),
          const Radius.circular(3),
        ),
        paintDark,
      );
    }

    // Tiga sudut utama
    drawPositionSquare(8, 8); // Top-left
    drawPositionSquare(size.width - 52, 8); // Top-right
    drawPositionSquare(8, size.height - 52); // Bottom-left

    // Pola grid acak dekoratif
    final gridSize = 8.0;
    final dotPaint = Paint()..color = const Color(0xFF1E293B);

    for (double i = 60; i < size.width - 16; i += gridSize) {
      for (double j = 16; j < size.height - 16; j += gridSize) {
        if ((i > size.width - 60 && j < 60) ||
            (i < 60 && j > size.height - 60) ||
            (i > 75 && i < 115 && j > 75 && j < 115)) {
          continue; // Lewati area sudut dan logo tengah
        }
        if (((i.toInt() ^ j.toInt()) % 13) < 6) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(i, j, gridSize - 1.5, gridSize - 1.5),
              const Radius.circular(1.5),
            ),
            dotPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
