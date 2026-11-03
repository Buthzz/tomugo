import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/product_model.dart';

class DeleteProductDialog extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onConfirmDelete;

  const DeleteProductDialog({
    super.key,
    required this.product,
    required this.onConfirmDelete,
  });

  static Future<bool?> show(
      BuildContext context, ProductModel product, VoidCallback onConfirm) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => DeleteProductDialog(
        product: product,
        onConfirmDelete: () {
          onConfirm();
          Navigator.of(ctx).pop(true);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      title: const Text(
        'Hapus barang ini?',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
      content: RichText(
        text: TextSpan(
          style: const TextStyle(
              fontSize: 14, color: AppColors.textSecondary, height: 1.4),
          children: [
            const TextSpan(text: 'Barang '),
            TextSpan(
              text: '"${product.name} ${product.unit}". ',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const TextSpan(
              text:
                  'akan dihapus dari inventaris dan tidak lagi tampil di kasir atau katalog pembeli.',
            ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Batal'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: onConfirmDelete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Hapus'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
