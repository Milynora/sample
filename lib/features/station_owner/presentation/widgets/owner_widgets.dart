import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../../../core/app_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../services/station_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_components.dart';

class OwnerPageHeader extends StatelessWidget {
  const OwnerPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.horizontalPadding = 20,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 10, horizontalPadding, 14),
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              tooltip: 'Go back',
              icon: const Icon(LucideIcons.arrowLeft),
            )
          else
            const _StationLogoBadge(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle case final subtitle?) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

// Shows the station's logo, or the store icon until one is uploaded.
class _StationLogoBadge extends StatefulWidget {
  const _StationLogoBadge();

  @override
  State<_StationLogoBadge> createState() => _StationLogoBadgeState();
}

class _StationLogoBadgeState extends State<_StationLogoBadge> {
  static const _icon = AppIconBadge(
    icon: LucideIcons.store,
    color: AppColors.sky,
  );

  Stream<String>? _logo;

  @override
  void initState() {
    super.initState();
    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) _logo = StationService().watchOwnerLogo(uid);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String>(
      stream: _logo,
      builder: (context, snapshot) {
        final url = snapshot.data ?? '';
        if (url.isEmpty) return _icon;
        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AppNetworkImage(
            url: url,
            width: 42,
            height: 42,
            fallback: _icon,
          ),
        );
      },
    );
  }
}
