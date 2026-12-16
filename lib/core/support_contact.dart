import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import '../services/platform_settings_service.dart';
import '../services/station_service.dart';

const h2goSupportPhone = '09512581974';

Future<void> showSupportContactDialog(BuildContext context) async {
  final settings = await PlatformSettingsService().getSettings();
  if (!context.mounted) return;
  await showPhoneContactDialog(
    context,
    title: '${settings.name} support',
    phoneNumber: settings.supportPhone,
    email: settings.supportEmail,
  );
}

// The customer's own station, using the contact number in its profile.
Future<void> showStationContactDialog(
  BuildContext context,
  String stationId,
) async {
  var name = '';
  var phone = '';
  try {
    final station = await StationService().watchStation(stationId).first;
    name = station?.name ?? '';
    phone = station?.contact.trim() ?? '';
  } catch (error) {
    debugPrint('showStationContactDialog error: $error');
  }
  if (!context.mounted) return;
  if (phone.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Station contact is not available.')),
    );
    return;
  }
  await showPhoneContactDialog(
    context,
    title: name.isEmpty ? 'Your station' : name,
    phoneNumber: phone,
  );
}

Future<void> showPhoneContactDialog(
  BuildContext context, {
  required String title,
  required String phoneNumber,
  String email = '',
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Call or copy this number to message us:'),
          const SizedBox(height: 8),
          SelectableText(
            phoneNumber,
            style: const TextStyle(
              color: AppColors.darkBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (email.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Email us:'),
            const SizedBox(height: 4),
            SelectableText(
              email,
              style: const TextStyle(
                color: AppColors.darkBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
      actionsAlignment: MainAxisAlignment.end,
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      actions: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 46,
              child: FilledButton.icon(
                onPressed: () async {
                  try {
                    final launched = await launchUrl(
                      Uri(scheme: 'tel', path: phoneNumber),
                    );
                    if (launched || !context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No phone app is available.'),
                      ),
                    );
                  } on PlatformException {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not open the phone app.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.call),
                label: const Text('Call'),
              ),
            ),
            if (email.isNotEmpty)
              SizedBox(
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final launched = await launchUrl(
                      Uri(scheme: 'mailto', path: email),
                    );
                    if (!context.mounted || launched) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No email app is available.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.email_outlined),
                  label: const Text('Email support'),
                ),
              ),
            SizedBox(
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await Clipboard.setData(ClipboardData(text: phoneNumber));
                    if (!context.mounted) return;
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Phone number copied.')),
                    );
                  } on PlatformException {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not copy the number.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy number'),
              ),
            ),
            SizedBox(
              height: 44,
              child: TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
