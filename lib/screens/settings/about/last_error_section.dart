import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:gyawun/services/app_logger.dart';
import 'package:gyawun/services/last_error.dart';

import '../widgets/color_icon.dart';

/// Shows the last saved app error in Settings > About.
class LastErrorSection extends StatefulWidget {
  const LastErrorSection({super.key, this.loadLastError});

  /// Test hook. The app reads the saved last error from disk.
  final Future<LastErrorRecord?> Function()? loadLastError;

  @override
  State<LastErrorSection> createState() => _LastErrorSectionState();
}

class _LastErrorSectionState extends State<LastErrorSection> {
  LastErrorRecord? _lastError;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final record = await (widget.loadLastError ?? AppLogger.readLastError)();
    if (!mounted) return;
    setState(() {
      _lastError = record;
      _loaded = true;
    });
  }

  void _showDetails(LastErrorRecord record) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Last app error'),
        scrollable: true,
        content: SelectableText(
          '${record.formattedTime}\n${record.tag}\n\n${record.message}',
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: record.shareLine));
              if (!mounted || !dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Last app error copied.')),
              );
            },
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final record = _lastError;
    return ExpressiveListGroup(
      title: 'Last app error',
      children: [
        ExpressiveListTile(
          leading: const SettingsColorIcon(icon: Icons.error_outline),
          title: Text(
            !_loaded
                ? 'Loading last error...'
                : record == null
                ? 'No app errors recorded'
                : record.formattedTime,
          ),
          subtitle: Text(
            !_loaded
                ? 'Checking this device'
                : record == null
                ? 'The last error will show here. Login data is removed.'
                : record.summary,
          ),
          subtitleMaxLines: record == null ? 2 : 3,
          trailing: record == null
              ? null
              : const Icon(FluentIcons.chevron_right_24_filled),
          onTap: record == null ? null : () => _showDetails(record),
        ),
      ],
    );
  }
}
