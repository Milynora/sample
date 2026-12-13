import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/format.dart';
import '../../../../theme/app_colors.dart';
import '../../domain/admin_models.dart';
import '../widgets/admin_widgets.dart';

enum _RevenuePeriod { daily, weekly, monthly, range }

enum _ExportFormat { csv, pdf }

class AdminPlatformRevenueReportScreen extends StatefulWidget {
  const AdminPlatformRevenueReportScreen({super.key, required this.requests});

  final List<SubscriptionRequest> requests;

  @override
  State<AdminPlatformRevenueReportScreen> createState() =>
      _AdminPlatformRevenueReportScreenState();
}

class _AdminPlatformRevenueReportScreenState
    extends State<AdminPlatformRevenueReportScreen> {
  _RevenuePeriod _period = _RevenuePeriod.monthly;
  DateTimeRange? _customRange;
  bool _isExporting = false;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final periodRange = _periodRange(now);
    final payments =
        widget.requests.where((request) {
          final reviewedAt = request.reviewedAt?.toLocal();
          return request.status == 'Approved' &&
              reviewedAt != null &&
              !reviewedAt.isBefore(periodRange.start) &&
              reviewedAt.isBefore(periodRange.end);
        }).toList()..sort(
          (first, second) => second.reviewedAt!.compareTo(first.reviewedAt!),
        );
    final total = payments.fold<double>(
      0,
      (sum, request) => sum + request.amount,
    );
    final buckets = _buildBuckets(periodRange);
    final bucketValues = [
      for (final bucket in buckets)
        payments
            .where((request) {
              final reviewedAt = request.reviewedAt!.toLocal();
              return !reviewedAt.isBefore(bucket.start) &&
                  reviewedAt.isBefore(bucket.end);
            })
            .fold<double>(0, (sum, request) => sum + request.amount),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AdminPageHeader(
              title: 'Platform revenue',
              subtitle: 'Approved subscription payments',
              onBack: () => Navigator.of(context).pop(),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Choose report period',
                    onPressed: _showPeriodPicker,
                    icon: const Icon(LucideIcons.calendarDays),
                  ),
                  if (_isExporting)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else
                    PopupMenuButton<_ExportFormat>(
                      tooltip: 'Export report',
                      icon: const Icon(LucideIcons.download),
                      onSelected: (format) =>
                          _exportReport(format, payments, total, periodRange),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: _ExportFormat.csv,
                          child: Row(
                            children: [
                              Icon(LucideIcons.fileSpreadsheet, size: 18),
                              SizedBox(width: 10),
                              Text('Export CSV'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: _ExportFormat.pdf,
                          child: Row(
                            children: [
                              Icon(LucideIcons.fileText, size: 18),
                              SizedBox(width: 10),
                              Text('Export PDF'),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                children: [
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _RevenueMetric(
                          label: 'Platform revenue',
                          value: peso(total),
                          icon: LucideIcons.coins,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RevenueMetric(
                          label: 'Approved payments',
                          value: '${payments.length}',
                          icon: LucideIcons.receiptText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Revenue trend',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Text(
                              _periodLabel(periodRange),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 150,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _RevenueChartPainter(values: bucketValues),
                          ),
                        ),
                        const SizedBox(height: 9),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final bucket in buckets)
                              Flexible(
                                child: Text(
                                  bucket.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  AdminSectionTitle(
                    title: 'Approved payments (${payments.length})',
                  ),
                  const SizedBox(height: 10),
                  if (payments.isEmpty)
                    const AdminCard(
                      child: Text(
                        'No subscription payments were approved in this period.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    for (final request in payments)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _ApprovedPaymentCard(request: request),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPeriodPicker() async {
    final selection = await showModalBottomSheet<_RevenuePeriod>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Report period',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (final period in _RevenuePeriod.values)
              ListTile(
                leading: const Icon(LucideIcons.calendarDays),
                title: Text(_periodName(period)),
                trailing: period == _period
                    ? const Icon(LucideIcons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(period),
              ),
          ],
        ),
      ),
    );
    if (selection != null && mounted) await _selectPeriod(selection);
  }

  String _periodName(_RevenuePeriod period) => switch (period) {
    _RevenuePeriod.daily => 'Today',
    _RevenuePeriod.weekly => 'This week',
    _RevenuePeriod.monthly => 'This month',
    _RevenuePeriod.range => 'Custom range',
  };

  Future<void> _selectPeriod(_RevenuePeriod period) async {
    if (period != _RevenuePeriod.range) {
      setState(() => _period = period);
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial =
        _customRange ??
        DateTimeRange(
          start: today.subtract(const Duration(days: 6)),
          end: today,
        );
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: today,
      initialDateRange: initial,
      helpText: 'Choose report date range',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _customRange = DateTimeRange(
        start: _dateOnly(selected.start),
        end: _dateOnly(selected.end),
      );
      _period = _RevenuePeriod.range;
    });
  }

  DateTimeRange _periodRange(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case _RevenuePeriod.daily:
        return DateTimeRange(
          start: today,
          end: today.add(const Duration(days: 1)),
        );
      case _RevenuePeriod.weekly:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(
          start: monday,
          end: monday.add(const Duration(days: 7)),
        );
      case _RevenuePeriod.monthly:
        return DateTimeRange(
          start: DateTime(now.year, now.month),
          end: DateTime(now.year, now.month + 1),
        );
      case _RevenuePeriod.range:
        final selected = _customRange;
        if (selected == null) {
          return DateTimeRange(
            start: DateTime(now.year, now.month),
            end: DateTime(now.year, now.month + 1),
          );
        }
        return DateTimeRange(
          start: _dateOnly(selected.start),
          end: _dateOnly(selected.end).add(const Duration(days: 1)),
        );
    }
  }

  List<_RevenueBucket> _buildBuckets(DateTimeRange range) {
    final dayCount = range.end.difference(range.start).inDays;
    if (_period == _RevenuePeriod.daily) {
      return [
        for (var hour = 0; hour < 24; hour += 4)
          _RevenueBucket(
            label: hour == 0
                ? '12a'
                : hour == 12
                ? '12p'
                : hour < 12
                ? '${hour}a'
                : '${hour - 12}p',
            start: range.start.add(Duration(hours: hour)),
            end: range.start.add(Duration(hours: hour + 4)),
          ),
      ];
    }
    if (_period == _RevenuePeriod.weekly ||
        (_period == _RevenuePeriod.range && dayCount <= 14)) {
      return [
        for (var index = 0; index < dayCount; index++)
          _RevenueBucket(
            label: _weekdayLabel(
              range.start.add(Duration(days: index)).weekday,
            ),
            start: range.start.add(Duration(days: index)),
            end: range.start.add(Duration(days: index + 1)),
          ),
      ];
    }
    if (_period == _RevenuePeriod.monthly || dayCount <= 90) {
      return [
        for (var offset = 0, week = 1; offset < dayCount; offset += 7, week++)
          _RevenueBucket(
            label: 'Week $week',
            start: range.start.add(Duration(days: offset)),
            end: _minDate(
              range.start.add(Duration(days: offset + 7)),
              range.end,
            ),
          ),
      ];
    }

    final buckets = <_RevenueBucket>[];
    var cursor = range.start;
    while (cursor.isBefore(range.end)) {
      final nextMonth = DateTime(cursor.year, cursor.month + 1);
      final end = _minDate(nextMonth, range.end);
      buckets.add(
        _RevenueBucket(
          label: _monthLabel(cursor.month),
          start: cursor,
          end: end,
        ),
      );
      cursor = end;
    }
    return buckets;
  }

  String _periodLabel(DateTimeRange range) {
    return switch (_period) {
      _RevenuePeriod.daily => 'Today',
      _RevenuePeriod.weekly => 'This week',
      _RevenuePeriod.monthly => 'This month',
      _RevenuePeriod.range =>
        '${formatDate(range.start)} – ${formatDate(range.end.subtract(const Duration(days: 1)))}',
    };
  }

  Future<void> _exportReport(
    _ExportFormat format,
    List<SubscriptionRequest> payments,
    double total,
    DateTimeRange range,
  ) async {
    setState(() => _isExporting = true);
    try {
      final filename = _fileName(range, format);
      if (format == _ExportFormat.csv) {
        await _exportCsv(filename, payments, total, range);
      } else {
        await _exportPdf(filename, payments, total, range);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to export this report.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportCsv(
    String filename,
    List<SubscriptionRequest> payments,
    double total,
    DateTimeRange range,
  ) async {
    final rows = <List<String>>[
      ['H2Go Platform Revenue Report'],
      ['Period', _periodLabel(range)],
      ['Total platform revenue (PHP)', total.toStringAsFixed(2)],
      ['Approved payments', '${payments.length}'],
      [],
      [
        'Approved at',
        'Station',
        'Owner',
        'Plan',
        'Payment method',
        'Reference',
        'Amount (PHP)',
      ],
      for (final request in payments)
        [
          formatDateTime(request.reviewedAt!.toLocal()),
          request.station,
          request.owner,
          request.plan,
          request.source?.methodName ?? '',
          request.source?.referenceNo ?? '',
          request.amount.toStringAsFixed(2),
        ],
    ];
    final csv = rows.map((row) => row.map(_csvCell).join(',')).join('\r\n');
    final box = context.findRenderObject() as RenderBox?;
    await Share.shareXFiles(
      [
        XFile.fromData(
          Uint8List.fromList(utf8.encode('\uFEFF$csv')),
          mimeType: 'text/csv',
          name: filename,
        ),
      ],
      subject: 'H2Go platform revenue report',
      text: 'Revenue report: ${_periodLabel(range)}',
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    );
  }

  Future<void> _exportPdf(
    String filename,
    List<SubscriptionRequest> payments,
    double total,
    DateTimeRange range,
  ) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'H2Go Platform Revenue Report',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Period: ${_periodLabel(range)}'),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              pw.Expanded(child: pw.Text('Total platform revenue')),
              pw.Text('PHP ${total.toStringAsFixed(2)}'),
            ],
          ),
          pw.Row(
            children: [
              pw.Expanded(child: pw.Text('Approved payments')),
              pw.Text('${payments.length}'),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Approved at',
              'Station',
              'Owner',
              'Plan',
              'Payment method',
              'Reference',
              'Amount (PHP)',
            ],
            data: [
              for (final request in payments)
                [
                  formatDateTime(request.reviewedAt!.toLocal()),
                  request.station,
                  request.owner,
                  request.plan,
                  request.source?.methodName ?? '',
                  request.source?.referenceNo ?? '',
                  request.amount.toStringAsFixed(2),
                ],
            ],
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.all(5),
          ),
          if (payments.isEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text('No approved subscription payments in this period.'),
          ],
        ],
      ),
    );
    await Printing.sharePdf(
      bytes: await document.save(),
      filename: filename,
      subject: 'H2Go platform revenue report',
    );
  }

  String _fileName(DateTimeRange range, _ExportFormat format) {
    final start = _dateKey(range.start);
    final end = _dateKey(range.end.subtract(const Duration(days: 1)));
    final extension = format == _ExportFormat.csv ? 'csv' : 'pdf';
    return 'h2go-platform-revenue-$start-$end.$extension';
  }

  String _csvCell(String value) {
    final safeValue = RegExp(r'^[=+\-@]').hasMatch(value) ? "'$value" : value;
    return '"${safeValue.replaceAll('"', '""')}"';
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _minDate(DateTime first, DateTime second) =>
    first.isBefore(second) ? first : second;

String _dateKey(DateTime date) =>
    '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';

String _weekdayLabel(int weekday) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];

String _monthLabel(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];

class _RevenueBucket {
  const _RevenueBucket({
    required this.label,
    required this.start,
    required this.end,
  });

  final String label;
  final DateTime start;
  final DateTime end;
}

class _RevenueMetric extends StatelessWidget {
  const _RevenueMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovedPaymentCard extends StatelessWidget {
  const _ApprovedPaymentCard({required this.request});

  final SubscriptionRequest request;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.store, color: AppColors.primary, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  request.station,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                peso(request.amount),
                style: const TextStyle(
                  color: AppColors.darkBlue,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${request.plan} plan · ${request.owner}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Approved ${formatDateTime(request.reviewedAt!.toLocal())}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueChartPainter extends CustomPainter {
  const _RevenueChartPainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index++) {
      final y = size.height * index / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (values.isEmpty) return;

    final maxValue = values.fold<double>(
      0,
      (maximum, value) => value > maximum ? value : maximum,
    );
    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          values.length == 1
              ? size.width / 2
              : size.width * index / (values.length - 1),
          maxValue == 0
              ? size.height
              : size.height * (1 - values[index] / maxValue),
        ),
    ];

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final midpoint = (previous.dx + current.dx) / 2;
      line.cubicTo(
        midpoint,
        previous.dy,
        midpoint,
        current.dy,
        current.dx,
        current.dy,
      );
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x5587C8F6), Color(0x00FFFFFF)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.primary
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    for (final point in points) {
      canvas.drawCircle(point, 3.5, Paint()..color = AppColors.primary);
      canvas.drawCircle(point, 1.6, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _RevenueChartPainter oldDelegate) =>
      oldDelegate.values != values;
}
