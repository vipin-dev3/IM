import 'dart:convert' as convert;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'feedback_utils.dart';
import 'file_export.dart';

class BarcodeLabelDialog extends StatelessWidget {
  final Map<String, dynamic> product;
  final bool isDark;

  const BarcodeLabelDialog({
    super.key,
    required this.product,
    required this.isDark,
  });

  static void show(BuildContext context, Map<String, dynamic> product, bool isDark) {
    showDialog(
      context: context,
      builder: (ctx) => BarcodeLabelDialog(product: product, isDark: isDark),
    );
  }

  String _buildPrintableSvgHtml() {
    final name = product['product_name']?.toString() ?? 'Item';
    final sku = product['sku']?.toString() ?? 'SKU-000';
    final gtin = product['gtin']?.toString() ?? product['product_code']?.toString() ?? sku;
    final mrp = product['mrp']?.toString() ?? '0';
    final brand = product['brand']?.toString() ?? '';

    final bars = <String>[];
    int x = 16;
    for (int i = 0; i < gtin.length; i++) {
      final code = gtin.codeUnitAt(i);
      final w1 = (code % 3) + 1;
      final w2 = ((code >> 2) % 2) + 2;
      bars.add('<rect x="$x" y="8" width="$w1" height="48" fill="#0F172A"/>');
      x += w1 + 2;
      bars.add('<rect x="$x" y="8" width="$w2" height="48" fill="#0F172A"/>');
      x += w2 + 3;
    }

    return '''<!doctype html>
<html>
<head><meta charset="utf-8"><title>Label $sku</title>
<style>
  body { font-family: Arial, sans-serif; display:flex; justify-content:center; align-items:center; min-height:100vh; background:#f8fafc; }
  .label { width: 320px; border: 2px dashed #94a3b8; border-radius: 12px; padding: 18px; background: #fff; text-align:center; }
  .brand { font-size: 11px; color: #64748b; text-transform: uppercase; letter-spacing: 1px; }
  .title { font-size: 16px; font-weight: 800; color: #0f172a; margin: 4px 0; }
  .sku { font-family: monospace; font-size: 12px; color: #334155; background: #f1f5f9; padding: 3px 8px; border-radius: 6px; display:inline-block; }
  .price { font-size: 20px; font-weight: 900; color: #2563eb; margin-top: 8px; }
</style></head>
<body>
  <div class="label">
    <div class="brand">$brand</div>
    <div class="title">$name</div>
    <div class="sku">$sku</div>
    <svg width="100%" height="64" viewBox="0 0 ${x + 16} 64">${bars.join()}</svg>
    <div style="font-family:monospace;font-size:11px;letter-spacing:2px;">$gtin</div>
    <div class="price">MRP: ₹$mrp</div>
  </div>
  <script>window.onload = () => window.print();</script>
</body></html>''';
  }

  @override
  Widget build(BuildContext context) {
    final name = product['product_name']?.toString() ?? 'Product';
    final sku = product['sku']?.toString() ?? 'N/A';
    final gtin = (product['gtin']?.toString().isNotEmpty == true)
        ? product['gtin'].toString()
        : (product['product_code']?.toString() ?? sku);
    final mrp = double.tryParse(product['mrp']?.toString() ?? '') ?? 0.0;
    final brand = product['brand']?.toString() ?? '';

    return Dialog(
      backgroundColor: AppColors.surface(isDark),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.qr_code_2_rounded, color: AppColors.primaryVibrant),
                      const SizedBox(width: 10),
                      Text(
                        'Printable Retail Label',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain(isDark),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Thermal Label Preview Card (Always white sticker look)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade300, width: 1.5),
                  boxShadow: AppDesign.softShadow,
                ),
                child: Column(
                  children: [
                    if (brand.isNotEmpty)
                      Text(
                        brand.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'SKU: $sku',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Deterministic Barcode Visualizer
                    SizedBox(
                      height: 52,
                      child: CustomPaint(
                        size: const Size(240, 52),
                        painter: _BarcodePainter(gtin),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      gtin,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'MRP ₹${mrp.toStringAsFixed(2)} (Incl. of all taxes)',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryVibrant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final htmlContent = _buildPrintableSvgHtml();
                    final path = await downloadExportFile(
                      fileName: 'label-$sku.html',
                      bytes: convert.utf8.encode(htmlContent),
                      mimeType: 'text/html',
                    );
                    if (context.mounted) {
                      Navigator.pop(context);
                      AppFeedback.showSuccess(context, 'Printable label downloaded: $path');
                    }
                  },
                  icon: const Icon(Icons.print_rounded, size: 18),
                  label: const Text('Download Printable Label (HTML)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryVibrant,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  final String code;
  _BarcodePainter(this.code);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0F172A);
    double x = 8;
    for (int i = 0; i < code.length && x < size.width - 10; i++) {
      final charCode = code.codeUnitAt(i);
      final w1 = ((charCode % 3) + 1).toDouble();
      final w2 = (((charCode >> 2) % 2) + 1.5);
      canvas.drawRect(Rect.fromLTWH(x, 0, w1, size.height), paint);
      x += w1 + 2.5;
      if (x < size.width - 8) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w2, size.height), paint);
        x += w2 + 3.0;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) => oldDelegate.code != code;
}
