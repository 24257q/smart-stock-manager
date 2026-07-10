import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/routing/app_routes.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../providers/auth_provider.dart';
import 'app_button.dart';
import 'app_card.dart';

class ForbiddenAccessView extends StatelessWidget {
  const ForbiddenAccessView({super.key});

  static const String message =
      'Accès refusé : vous n\'avez pas les permissions nécessaires.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accès refusé')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.dangerLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 40,
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Retour à l\'accueil',
                  expanded: true,
                  icon: Icons.home_outlined,
                  onPressed: () {
                    final auth = context.read<AuthProvider>();
                    context.go(AppRoutes.homeForRole(auth.currentUser?.appRole));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
