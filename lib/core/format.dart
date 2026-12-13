// Formatting helpers: one copy, used by every screen.

String peso(num amount) => '₱${amount.toStringAsFixed(2)}';

// 1500 -> 1,500
String withCommas(int n) {
  return n
      .toString()
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

// Nov 21, 2026
String formatDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

// Nov 21, 2026 · 9:30 AM
String formatDateTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${formatDate(d)} · $h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}
