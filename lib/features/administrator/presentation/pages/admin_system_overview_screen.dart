import 'package:flutter/material.dart';

import '../widgets/admin_widgets.dart';

class AdminSystemOverviewScreen extends StatelessWidget {
  const AdminSystemOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AdminPageHeader(
              title: 'System overview',
              subtitle: 'Platform health and activity',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                children: const [
                  AdminCard(
                    child: Text(
                      'Live infrastructure health and platform activity are not available in the app yet. No sample metrics are shown.',
                      style: TextStyle(height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
