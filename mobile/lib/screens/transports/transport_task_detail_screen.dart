import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:intl/intl.dart';

import 'package:provider/provider.dart';



import '../../core/network/api_exception.dart';

import '../../core/theme/responsive.dart';

import '../../models/transport_task_model.dart';

import '../../providers/auth_provider.dart';

import '../../services/transport_task_service.dart';

import '../../widgets/app_button.dart';

import '../../widgets/error_view.dart';

import '../../widgets/loading_view.dart';

import '../../widgets/status_badge.dart';

import '../../widgets/transport_products_card.dart';

import '../../widgets/transport_route_map.dart';



class TransportTaskDetailScreen extends StatefulWidget {

  final int taskId;



  const TransportTaskDetailScreen({super.key, required this.taskId});



  @override

  State<TransportTaskDetailScreen> createState() =>

      _TransportTaskDetailScreenState();

}



class _TransportTaskDetailScreenState extends State<TransportTaskDetailScreen> {

  final TransportTaskService _service = TransportTaskService();

  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');



  bool _loading = true;

  bool _acting = false;

  String? _error;

  TransportTaskModel? _task;



  @override

  void initState() {

    super.initState();

    _load();

  }



  Future<void> _load() async {

    setState(() {

      _loading = true;

      _error = null;

    });

    try {

      final task = await _service.getTask(widget.taskId);

      if (!mounted) return;

      setState(() {

        _task = task;

        _loading = false;

      });

    } on ApiException catch (e) {

      if (!mounted) return;

      setState(() {

        _error = e.message;

        _loading = false;

      });

    } catch (_) {

      if (!mounted) return;

      setState(() {

        _error = 'Impossible de charger le transport';

        _loading = false;

      });

    }

  }



  Future<void> _take() async {

    final task = _task;

    if (task == null) return;

    setState(() => _acting = true);

    try {

      await _service.takeTask(task);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        const SnackBar(content: Text('Mission prise en charge')),

      );

      await _load();

    } on ApiException catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text(e.message)),

      );

    } finally {

      if (mounted) setState(() => _acting = false);

    }

  }



  String _completeDialogMessage(TransportTaskModel task) {

    final buffer = StringBuffer();

    if (task.taskType == TransportTaskType.clientDelivery) {

      buffer.writeln('Confirmez que la livraison client est terminée.');

    } else {

      buffer.writeln(

        'Confirmez que tous les produits ont été livrés à l\'entrepôt destination.',

      );

    }

    buffer.writeln();

    final items = task.items;

    if (items.isNotEmpty) {

      for (final item in items) {

        buffer.writeln('• ${item.productName} — ${item.quantity} unités');

      }

    } else {

      buffer.writeln('• ${task.productName} — ${task.quantity} unités');

    }

    return buffer.toString().trim();

  }



  Future<void> _complete() async {

    final task = _task;

    if (task == null) return;



    final confirm = await showDialog<bool>(

      context: context,

      builder: (ctx) => AlertDialog(

        title: Text(

          task.taskType == TransportTaskType.clientDelivery

              ? 'Confirmer la livraison'

              : 'Confirmer le transfert',

        ),

        content: Text(_completeDialogMessage(task)),

        actions: [

          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),

          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmer')),

        ],

      ),

    );

    if (confirm != true) return;



    setState(() => _acting = true);

    try {

      await _service.completeTask(task);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(

          content: Text(

            task.taskType == TransportTaskType.clientDelivery

                ? 'Livraison terminée avec succès'

                : 'Transfert terminé avec succès',

          ),

        ),

      );

      context.pop(true);

    } on ApiException catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text(e.message)),

      );

    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _cancel() async {
    final task = _task;
    if (task == null) return;

    final reasonController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler le transport'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Êtes-vous sûr de vouloir annuler ce transport ? '
              'La mission redeviendra disponible pour les autres transporteurs.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Motif d\'annulation',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirm != true || reason.isEmpty) {
      if (confirm == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Le motif d\'annulation est obligatoire')),
        );
      }
      return;
    }

    setState(() => _acting = true);
    try {
      await _service.cancelTask(task, reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transport annulé')),
      );
      context.pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  @override
  Widget build(BuildContext context) {

    final isTransporter = context.watch<AuthProvider>().isStockTransporter;

    final task = _task;



    return Scaffold(

      appBar: AppBar(

        title: Text(task?.displayTitle ?? 'Mission'),

      ),

      body: _loading

          ? const LoadingView(message: 'Chargement...')

          : _error != null

              ? ErrorView(message: _error!, onRetry: _load)

              : task == null

                  ? const SizedBox.shrink()

                  : SingleChildScrollView(

                      padding: EdgeInsets.all(Responsive.pagePadding(context)),

                      child: Column(

                        crossAxisAlignment: CrossAxisAlignment.stretch,

                        children: [

                          Row(

                            children: [

                              Expanded(

                                child: Text(

                                  task.displayTitle,

                                  style: Theme.of(context).textTheme.headlineSmall,

                                ),

                              ),

                              StatusBadge(

                                label: task.statusLabel,

                                variant: task.status == TransportStatus.inProgress

                                    ? StatusBadgeVariant.warning

                                    : task.status == TransportStatus.available

                                        ? StatusBadgeVariant.success

                                        : StatusBadgeVariant.neutral,

                              ),

                            ],

                          ),

                          const SizedBox(height: 16),

                          _infoRow(Icons.category_outlined, 'Type', task.taskType.label),

                          if (task.operationId != null)

                            _infoRow(Icons.tag, 'Opération', '#${task.operationId}'),

                          if (task.clientName != null)

                            _infoRow(Icons.person_outline, 'Client', task.clientName!),

                          _infoRow(Icons.store_outlined, 'De', task.sourceWarehouseName),

                          _infoRow(Icons.place_outlined, 'Vers', task.destinationWarehouseName),

                          const SizedBox(height: 12),

                          TransportProductsCard(

                            items: task.items,

                            fallbackQuantity: task.quantity,

                            fallbackProductName: task.productName,

                          ),

                          if (task.reason != null && task.reason!.isNotEmpty)

                            _infoRow(Icons.notes, 'Motif', task.reason!),

                          if (task.assignedUserName != null)

                            _infoRow(Icons.person_outline, 'Transporteur', task.assignedUserName!),

                          if (task.assignedAt != null)

                            _infoRow(Icons.schedule, 'Pris le', _dateFormat.format(task.assignedAt!)),

                          if (task.completedAt != null)

                            _infoRow(Icons.check_circle_outline, 'Terminé le',

                                _dateFormat.format(task.completedAt!)),

                          const SizedBox(height: 16),

                          TransportRouteMap(

                            transportTaskId: task.id,

                            sourceLat: task.sourceLatitude,

                            sourceLng: task.sourceLongitude,

                            destLat: task.destinationLatitude,

                            destLng: task.destinationLongitude,

                            sourceName: task.sourceWarehouseName,

                            destName: task.destinationWarehouseName,

                            showRoute: task.status == TransportStatus.inProgress ||

                                task.status == TransportStatus.completed,

                          ),

                          const SizedBox(height: 24),

                          if (isTransporter && task.status == TransportStatus.available)

                            AppButton(

                              label: task.taskType == TransportTaskType.clientDelivery

                                  ? 'Prendre cette livraison'

                                  : 'Prendre ce transfert',

                              icon: Icons.play_arrow,

                              isLoading: _acting,

                              expanded: true,

                              onPressed: _take,

                            ),

                          if (isTransporter && task.status == TransportStatus.inProgress)
                            AppButton(
                              label: task.taskType == TransportTaskType.clientDelivery
                                  ? 'Confirmer la livraison'
                                  : 'Confirmer le transfert complet',
                              icon: Icons.check_circle,
                              isLoading: _acting,
                              expanded: true,
                              onPressed: _complete,
                            ),
                          if (isTransporter && task.status == TransportStatus.inProgress) ...[
                            const SizedBox(height: 12),
                            AppButton(
                              label: 'Annuler le transport',
                              icon: Icons.cancel_outlined,
                              isLoading: _acting,
                              expanded: true,
                              variant: AppButtonVariant.outlined,
                              onPressed: _cancel,
                            ),
                          ],

                        ],

                      ),

                    ),

    );

  }



  Widget _infoRow(IconData icon, String label, String value) {

    return Padding(

      padding: const EdgeInsets.only(bottom: 10),

      child: Row(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Icon(icon, size: 20),

          const SizedBox(width: 12),

          Expanded(

            child: Column(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Text(label, style: Theme.of(context).textTheme.bodySmall),

                Text(value, style: Theme.of(context).textTheme.bodyLarge),

              ],

            ),

          ),

        ],

      ),

    );

  }

}


