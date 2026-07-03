import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';

class FormScreenLayout extends StatelessWidget {
  final List<Widget> children;
  final double maxWidth;

  const FormScreenLayout({
    super.key,
    required this.children,
    this.maxWidth = AppSpacing.maxFormWidth,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pagePadding),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}
