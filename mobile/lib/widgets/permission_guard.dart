import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'forbidden_access_view.dart';

class PermissionGuard extends StatelessWidget {
  final bool allowed;
  final Widget child;

  const PermissionGuard({
    super.key,
    required this.allowed,
    required this.child,
  });

  static Widget when({
    required BuildContext context,
    required bool Function(AuthProvider auth) check,
    required Widget child,
  }) {
    final auth = context.watch<AuthProvider>();
    return PermissionGuard(allowed: check(auth), child: child);
  }

  @override
  Widget build(BuildContext context) {
    if (!allowed) {
      return const ForbiddenAccessView();
    }
    return child;
  }
}
