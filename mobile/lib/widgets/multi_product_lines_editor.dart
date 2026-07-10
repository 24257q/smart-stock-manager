import 'package:flutter/material.dart';

import '../models/operation_line_model.dart';
import '../models/product_model.dart';
import 'product_picker_field.dart';

class ProductLineEntry {
  ProductModel? product;
  final TextEditingController quantityController;

  ProductLineEntry({this.product, String quantity = ''})
      : quantityController = TextEditingController(text: quantity);

  void dispose() => quantityController.dispose();
}

/// Reusable editor for multiple product lines in stock operations.
class MultiProductLinesEditor extends StatefulWidget {
  final List<ProductModel> products;
  final List<ProductLineEntry> lines;
  final ValueChanged<List<ProductLineEntry>> onChanged;
  final bool enabled;
  final bool showValidationErrors;

  const MultiProductLinesEditor({
    super.key,
    required this.products,
    required this.lines,
    required this.onChanged,
    this.enabled = true,
    this.showValidationErrors = false,
  });

  @override
  State<MultiProductLinesEditor> createState() =>
      _MultiProductLinesEditorState();
}

class _MultiProductLinesEditorState extends State<MultiProductLinesEditor> {
  void _notify() => widget.onChanged(widget.lines);

  void _addLine() {
    setState(() {
      widget.lines.add(ProductLineEntry());
      _notify();
    });
  }

  void _removeLine(int index) {
    if (widget.lines.length <= 1) return;
    setState(() {
      widget.lines[index].dispose();
      widget.lines.removeAt(index);
      _notify();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasProductError = widget.showValidationErrors &&
        widget.lines.any((line) => line.product == null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Produits', style: theme.textTheme.titleMedium),
            const Spacer(),
            TextButton.icon(
              onPressed: widget.enabled ? _addLine : null,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter'),
            ),
          ],
        ),
        if (hasProductError)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              'Sélectionnez un produit pour chaque ligne',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          )
        else
          const SizedBox(height: 8),
        ...List.generate(widget.lines.length, (index) {
          final line = widget.lines[index];
          final productError = widget.showValidationErrors &&
                  line.product == null
              ? 'Sélectionnez un produit'
              : null;
          final qtyError = widget.showValidationErrors
              ? _quantityError(line)
              : null;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  ProductPickerField(
                    value: line.product,
                    products: widget.products,
                    enabled: widget.enabled,
                    errorText: productError,
                    onChanged: (value) {
                      setState(() => line.product = value);
                      _notify();
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: line.quantityController,
                          enabled: widget.enabled,
                          decoration: InputDecoration(
                            labelText: 'Quantité *',
                            border: const OutlineInputBorder(),
                            errorText: qtyError,
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (_) => _notify(),
                        ),
                      ),
                      if (widget.lines.length > 1)
                        IconButton(
                          onPressed:
                              widget.enabled ? () => _removeLine(index) : null,
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Supprimer',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  String? _quantityError(ProductLineEntry line) {
    final qty = int.tryParse(line.quantityController.text.trim());
    if (qty == null || qty <= 0) return 'Quantité invalide';
    return null;
  }
}

List<OperationLineModel> parseProductLines(List<ProductLineEntry> lines) {
  return lines.map((line) {
    final product = line.product;
    final qty = int.tryParse(line.quantityController.text.trim());
    if (product == null || qty == null || qty <= 0) {
      throw const FormatException('Invalid product line');
    }
    return OperationLineModel(productId: product.id, quantity: qty);
  }).toList();
}

String? validateProductLines(List<ProductLineEntry> lines) {
  if (lines.isEmpty) return 'Ajoutez au moins un produit';
  for (final line in lines) {
    if (line.product == null) return 'Sélectionnez un produit pour chaque ligne';
    final qty = int.tryParse(line.quantityController.text.trim());
    if (qty == null || qty <= 0) return 'Quantité invalide';
  }
  return null;
}
