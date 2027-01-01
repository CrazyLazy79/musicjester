import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../generated/l10n.dart';
import '../../../services/share_logs.dart';
import '../../../services/system_check_service.dart';
import '../../../services/update_service/models/update_info.dart';
import '../../../services/update_service/update_service.dart';
import '../../../services/update_service/widgets/update_dialog.dart';
import '../widgets/color_icon.dart';
import 'last_error_section.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  String? _version;
  UpdateInfo? _availableUpdate;

  @override
  void initState() {
    super.initState();
    _availableUpdate = UpdateService.instance.cachedUpdate;
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;

    setState(() {
      _version = info.version;
    });
  }

  Future<void> _shareLogs() async {
    final text = await collectShareLogs();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Logs copied. Paste them in your bug report.'),
      ),
    );
  }

  void _open(String url) {
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void _showText(BuildContext context, String title, String body) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: SelectableText(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _stripLeadingHeading(String text, String title) {
    final trimmed = text.trimLeft();
    final lines = trimmed.split('\n');
    if (lines.isNotEmpty &&
        lines.first.trim().toLowerCase() == '# ${title.toLowerCase()}') {
      return lines.skip(1).join('\n').trimLeft();
    }
    return text;
  }

  Future<void> _showDocument(
    BuildContext context,
    String title,
    String asset,
  ) async {
    try {
      final text = await rootBundle.loadString(asset);
      if (!context.mounted) return;
      _showText(context, title, _stripLeadingHeading(text, title));
    } catch (_) {
      if (!context.mounted) return;
      _showText(context, title, 'The $asset file is missing from this build.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            ExpressiveAppBar(title: S.of(context).About, hasLeading: true),
          ];
        },
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                Center(
                  child: Column(
                    children: [
                      Container(
                        height: 100,
                        width: 100,
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: colorScheme.shadow.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          'assets/images/icon.png',
                          height: 100,
                          width: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.music_note_rounded,
                            size: 48,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Music Jester',
                        style: textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_version != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: colorScheme.tertiaryContainer,
                          ),
                          child: Text(
                            'Version $_version',
                            style: textTheme.labelLarge?.copyWith(
                              color: colorScheme.onTertiaryContainer,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: colorScheme.errorContainer,
                        ),
                        child: Text(
                          'Beta',
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          'Music Jester is a fork of Gyawun Music. '
                          'Gyawun is open source under the GNU GPL v3.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          'This is a beta release. Features may change. '
                          'Keep a backup of your data.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                const LastErrorSection(),

                const SizedBox(height: 16),

                ExpressiveListGroup(
                  title: "Music Jester",
                  children: [
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.code),
                      title: const Text('Music Jester on GitHub'),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _open(
                        'https://github.com/CrazyLazy79/musicjester',
                      ),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.bug_report),
                      title: const Text('Report a Music Jester bug'),
                      subtitle: const Text('Include your Diagnostics log'),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _open(
                        'https://github.com/CrazyLazy79/musicjester/issues/new?template=bug_report.yml',
                      ),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.share_outlined),
                      title: const Text('Share logs'),
                      subtitle: const Text(
                        'Copy app version, device info, last error and recent logs',
                      ),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: _shareLogs,
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(
                        icon: Icons.system_update,
                      ),
                      title: Text(
                        _availableUpdate != null
                            ? 'New version ${_availableUpdate!.version} is available'
                            : 'Check for updates',
                      ),
                      subtitle: Text(
                        _availableUpdate != null
                            ? 'Open the download link for the new file'
                            : 'Compare with the latest GitHub release',
                      ),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () async {
                        if (_availableUpdate != null) {
                          await showDialog<void>(
                            context: context,
                            builder: (_) => UpdateDialog(_availableUpdate!),
                          );
                          return;
                        }
                        await UpdateService.instance.manualCheck(context);
                        if (mounted) {
                          setState(() {
                            _availableUpdate = UpdateService.instance.cachedUpdate;
                          });
                        }
                      },
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(
                        icon: Icons.fact_check_outlined,
                      ),
                      title: const Text('Check for problems'),
                      subtitle: const Text(
                        'Test network, stream server, storage and settings',
                      ),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => _ProblemCheckDialog(
                          version: _version ?? '',
                        ),
                      ),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(
                        icon: Icons.info_outline,
                      ),
                      title: const Text("About this fork"),
                      subtitle: const Text("What is different from Gyawun"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _showText(
                        context,
                        'About Music Jester',
                        'Music Jester is a separate build of Gyawun Music. '
                            'It has its own app name, package ID, icon and '
                            'settings. It does not share data with Gyawun. '
                            'You can import a Gyawun backup from '
                            'Settings > Backup and storage.',
                      ),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.description),
                      title: const Text("License"),
                      subtitle: const Text("GNU GPL v3"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _showDocument(context, 'License', 'LICENSE'),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(
                        icon: Icons.article_outlined,
                      ),
                      title: const Text("Notice"),
                      subtitle: const Text(
                        "Copyright and changes in this fork",
                      ),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _showDocument(context, 'Notice', 'NOTICE'),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.privacy_tip),
                      title: const Text("Privacy policy"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _showDocument(
                        context,
                        'Privacy policy',
                        'PRIVACY.md',
                      ),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(
                        icon: Icons.bug_report_outlined,
                      ),
                      title: const Text("Recent problems"),
                      subtitle: const Text(
                        "View, copy or clear the local problem log",
                      ),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => context.go('/settings/problems'),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                ExpressiveListGroup(
                  title: "About",
                  children: [
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.person),
                      title: const Text("Original developer"),
                      subtitle: const Text("Sheikh Haziq (Gyawun)"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _open('https://github.com/sheikhhaziq'),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.link),
                      title: const Text("Gyawun website"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _open('https://gyawunmusic.vercel.app'),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                ExpressiveListGroup(
                  title: "Community",
                  children: [
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.people),
                      title: const Text("Contributors"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _open(
                        'https://github.com/sheikhhaziq/gyawun_music/graphs/contributors',
                      ),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.send),
                      title: const Text("Telegram"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _open('https://t.me/jhelumcorp'),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                ExpressiveListGroup(
                  title: "Gyawun project",
                  children: [
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.code),
                      title: const Text("Gyawun source code"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () =>
                          _open('https://github.com/sheikhhaziq/gyawun_music'),
                    ),
                    ExpressiveListTile(
                      leading: const SettingsColorIcon(icon: Icons.bug_report),
                      title: const Text("Report a Gyawun bug"),
                      subtitle: const Text("For Gyawun only, not Music Jester"),
                      trailing: const Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () => _open(
                        'https://github.com/sheikhhaziq/gyawun_music/issues/new?template=bug_report.yml',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProblemCheckDialog extends StatefulWidget {
  const _ProblemCheckDialog({required this.version});

  final String version;

  @override
  State<_ProblemCheckDialog> createState() => _ProblemCheckDialogState();
}

class _ProblemCheckDialogState extends State<_ProblemCheckDialog> {
  List<SystemCheckResult>? _results;

  @override
  void initState() {
    super.initState();
    _runChecks();
  }

  Future<void> _runChecks() async {
    setState(() => _results = null);
    final results = await SystemCheckService.run();
    if (!mounted) return;
    setState(() => _results = results);
  }

  String _report() {
    final lines = _results?.map((result) => result.line) ?? const <String>[];
    return [
      'Music Jester ${widget.version} check',
      ...lines,
    ].join('\n');
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _report()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Check results copied.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = _results;
    return AlertDialog(
      title: const Text('Check for problems'),
      content: SizedBox(
        width: 420,
        child: results == null
            ? const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Running checks...'),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final result in results)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            result.ok
                                ? Icons.check_circle
                                : Icons.cancel_outlined,
                            color: result.ok
                                ? theme.colorScheme.primary
                                : theme.colorScheme.error,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  result.ok ? 'PASS' : 'FAIL',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: result.ok
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.error,
                                  ),
                                ),
                                Text(
                                  result.label,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  result.detail,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: results == null ? null : _runChecks,
          child: const Text('Run again'),
        ),
        TextButton(
          onPressed: results == null ? null : _copy,
          child: const Text('Copy results'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
