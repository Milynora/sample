import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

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
                  if (widget.station != null &&
                      widget.station!.stationCode.isNotEmpty) ...[
                    _StationQrCard(station: widget.station!),
                    const SizedBox(height: 14),
                  ],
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

// The station's QR code: customers scan it on the gallon to join the station.
class _StationQrCard extends StatelessWidget {
  const _StationQrCard({required this.station});

  final backend_station.Station station;

  Future<void> _print() {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Center(
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                station.name,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 30,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Scan to order with H2Go',
                style: const pw.TextStyle(fontSize: 18),
              ),
              pw.SizedBox(height: 28),
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: station.stationCode,
                width: 300,
                height: 300,
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Station code: ${station.stationCode}',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Printing.layoutPdf(
      name: '${station.name} QR code',
      onLayout: (_) => doc.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      child: Column(
        children: [
          const Text(
            'Station QR code',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Print it and put it on your gallons. Customers scan it to join your station.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),
          QrImageView(
            data: station.stationCode,
            size: 200,
            backgroundColor: Colors.white,
          ),
          const SizedBox(height: 8),
          SelectableText(
            station.stationCode,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: station.stationCode),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Station code copied.')),
                    );
                  },
                  icon: const Icon(LucideIcons.copy, size: 18),
                  label: const Text('Copy code'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _print,
                  icon: const Icon(LucideIcons.printer, size: 18),
                  label: const Text('Print QR'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
