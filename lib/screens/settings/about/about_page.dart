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
import '../widgets/color_icon.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  String? _version;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;

    setState(() {
      _version = info.version;
    });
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
