import 'package:flutter/material.dart';

import '../../../../core/constants.dart';
import '../../../../model/station.dart' as backend_station;
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../widgets/owner_widgets.dart';

class OwnerStationSettingsScreen extends StatefulWidget {
  const OwnerStationSettingsScreen({super.key, this.station});

  final backend_station.Station? station;

  @override
  State<OwnerStationSettingsScreen> createState() =>
      _OwnerStationSettingsScreenState();
}

class _OwnerStationSettingsScreenState
    extends State<OwnerStationSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Station settings',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  if (widget.station != null) ...[
                    CustomerCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${StationStatus.label(widget.station!.status)} · ${widget.station!.planLabel}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'Order acceptance is controlled by the station subscription and platform approval. Update your plan or contact support if your station is not accepting orders.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else
                    const CustomerCard(
                      child: Text(
                        'Station information is unavailable. Sign in to a station account and try again.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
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
