import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants.dart';
import '../../../../core/format.dart';
import '../../../../theme/app_colors.dart';
import '../../../customer/presentation/widgets/customer_widgets.dart';
import '../../domain/owner_models.dart';
import '../widgets/owner_widgets.dart';

enum _ReportPeriod { today, thisWeek, thisMonth, range }

enum _ExportFormat { csv, pdf }

class OwnerReportsScreen extends StatefulWidget {
  const OwnerReportsScreen({super.key, required this.orders});

  final List<OwnerOrder> orders;

  @override
  State<OwnerReportsScreen> createState() => _OwnerReportsScreenState();
}

class _OwnerReportsScreenState extends State<OwnerReportsScreen> {
  _ReportPeriod _period = _ReportPeriod.thisWeek;
  DateTimeRange? _customRange;
  bool _isExporting = false;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final periodRange = _periodRange(now);
    final buckets = _buildBuckets(periodRange);
    final completedOrders =
        widget.orders.where((order) {
          final createdAt = order.createdAt?.toLocal();
          return order.source != null &&
              order.statusValue == OrderStatus.delivered &&
              createdAt != null &&
              !createdAt.isBefore(periodRange.start) &&
              createdAt.isBefore(periodRange.end);
        }).toList()..sort(
          (first, second) => second.createdAt!.compareTo(first.createdAt!),
        );
    final revenue = completedOrders.fold<double>(
      0,
      (total, order) => total + order.source!.subtotal,
    );
    final productSales = _productSales(completedOrders);
    final chartValues = [
      for (final bucket in buckets)
        completedOrders
            .where((order) {
              final createdAt = order.createdAt!.toLocal();
              return !createdAt.isBefore(bucket.start) &&
                  createdAt.isBefore(bucket.end);
            })
            .fold<double>(0, (total, order) => total + order.source!.subtotal),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OwnerPageHeader(
              title: 'Sales reports',
              subtitle: 'Completed orders from your station',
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
                      onSelected: (format) => _exportReport(
                        format,
                        completedOrders,
                        revenue,
                        productSales,
                        periodRange,
                      ),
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
                  Row(
                    children: [
                      Expanded(
                        child: _ReportMetric(
                          label: 'Revenue',
                          value: formatPeso(revenue),
                          icon: LucideIcons.coins,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ReportMetric(
                          label: 'Completed orders',
                          value: '${completedOrders.length}',
                          icon: LucideIcons.receiptText,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  CustomerCard(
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lightBlue,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _periodLabel(periodRange),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 150,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _SalesChartPainter(values: chartValues),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final bucket in buckets)
                              Flexible(
                                child: Text(
                                  bucket.label,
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
                  const Text(
                    'Top products',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  if (productSales.isEmpty)
                    const CustomerCard(
                      child: Text(
                        'No completed product sales in this period.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    for (final product in productSales.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _TopProduct(
                          name: product.name,
                          quantity: '${product.quantity} sold',
                          revenue: formatPeso(product.revenue),
                          progress: productSales.first.revenue == 0
                              ? 0
                              : product.revenue / productSales.first.revenue,
                        ),
                      ),
                  if (completedOrders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'No completed orders during this period.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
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

  String _periodLabel(DateTimeRange range) => switch (_period) {
    _ReportPeriod.today => 'Today',
    _ReportPeriod.thisWeek => 'This week',
    _ReportPeriod.thisMonth => 'This month',
    _ReportPeriod.range =>
      '${formatDate(range.start)} - ${formatDate(range.end.subtract(const Duration(days: 1)))}',
  };

  DateTimeRange _periodRange(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case _ReportPeriod.today:
        return DateTimeRange(
          start: today,
          end: today.add(const Duration(days: 1)),
        );
      case _ReportPeriod.thisWeek:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(
          start: monday,
          end: monday.add(const Duration(days: 7)),
        );
      case _ReportPeriod.thisMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month),
          end: DateTime(now.year, now.month + 1),
        );
      case _ReportPeriod.range:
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

  List<_ReportBucket> _buildBuckets(DateTimeRange range) {
    final dayCount = range.end.difference(range.start).inDays;
    if (_period == _ReportPeriod.today) {
      return [
        for (var hour = 0; hour < 24; hour += 4)
          _ReportBucket(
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
    if (_period == _ReportPeriod.thisWeek ||
        (_period == _ReportPeriod.range && dayCount <= 14)) {
      return [
        for (var index = 0; index < dayCount; index++)
          _ReportBucket(
            label: _weekdayLabel(
              range.start.add(Duration(days: index)).weekday,
            ),
            start: range.start.add(Duration(days: index)),
            end: range.start.add(Duration(days: index + 1)),
          ),
      ];
    }
    if (_period == _ReportPeriod.thisMonth || dayCount <= 90) {
      return [
        for (var offset = 0, week = 1; offset < dayCount; offset += 7, week++)
          _ReportBucket(
            label: 'Week $week',
            start: range.start.add(Duration(days: offset)),
            end: _minDate(
              range.start.add(Duration(days: offset + 7)),
              range.end,
            ),
          ),
      ];
    }
    final buckets = <_ReportBucket>[];
    var cursor = range.start;
    while (cursor.isBefore(range.end)) {
      final end = _minDate(DateTime(cursor.year, cursor.month + 1), range.end);
      buckets.add(
        _ReportBucket(label: _monthName(cursor.month), start: cursor, end: end),
      );
      cursor = end;
    }
    return buckets;
  }

  List<_ProductSales> _productSales(List<OwnerOrder> orders) {
    final totals = <String, _ProductSales>{};
    for (final order in orders) {
      for (final item in order.source!.items) {
        final current = totals[item.name];
        totals[item.name] = _ProductSales(
          name: item.name,
          quantity: (current?.quantity ?? 0) + item.qty,
          revenue: (current?.revenue ?? 0) + item.lineTotal,
        );
      }
    }
    return totals.values.toList()
      ..sort((first, second) => second.revenue.compareTo(first.revenue));
  }

  Future<void> _showPeriodPicker() async {
    final selection = await showModalBottomSheet<_ReportPeriod>(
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
            for (final period in _ReportPeriod.values)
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

  String _periodName(_ReportPeriod period) => switch (period) {
    _ReportPeriod.today => 'Today',
    _ReportPeriod.thisWeek => 'This week',
    _ReportPeriod.thisMonth => 'This month',
    _ReportPeriod.range => 'Custom range',
  };

  Future<void> _selectPeriod(_ReportPeriod period) async {
    if (period != _ReportPeriod.range) {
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
      _period = _ReportPeriod.range;
    });
  }

  Future<void> _exportReport(
    _ExportFormat format,
    List<OwnerOrder> orders,
    double revenue,
    List<_ProductSales> productSales,
    DateTimeRange range,
  ) async {
    setState(() => _isExporting = true);
    try {
      final filename = _fileName(range, format);
      if (format == _ExportFormat.csv) {
        await _exportCsv(filename, orders, revenue, range);
      } else {
        await _exportPdf(filename, orders, revenue, productSales, range);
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
    List<OwnerOrder> orders,
    double revenue,
    DateTimeRange range,
  ) async {
    final rows = <List<String>>[
      ['H2Go Station Sales Report'],
      ['Period', _periodLabel(range)],
      ['Sales revenue (PHP)', revenue.toStringAsFixed(2)],
      ['Completed orders', '${orders.length}'],
      [],
      [
        'Order number',
        'Order date',
        'Customer',
        'Products',
        'Payment method',
        'Subtotal (PHP)',
        'Delivery fee (PHP)',
        'Total (PHP)',
      ],
      for (final order in orders)
        [
          order.number,
          formatDateTime(order.createdAt!.toLocal()),
          order.customer,
          order.source!.items
              .map((item) => '${item.name} x${item.qty}')
              .join('; '),
          order.paymentName,
          order.source!.subtotal.toStringAsFixed(2),
          order.source!.deliveryFee.toStringAsFixed(2),
          order.source!.total.toStringAsFixed(2),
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
      subject: 'H2Go station sales report',
      text: 'Sales report: ${_periodLabel(range)}',
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    );
  }

  Future<void> _exportPdf(
    String filename,
    List<OwnerOrder> orders,
    double revenue,
    List<_ProductSales> productSales,
    DateTimeRange range,
  ) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'H2Go Station Sales Report',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Period: ${_periodLabel(range)}'),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              pw.Expanded(child: pw.Text('Sales revenue')),
              pw.Text('PHP ${revenue.toStringAsFixed(2)}'),
            ],
          ),
          pw.Row(
            children: [
              pw.Expanded(child: pw.Text('Completed orders')),
              pw.Text('${orders.length}'),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Completed orders',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Order',
              'Date',
              'Customer',
              'Products',
              'Subtotal',
              'Total',
            ],
            data: [
              for (final order in orders)
                [
                  order.number,
                  formatDateTime(order.createdAt!.toLocal()),
                  order.customer,
                  order.source!.items
                      .map((item) => '${item.name} x${item.qty}')
                      .join(', '),
                  order.source!.subtotal.toStringAsFixed(2),
                  order.source!.total.toStringAsFixed(2),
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
          if (orders.isEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('No completed orders in this period.'),
          ],
          if (productSales.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'Top products',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: const ['Product', 'Quantity sold', 'Sales (PHP)'],
              data: [
                for (final product in productSales.take(5))
                  [
                    product.name,
                    '${product.quantity}',
                    product.revenue.toStringAsFixed(2),
                  ],
              ],
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.teal800,
              ),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.all(5),
            ),
          ],
        ],
      ),
    );
    await Printing.sharePdf(
      bytes: await document.save(),
      filename: filename,
      subject: 'H2Go station sales report',
    );
  }

  String _fileName(DateTimeRange range, _ExportFormat format) {
    final start = _dateKey(range.start);
    final end = _dateKey(range.end.subtract(const Duration(days: 1)));
    final extension = format == _ExportFormat.csv ? 'csv' : 'pdf';
    return 'h2go-station-sales-$start-$end.$extension';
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

String _monthName(int month) => const [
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

class _ReportBucket {
  const _ReportBucket({
    required this.label,
    required this.start,
    required this.end,
  });

  final String label;
  final DateTime start;
  final DateTime end;
}

class _ProductSales {
  const _ProductSales({
    required this.name,
    required this.quantity,
    required this.revenue,
  });

  final String name;
  final int quantity;
  final double revenue;
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          Text(
            label,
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

class _SalesChartPainter extends CustomPainter {
  const _SalesChartPainter({required this.values});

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
    final maximum = values.fold<double>(
      0,
      (value, item) => item > value ? item : value,
    );
    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          size.width * index / (values.length - 1).clamp(1, values.length),
          maximum == 0
              ? size.height
              : size.height * (1 - values[index] / maximum),
        ),
    ];
    if (points.length == 1) {
      points[0] = Offset(size.width / 2, points[0].dy);
    }

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final middleX = (previous.dx + current.dx) / 2;
      line.cubicTo(
        middleX,
        previous.dy,
        middleX,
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
  bool shouldRepaint(covariant _SalesChartPainter oldDelegate) =>
      oldDelegate.values != values;
}

class _TopProduct extends StatelessWidget {
  const _TopProduct({
    required this.name,
    required this.quantity,
    required this.revenue,
    required this.progress,
  });

  final String name;
  final String quantity;
  final String revenue;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                revenue,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  quantity,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: AppColors.lightBlue,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
