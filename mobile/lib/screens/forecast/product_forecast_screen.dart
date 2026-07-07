import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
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

  Color _getStatusColor(BuildContext context, ForecastStatus status) {
    switch (status) {
      case ForecastStatus.insufficientData:
        return Theme.of(context).colorScheme.onSurfaceVariant;
      case ForecastStatus.safe:
        return AppColors.success;
      case ForecastStatus.warning:
        return AppColors.accent;
      case ForecastStatus.critical:
        return AppColors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prévision du stock')),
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
                            _buildModelTypeBadge(context, _forecast!.modelTypeLabel),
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
                                    color: _getStatusColor(context, _forecast!.status)
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _getStatusColor(context, _forecast!.status),
                                    ),
                                  ),
                                  child: Text(
                                    _forecast!.status.label,
                                    style: TextStyle(
                                      color: _getStatusColor(context, _forecast!.status),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_forecast!.message != null && _forecast!.message!.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    _forecast!.message!,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontStyle: FontStyle.italic,
                                        ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            _buildStatTile(context, 'Demande prévue (30j)',
                                _forecast!.expectedDemand30Days.toStringAsFixed(1), Icons.insights_outlined),
                            _buildStatTile(context, 'Confiance',
                                '${(_forecast!.confidenceScore * 100).toStringAsFixed(0)}%', Icons.verified_outlined),
                            _buildStatTile(context, 'Risque rupture',
                                _forecast!.shortageRisk ?? 'N/A', Icons.warning_amber_outlined),
                            _buildStatTile(context, 'Stock actuel', '${_forecast!.currentStock}',
                                Icons.inventory_2_outlined),
                            _buildStatTile(context, 'Sorties sur 30 jours',
                                '${_forecast!.totalOutLast30Days}', Icons.logout_outlined),
                            _buildStatTile(context, 'Sorties sur 90 jours',
                                '${_forecast!.totalOutLast90Days}', Icons.history),
                            if (_forecast!.consumptionTrend != null)
                              _buildStatTile(context, 'Tendance', _forecast!.consumptionTrend!,
                                  Icons.show_chart),
                            _buildStatTile(
                                context,
                                'Consommation moyenne / jour',
                                _forecast!.averageDailyConsumption.toStringAsFixed(2),
                                Icons.trending_down_outlined),
                            _buildStatTile(
                                context,
                                'Jours restants estimés',
                                _forecast!.estimatedDaysRemaining?.toStringAsFixed(1) ?? 'N/A',
                                Icons.hourglass_empty_outlined),
                            _buildStatTile(context, 'Quantité conseillée',
                                '${_forecast!.suggestedOrderQuantity}', Icons.shopping_cart_checkout_outlined),
                            const SizedBox(height: 16),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  _forecast!.forecastMethod ??
                                      'Prévision basée sur les mouvements historiques.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
    );
  }

  Widget _buildModelTypeBadge(BuildContext context, String label) {
    final color = Theme.of(context).colorScheme.primary;
    return Chip(
      avatar: Icon(
        label.contains('ML') ? Icons.psychology_outlined : Icons.calculate_outlined,
        size: 18,
        color: color,
      ),
      label: Text(label),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
      backgroundColor: color.withValues(alpha: 0.1),
    );
  }

  Widget _buildStatTile(BuildContext context, String label, String value, IconData icon) {
    final color = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
