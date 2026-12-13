import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';

class AdminCatalogMessage extends StatelessWidget {
  const AdminCatalogMessage({
    super.key,
    this.message = 'Loading…',
    this.loading = false,
  });

  final String message;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: loading
          ? const CircularProgressIndicator()
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
    );
  }
}

Future<bool> confirmCatalogDelete(BuildContext context, String name) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete item?'),
          content: Text('Delete "$name"? This cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ) ??
      false;
}

void showCatalogResult(
  BuildContext context,
  bool success,
  String error,
  String message,
) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(success ? message : error)));
}
