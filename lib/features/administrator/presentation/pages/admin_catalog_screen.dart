import 'package:flutter/material.dart';

import '../widgets/admin_widgets.dart';
import 'admin_payment_methods_tab.dart';
import 'admin_plans_tab.dart';
class AdminCatalogScreen extends StatelessWidget {
  const AdminCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              AdminPageHeader(
                title: 'Plans & payments',
                subtitle: 'Configure owner subscriptions',
                onBack: () => Navigator.of(context).pop(),
              ),
              const TabBar(
                tabs: [
                  Tab(text: 'Plans'),
                  Tab(text: 'Payment methods'),
                ],
              ),
              const Expanded(
                child: TabBarView(
                  children: [AdminPlansTab(), AdminPaymentMethodsTab()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
