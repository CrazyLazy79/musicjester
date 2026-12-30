import 'package:flutter/material.dart';

class UpdateService {
  static Future<void> autoCheck(BuildContext context) async {}

  static Future<void> manualCheck(BuildContext context) async {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Automatic updates are disabled for this build.'),
      ),
    );
  }
}
