import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'forbidden_access_view.dart';
import 'permission_guard.dart';

/// Restricts user-management screens to [AuthProvider.canManageUsers].
class ManageUsersGuard extends StatelessWidget {
  final Widget child;

  const ManageUsersGuard({super.key, required this.child});

  static const String forbiddenMessage = ForbiddenAccessView.message;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return PermissionGuard(allowed: auth.canManageUsers, child: child);
  }
}
