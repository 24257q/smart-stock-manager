import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'permission_guard.dart';

/// Guards stock IN/OUT movement form routes.
class MovementGuard extends StatelessWidget {
  final Widget child;
  final bool requireAdjustment;

  const MovementGuard({
    super.key,
    required this.child,
    this.requireAdjustment = false,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final allowed = requireAdjustment
        ? auth.canAdjustStock
        : auth.canPerformStockMovements;

    return PermissionGuard(allowed: allowed, child: child);
  }
}

/// Guards warehouse transfer routes (includes STOCK_TRANSPORTER).
class TransferGuard extends StatelessWidget {
  final Widget child;

  const TransferGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final allowed = auth.canPerformTransfers && !auth.isStockTransporter;

    return PermissionGuard(allowed: allowed, child: child);
  }
}
