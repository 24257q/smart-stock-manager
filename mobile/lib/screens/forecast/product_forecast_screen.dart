import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../models/forecast_model.dart';
import '../../services/forecast_service.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class ProductForecastScreen extends StatefulWidget {
  final int productId;

  const ProductForecastScreen({super.key, required this.productId});

  @override
  State<ProductForecastScreen> createState() => _ProductForecastScreenState();
}

class _ProductForecastScreenState extends State<ProductForecastScreen> {
  final ForecastService _forecastService = ForecastService();

  bool _isLoading = true;
  String? _errorMessage;
  ForecastModel? _forecast;

  @override
  void initState() {
    super.initState();
    _loadForecast();
  }

  Future<void> _loadForecast() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final forecast = await _forecastService.getProductForecast(widget.productId);
      if (!mounted) return;
      setState(() {
        _forecast = forecast;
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
        _errorMessage = 'Erreur lors du chargement de la prévision';
        _isLoading = false;
      });
    }
  }

  Color _getStatusColor(ForecastStatus status) {
    switch (status) {
      case ForecastStatus.insufficientData:
        return Colors.grey;
      case ForecastStatus.safe:
        return Colors.green;
      case ForecastStatus.warning:
        return Colors.orange;
      case ForecastStatus.critical:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prévision du stock'),
      ),
      body: _isLoading
          ? const LoadingView(message: 'Chargement de la prévision...')
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadForecast)
              : _forecast == null
                  ? const Center(child: Text('Aucune prévision disponible'))
                  : RefreshIndicator(
                      onRefresh: _loadForecast,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _forecast!.productName ?? 'Produit #${_forecast!.productId}',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Statut de la prévision :',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(_forecast!.status).withAlpha(26),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _getStatusColor(_forecast!.status),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    _forecast!.status.label,
                                    style: TextStyle(
                                      color: _getStatusColor(_forecast!.status),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_forecast!.message != null && _forecast!.message!.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primaryContainer.withAlpha(26),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Theme.of(context).colorScheme.primary.withAlpha(51),
                                  ),
                                ),
                                child: Text(
                                  _forecast!.message!,
                                  style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            _buildStatTile(
                              'Stock actuel',
                              '${_forecast!.currentStock}',
                              Icons.inventory_2_outlined,
                              Colors.blue,
                            ),
                            const SizedBox(height: 12),
                            _buildStatTile(
                              'Sorties sur 30 jours',
                              '${_forecast!.totalOutLast30Days}',
                              Icons.logout_outlined,
                              Colors.redAccent,
                            ),
                            const SizedBox(height: 12),
                            _buildStatTile(
                              'Consommation moyenne / jour',
                              _forecast!.averageDailyConsumption.toStringAsFixed(2),
                              Icons.trending_down_outlined,
                              Colors.orange,
                            ),
                            const SizedBox(height: 12),
                            _buildStatTile(
                              'Jours restants estimés',
                              _forecast!.estimatedDaysRemaining != null
                                  ? _forecast!.estimatedDaysRemaining!.toStringAsFixed(1)
                                  : 'N/A',
                              Icons.hourglass_empty_outlined,
                              Colors.teal,
                            ),
                            const SizedBox(height: 12),
                            _buildStatTile(
                              'Quantité conseillée à commander',
                              '${_forecast!.suggestedOrderQuantity}',
                              Icons.shopping_cart_checkout_outlined,
                              Colors.purple,
                            ),
                            const SizedBox(height: 24),
                            Card(
                              color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(102),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline,
                                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Explication',
                                          style: TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      "Cette prévision est basée sur la consommation récente du stock. Elle est calculée à partir des sorties des 30 derniers jours (ce n'est pas un modèle ML entraîné).",
                                      style: TextStyle(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
    );
  }

  Widget _buildStatTile(String label, String value, IconData icon, Color color) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withAlpha(26),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
