import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../models/movement_model.dart';
import '../../services/movement_service.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class MovementHistoryScreen extends StatefulWidget {
  const MovementHistoryScreen({super.key});

  @override
  State<MovementHistoryScreen> createState() => _MovementHistoryScreenState();
}

class _MovementHistoryScreenState extends State<MovementHistoryScreen> {
  final MovementService _movementService = MovementService();

  bool _isLoading = true;
  String? _errorMessage;
  List<MovementModel> _movements = [];
  String? _selectedTypeFilter; // null for Tous, 'IN', 'OUT', 'TRANSFER', 'ADJUSTMENT'

  final List<Map<String, String?>> _filterOptions = [
    {'label': 'Tous', 'value': null},
    {'label': 'Entrée', 'value': 'IN'},
    {'label': 'Sortie', 'value': 'OUT'},
    {'label': 'Transfert', 'value': 'TRANSFER'},
    {'label': 'Ajustement', 'value': 'ADJUSTMENT'},
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final history = await _movementService.getHistory(type: _selectedTypeFilter);
      // Sort newest first
      history.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });

      if (!mounted) return;
      setState(() {
        _movements = history;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Impossible de charger l\'historique des mouvements';
        _isLoading = false;
      });
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'IN':
        return Colors.green;
      case 'OUT':
        return Colors.red;
      case 'TRANSFER':
        return Colors.blue;
      case 'ADJUSTMENT':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'IN':
        return 'Entrée';
      case 'OUT':
        return 'Sortie';
      case 'TRANSFER':
        return 'Transfert';
      case 'ADJUSTMENT':
        return 'Ajustement';
      default:
        return type;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique des mouvements')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              color: Theme.of(context).colorScheme.primaryContainer.withAlpha(26),
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "Cet historique permet de suivre toutes les opérations d'entrée, sortie, transfert et ajustement.",
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              children: [
                const Text(
                  'Filtrer par type : ',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _selectedTypeFilter,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(),
                    ),
                    items: _filterOptions.map((opt) {
                      return DropdownMenuItem<String?>(
                        value: opt['value'],
                        child: Text(opt['label']!),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedTypeFilter = value;
                      });
                      _loadHistory();
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const LoadingView(message: 'Chargement de l\'historique...')
                : _errorMessage != null
                    ? ErrorView(message: _errorMessage!, onRetry: _loadHistory)
                    : _movements.isEmpty
                        ? const EmptyView(message: 'Aucun mouvement disponible.')
                        : RefreshIndicator(
                            onRefresh: _loadHistory,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _movements.length,
                              itemBuilder: (context, index) {
                                final movement = _movements[index];
                                final dateStr = movement.createdAt != null
                                    ? DateFormat('dd/MM/yyyy HH:mm').format(movement.createdAt!)
                                    : '-';
                                final typeColor = _getTypeColor(movement.type);

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: typeColor.withAlpha(26),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: typeColor, width: 1),
                                              ),
                                              child: Text(
                                                _getTypeLabel(movement.type),
                                                style: TextStyle(
                                                  color: typeColor,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              dateStr,
                                              style: Theme.of(context).textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          movement.productName ?? 'Produit #${movement.productId}',
                                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        if (movement.productReference != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            'Référence : ${movement.productReference}',
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                        const Divider(height: 20),
                                        if (movement.type == 'TRANSFER') ...[
                                          Row(
                                            children: [
                                              const Icon(Icons.logout, size: 16, color: Colors.grey),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Source : ${movement.sourceWarehouseName ?? 'Inconnu'}',
                                                  style: const TextStyle(fontSize: 13),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(Icons.login, size: 16, color: Colors.grey),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Destination : ${movement.destinationWarehouseName ?? 'Inconnu'}',
                                                  style: const TextStyle(fontSize: 13),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ] else if (movement.type == 'OUT') ...[
                                          Row(
                                            children: [
                                              const Icon(Icons.logout, size: 16, color: Colors.grey),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Entrepôt : ${movement.sourceWarehouseName ?? 'Inconnu'}',
                                                  style: const TextStyle(fontSize: 13),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ] else if (movement.type == 'IN') ...[
                                          Row(
                                            children: [
                                              const Icon(Icons.login, size: 16, color: Colors.grey),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Entrepôt : ${movement.destinationWarehouseName ?? 'Inconnu'}',
                                                  style: const TextStyle(fontSize: 13),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ] else if (movement.type == 'ADJUSTMENT') ...[
                                          Row(
                                            children: [
                                              const Icon(Icons.store, size: 16, color: Colors.grey),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Entrepôt : ${movement.sourceWarehouseName ?? movement.destinationWarehouseName ?? 'Inconnu'}',
                                                  style: const TextStyle(fontSize: 13),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            if (movement.type == 'ADJUSTMENT')
                                              Text(
                                                'Nouvelle quantité : ${movement.newQuantity ?? movement.quantity} (Précédente : ${movement.previousQuantity ?? '-'})',
                                                style: const TextStyle(fontWeight: FontWeight.bold),
                                              )
                                            else
                                              Text(
                                                'Quantité : ${movement.quantity}',
                                                style: const TextStyle(fontWeight: FontWeight.bold),
                                              ),
                                            if (movement.userFullName != null)
                                              Text(
                                                'Par : ${movement.userFullName}',
                                                style: Theme.of(context).textTheme.bodySmall,
                                              ),
                                          ],
                                        ),
                                        if (movement.reason != null && movement.reason!.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            'Raison : ${movement.reason}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontStyle: FontStyle.italic,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
