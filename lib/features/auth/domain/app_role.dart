import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../theme/app_colors.dart';

enum AppRole {
  customer,
  stationOwner,
  rider,
  administrator;

  String get backendRole => switch (this) {
    AppRole.customer => 'customer',
    AppRole.stationOwner => 'owner',
    AppRole.rider => 'rider',
    AppRole.administrator => 'super_admin',
  };

  String get label => switch (this) {
    AppRole.customer => 'Customer',
    AppRole.stationOwner => 'Station owner',
    AppRole.rider => 'Rider',
    AppRole.administrator => 'Administrator',
  };

  String get description => switch (this) {
    AppRole.customer => 'Order pure water for home or work',
    AppRole.stationOwner => 'Manage your station and orders',
    AppRole.rider => 'Deliver orders in your area',
    AppRole.administrator => 'Manage the H2Go platform',
  };

  IconData get icon => switch (this) {
    AppRole.customer => LucideIcons.userRound,
    AppRole.stationOwner => LucideIcons.store,
    AppRole.rider => LucideIcons.bike,
    AppRole.administrator => LucideIcons.shield,
  };

  Color get tint => switch (this) {
    AppRole.customer => AppColors.lightBlue,
    AppRole.stationOwner => AppColors.lightBlue,
    AppRole.rider => const Color(0xFFFFF2DA),
    AppRole.administrator => AppColors.lightBlue,
  };

  Color get iconColor => switch (this) {
    AppRole.customer => AppColors.primary,
    AppRole.stationOwner => AppColors.primary,
    AppRole.rider => const Color(0xFF9A6B18),
    AppRole.administrator => AppColors.primary,
  };
}
