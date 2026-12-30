import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/services/app_logger.dart';

class RecentProblemsPage extends StatefulWidget {
  const RecentProblemsPage({super.key});

  @override
  State<RecentProblemsPage> createState() => _RecentProblemsPageState();
}

class _RecentProblemsPageState extends State<RecentProblemsPage> {
  String _log = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final log = await AppLogger.read();
    if (!mounted) return;
    setState(() {
      _log = log;
      _loading = false;
    });
  }

  Future<void> _copy() async {
    final lines = _lines();
    final text = _log.trim().isEmpty ? 'No problems are logged.' : lines.join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Log copied.')));
  }

  Future<void> _clear() async {
    await AppLogger.clear();
    if (!mounted) return;
    setState(() => _log = '');
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Log cleared.')));
  }

  List<String> _lines() {
    final all = _log
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (all.length > 300) return all.sublist(all.length - 300);
    return all;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lines = _lines();
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            const ExpressiveAppBar(title: 'Recent problems', hasLeading: true),
          ];
        },
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    lines.isEmpty
                        ? 'No problems are logged yet.'
                        : 'Showing ${lines.length} recent log lines. '
                              'The log stays on this device.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: _copy,
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy log'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _clear,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Clear log'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (lines.isNotEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SelectableText(
                          lines.join('\n'),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
