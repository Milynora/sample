import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

// A bell that counts only the updates not yet seen on this phone.
// Each key is one update, such as "orderId:status".
class NotificationBell extends StatefulWidget {
  const NotificationBell({
    super.key,
    required this.userId,
    required this.keys,
    required this.onOpen,
  });

  final String userId;
  final List<String> keys;
  final ValueChanged<Set<String>> onOpen; // receives the unread keys

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  Set<String>? _seen; // null while loading

  String get _storageKey => 'seen_notifications_${widget.userId}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var seen = <String>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      seen = (prefs.getStringList(_storageKey) ?? const []).toSet();
    } catch (error) {
      debugPrint('NotificationBell load error: $error');
    }
    if (mounted) setState(() => _seen = seen);
  }

  Set<String> get _unread {
    final seen = _seen;
    return seen == null ? {} : widget.keys.toSet().difference(seen);
  }

  Future<void> _open() async {
    final unread = _unread;
    final current = widget.keys.toSet();
    setState(() => _seen = current);
    widget.onOpen(unread);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_storageKey, current.toList());
    } catch (error) {
      debugPrint('NotificationBell save error: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _unread.length;
    return IconButton(
      tooltip: 'Notifications',
      onPressed: _open,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(LucideIcons.bell),
      ),
    );
  }
}
