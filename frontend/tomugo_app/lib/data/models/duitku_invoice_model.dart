// Model respons invoice tagihan pembayaran Duitku Payment Gateway
class DuitkuInvoiceModel {
  final String merchantCode;
  final String reference;
  final String paymentUrl;
  final String? vaNumber;
  final String qrString;
  final int amount;
  final String statusCode;
  final String statusMessage;

  const DuitkuInvoiceModel({
    required this.merchantCode,
    required this.reference,
    required this.paymentUrl,
    this.vaNumber,
    required this.qrString,
    required this.amount,
    required this.statusCode,
    required this.statusMessage,
  });

  factory DuitkuInvoiceModel.fromJson(Map<String, dynamic> json) {
    return DuitkuInvoiceModel(
      merchantCode:
          (json['merchantCode'] ?? json['merchant_code'] ?? '').toString(),
      reference: (json['reference'] ?? '').toString(),
      paymentUrl: (json['paymentUrl'] ?? json['payment_url'] ?? '').toString(),
      vaNumber: json['vaNumber']?.toString() ?? json['va_number']?.toString(),
      qrString: (json['qrString'] ?? json['qr_string'] ?? '').toString(),
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toInt()
          : (int.tryParse(json['amount']?.toString() ?? '0') ?? 0),
      statusCode:
          (json['statusCode'] ?? json['status_code'] ?? '00').toString(),
      statusMessage:
          (json['statusMessage'] ?? json['status_message'] ?? 'SUCCESS')
              .toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'merchantCode': merchantCode,
      'reference': reference,
      'paymentUrl': paymentUrl,
      'vaNumber': vaNumber,
      'qrString': qrString,
      'amount': amount,
      'statusCode': statusCode,
      'statusMessage': statusMessage,
    };
  }
}
