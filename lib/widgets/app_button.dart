import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

class AppButton extends StatelessWidget {
  final String label;

  const AppButton({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {},
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.cobalt,
        foregroundColor: AppColors.white,
        minimumSize: const Size(double.infinity, AppMetrics.buttonHeightLarge),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
      ),
      child: Text(label, style: AppTypography.labelLarge),
    );
  }
}
