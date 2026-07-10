import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/responsive.dart';
import '../models/product_model.dart';

/// Opens a searchable product picker in a constrained bottom sheet (mobile)
/// or dialog (wider screens).
Future<ProductModel?> showProductPicker({
  required BuildContext context,
  required List<ProductModel> products,
  ProductModel? selected,
}) {
  final useSheet = Responsive.isPhone(context);

  if (useSheet) {
    return showModalBottomSheet<ProductModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => _ProductPickerSheet(
        products: products,
        selected: selected,
      ),
    );
  }

  return showDialog<ProductModel>(
    context: context,
    builder: (ctx) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 520),
        child: _ProductPickerSheet(
          products: products,
          selected: selected,
        ),
      ),
    ),
  );
}

class _ProductPickerSheet extends StatefulWidget {
  final List<ProductModel> products;
  final ProductModel? selected;

  const _ProductPickerSheet({
    required this.products,
    this.selected,
  });

  @override
  State<_ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<_ProductPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProductModel> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.products;
    return widget.products.where((p) {
      final ref = p.reference?.toLowerCase() ?? '';
      return p.name.toLowerCase().contains(q) ||
          ref.contains(q) ||
          (p.barcode?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filtered;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.65;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Text(
                'Sélectionner un produit',
                style: theme.textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Rechercher par nom ou référence…',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Text(
                          _query.isEmpty
                              ? 'Aucun produit disponible'
                              : 'Aucun résultat pour « $_query »',
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final product = filtered[index];
                        final isSelected = widget.selected?.id == product.id;
                        return ListTile(
                          title: Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: product.reference != null
                              ? Text(
                                  product.reference!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : null,
                          trailing: isSelected
                              ? Icon(
                                  Icons.check_circle,
                                  color: theme.colorScheme.primary,
                                )
                              : null,
                          selected: isSelected,
                          onTap: () => Navigator.pop(context, product),
                        );
                      },
                    ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

/// Tap-to-open product selector suitable for movement forms.
class ProductPickerField extends StatelessWidget {
  final ProductModel? value;
  final List<ProductModel> products;
  final ValueChanged<ProductModel?>? onChanged;
  final String label;
  final String? errorText;
  final bool enabled;

  const ProductPickerField({
    super.key,
    required this.value,
    required this.products,
    required this.onChanged,
    this.label = 'Produit *',
    this.errorText,
    this.enabled = true,
  });

  String _displayLabel(ProductModel p) {
    final ref = p.reference;
    if (ref != null && ref.isNotEmpty) return '${p.name} ($ref)';
    return p.name;
  }

  Future<void> _openPicker(BuildContext context) async {
    if (!enabled || onChanged == null) return;
    final picked = await showProductPicker(
      context: context,
      products: products,
      selected: value,
    );
    if (picked != null) onChanged!(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasError = errorText != null && errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: enabled ? () => _openPicker(context) : null,
          borderRadius: BorderRadius.circular(4),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
              errorText: hasError ? errorText : null,
              suffixIcon: const Icon(Icons.arrow_drop_down),
            ),
            child: Text(
              value != null ? _displayLabel(value!) : 'Appuyez pour choisir',
              style: value != null
                  ? theme.textTheme.bodyLarge
                  : theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}
