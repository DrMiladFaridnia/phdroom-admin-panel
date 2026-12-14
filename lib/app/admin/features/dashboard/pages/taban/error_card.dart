import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/dash_card.dart';

class ErrorCard extends StatelessWidget {
  const ErrorCard({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DashCard(
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: TabanTheme.red, size: 28),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TabanTheme.ts(13, FontWeight.w600, TabanTheme.text),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(
              'تلاش دوباره',
              style: TabanTheme.ts(13, FontWeight.w700, TabanTheme.deep),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: TabanTheme.deep,
              side: const BorderSide(color: TabanTheme.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
