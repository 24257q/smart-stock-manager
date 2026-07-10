import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../models/warehouse_intelligence_model.dart';
import '../../services/warehouse_intelligence_service.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class WarehouseIntelligenceScreen extends StatefulWidget {
  const WarehouseIntelligenceScreen({super.key});

  @override
  State<WarehouseIntelligenceScreen> createState() =>
      _WarehouseIntelligenceScreenState();
}

class _WarehouseIntelligenceScreenState extends State<WarehouseIntelligenceScreen>
    with SingleTickerProviderStateMixin {
  final WarehouseIntelligenceService _service = WarehouseIntelligenceService();
  late TabController _tabController;

  bool _isLoading = true;
  String? _errorMessage;
  List<WarehouseMetricsModel> _metrics = [];
  List<RedistributionSuggestionModel> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _service.getAllMetrics(),
        _service.getRedistributionSuggestions(),
      ]);
      if (!mounted) return;
      setState(() {
        _metrics = results[0] as List<WarehouseMetricsModel>;
        _suggestions = results[1] as List<RedistributionSuggestionModel>;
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
        _errorMessage = 'Impossible de charger l\'analyse entrepôts';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Intelligence entrepôts'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Performance'),
            Tab(text: 'Redistribution'),
          ],
        ),
      ),
      body: _isLoading
          ? const LoadingView(message: 'Analyse en cours...')
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _load)
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildMetricsTab(),
                    _buildSuggestionsTab(),
                  ],
                ),
    );
  }

  Widget _buildMetricsTab() {
    if (_metrics.isEmpty) {
      return const EmptyView(message: 'Aucun entrepôt à analyser');
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(120),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Guide des indicateurs', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('Score : santé globale de l\'entrepôt (0-100 %). 100 = tous les produits sont bien approvisionnés.'),
                  SizedBox(height: 4),
                  Text('Produits : nombre de références stockées dans l\'entrepôt.'),
                  SizedBox(height: 4),
                  Text('Unités : quantité totale en stock (toutes références).'),
                  SizedBox(height: 4),
                  Text('Sains : produits entre le seuil min et 2× le seuil (stock optimal).'),
                  SizedBox(height: 4),
                  Text('Sous-stock : quantité > 0 mais ≤ seuil minimum.'),
                  SizedBox(height: 4),
                  Text('Surstock : quantité > 2× le seuil minimum (trop de stock).'),
                  SizedBox(height: 4),
                  Text('Rupture : produits à quantité 0.'),
                  SizedBox(height: 4),
                  Text('Rotation 30j : sorties+transferts des 30 derniers jours ÷ stock total (plus élevé = stock plus actif).'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ..._metrics.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildMetricCard(context, m),
              )),
        ],
      ),
    );
  }

  Widget _buildMetricCard(BuildContext context, WarehouseMetricsModel m) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(m.warehouseName, style: Theme.of(context).textTheme.titleMedium),
                ),
                StatusBadge(
                  label: m.performanceLabel,
                  variant: m.performanceLabel == 'EXCELLENT' || m.performanceLabel == 'GOOD'
                      ? StatusBadgeVariant.success
                      : m.performanceLabel == 'FAIR'
                          ? StatusBadgeVariant.warning
                          : StatusBadgeVariant.danger,
                ),
              ],
            ),
            if (m.location != null) Text(m.location!, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _stat('Score', '${m.performanceScore}%'),
                _stat('Produits', '${m.totalProducts}'),
                _stat('Unités', '${m.totalUnits}'),
                _stat('Sains', '${m.healthyStockCount}'),
                _stat('Sous-stock', '${m.understockCount}'),
                _stat('Surstock', '${m.overstockCount}'),
                _stat('Rupture', '${m.outOfStockCount}'),
                _stat('Rotation 30j', '${m.turnoverRate30Days}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildSuggestionsTab() {
    if (_suggestions.isEmpty) {
      return const EmptyView(message: 'Aucune suggestion de redistribution');
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final s = _suggestions[index];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.compare_arrows),
              title: Text(s.productName),
              subtitle: Text(
                '${s.fromWarehouseName} (${s.fromQuantity}) → ${s.toWarehouseName} (${s.toQuantity})\n'
                'Suggestion : transférer ${s.suggestedQuantity} unités',
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                context.push(
                  '/movements/transfer?sourceWarehouseId=${s.fromWarehouseId}'
                  '&destWarehouseId=${s.toWarehouseId}'
                  '&productId=${s.productId}'
                  '&quantity=${s.suggestedQuantity}',
                );
              },
            ),
          );
        },
      ),
    );
  }
}
