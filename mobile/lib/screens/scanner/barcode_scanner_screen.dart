import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../services/product_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/loading_view.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final ProductService _productService = ProductService();
  final MobileScannerController _scannerController = MobileScannerController();
  final _manualController = TextEditingController();

  bool _isProcessing = false;
  bool _isLoading = false;

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  @override
  void dispose() {
    _scannerController.dispose();
    _manualController.dispose();
    super.dispose();
  }

  Future<void> _processBarcode(String code) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _isLoading = true;
    });

    try {
      final product = await _productService.findByBarcode(code);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produit trouvé')),
      );

      // Navigate to product detail page
      context.push('/products/${product.id}');
    } on ApiException catch (_) {
      if (!mounted) return;
      _showNotFoundDialog(code);
    } catch (_) {
      if (!mounted) return;
      _showNotFoundDialog(code);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showNotFoundDialog(String code) async {
    final canCreate = context.read<AuthProvider>().canManageProducts;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Produit introuvable'),
        content: Text('Aucun produit trouvé pour ce code-barres : $code'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          if (canCreate)
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Créer un produit'),
            ),
        ],
      ),
    );

    if (confirm == true && canCreate) {
      if (!mounted) return;
      // Navigate to product creation form pre-filled with the scanned barcode
      context.push('/products/new?barcode=$code');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner code-barres'),
      ),
      body: _isLoading
          ? const LoadingView(message: 'Recherche du produit...')
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_isMobile) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        border: Border.all(color: Colors.orange.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Scanner indisponible sur cette plateforme. Vous pouvez saisir le code-barres manuellement.',
                              style: TextStyle(
                                color: Colors.orange.shade900,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ] else ...[
                    const Text(
                      'Placez le code-barres devant la caméra',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 250,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: MobileScanner(
                        controller: _scannerController,
                        onDetect: (capture) {
                          final List<Barcode> barcodes = capture.barcodes;
                          if (barcodes.isNotEmpty) {
                            final raw = barcodes.first.rawValue;
                            if (raw != null && raw.isNotEmpty) {
                              _processBarcode(raw);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Code-barres invalide.')),
                              );
                            }
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                  ],
                  AppTextField(
                    controller: _manualController,
                    label: 'Saisir le code-barres manuellement',
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Rechercher',
                    isLoading: _isLoading,
                    onPressed: () {
                      final val = _manualController.text.trim();
                      if (val.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Code-barres invalide.')),
                        );
                      } else {
                        _processBarcode(val);
                      }
                    },
                    expanded: true,
                  ),
                ],
              ),
            ),
    );
  }
}
