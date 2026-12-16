import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../model/customer.dart';
import '../../../../services/customer_service.dart';
import '../../../../theme/app_components.dart';
import '../widgets/owner_widgets.dart';

// The station's registered customers, A to Z.
class OwnerCustomersScreen extends StatefulWidget {
  const OwnerCustomersScreen({super.key, required this.stationId});

  final String stationId;

  @override
  State<OwnerCustomersScreen> createState() => _OwnerCustomersScreenState();
}

class _OwnerCustomersScreenState extends State<OwnerCustomersScreen> {
  late final Stream<List<Customer>> _customers = CustomerService()
      .watchStationCustomers(widget.stationId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Customers',
              subtitle: 'People registered to your station',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: StreamBuilder<List<Customer>>(
                stream: _customers,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Unable to load customers.'),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final customers = snapshot.data!;
                  if (customers.isEmpty) {
                    return const Center(
                      child: AppEmptyState(
                        icon: LucideIcons.usersRound,
                        title: 'No customers yet',
                        message:
                            'Customers who join with your station code show up here.',
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: customers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final customer = customers[index];
                      final details = [
                        customer.phone,
                        customer.address,
                        customer.landmark,
                      ].where((value) => value.trim().isNotEmpty).join('\n');
                      return Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          leading: const AppIconBadge(
                            icon: LucideIcons.userRound,
                            size: 42,
                          ),
                          title: Text(customer.name),
                          subtitle: details.isEmpty ? null : Text(details),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
