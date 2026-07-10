import 'package:flutter/material.dart';

import '../models/transport_task_model.dart';

class TransportProductsCard extends StatelessWidget {
  final List<TransportTaskItemModel> items;
  final int fallbackQuantity;
  final String? fallbackProductName;

  const TransportProductsCard({
    super.key,
    required this.items,
    required this.fallbackQuantity,
    this.fallbackProductName,
  });

  @override
  Widget build(BuildContext context) {
    final lines = items.isNotEmpty
        ? items
        : [
            if (fallbackProductName != null)
              TransportTaskItemModel(
                id: 0,
                productId: 0,
                productName: fallbackProductName!,
                quantity: fallbackQuantity,
              ),
          ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Produits (${lines.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            ...lines.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          if (item.productReference != null &&
                              item.productReference!.isNotEmpty)
                            Text(
                              item.productReference!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          Text('Quantité : ${item.quantity}'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
