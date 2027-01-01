import 'dart:io';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';

import '../../generated/l10n.dart';
import '../../themes/text_styles.dart';
import '../../utils/adaptive_widgets/adaptive_widgets.dart';
import 'widgets/color_icon.dart';
import 'cubit/settings_system_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SettingsSystemCubit()..load(),
      child: AdaptiveScaffold(
        body: BlocBuilder<SettingsSystemCubit, SettingsSystemState>(
          builder: (context, state) {
            final bool? batteryDisabled = state is SettingsSystemLoaded
                ? state.isBatteryOptimizationDisabled
                : null;

            return Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) {
                    return [ExpressiveAppBar(title: S.of(context).Settings)];
                  },
                  body: ListView(
                    padding: .symmetric(horizontal: 16, vertical: 8),
                    children: [
                      if (Platform.isAndroid && batteryDisabled != true)
                        _BatteryWarningTile(),
                      if (Platform.isAndroid && batteryDisabled != true)
                        SizedBox(height: 24),
                      ExpressiveListGroup(
                        title: S.of(context).General,
                        children: [
                          ExpressiveListTile(
                            leading: SettingsColorIcon(
                              icon: FluentIcons.color_background_24_filled,
                              color: const Color.fromARGB(155, 183, 86, 118),
                            ),
                            title: Text(S.of(context).Appearence),
                            subtitle: Text(
                              S.of(context).Themes_Layout_Visual_Style,
                            ),
                            onTap: () => context.go('/settings/appearance'),
                            trailing: const Icon(
                              FluentIcons.chevron_right_24_filled,
                            ),
                          ),
                          ExpressiveListTile(
                            leading: SettingsColorIcon(
                              icon: FluentIcons.play_24_filled,
                              color: const Color.fromARGB(155, 70, 92, 141),
                            ),
                            title: Text(S.of(context).Player_Title),
                            subtitle: Text(
                              S.of(context).Audio_Effects_Playback,
                            ),
                            onTap: () => context.go('/settings/player'),
                            trailing: const Icon(
                              FluentIcons.chevron_right_24_filled,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),

                      ExpressiveListGroup(
                        title: S.of(context).Services,
                        children: [
                          ExpressiveListTile(
                            leading: SettingsColorIcon(
                              icon: Icons.play_circle_fill,
                              color: const Color.fromARGB(155, 181, 54, 54),
                            ),
                            title: Text(S.of(context).YTMusic),
                            subtitle: Text(
                              S.of(context).Content_Region_Language_Quality,
                            ),
                            onTap: () =>
                                context.go('/settings/services/ytmusic'),
                            trailing: const Icon(
                              FluentIcons.chevron_right_24_filled,
                            ),
                          ),
                          ExpressiveListTile(
                            leading: SettingsColorIcon(
                              icon: Icons.audiotrack,
                              color: const Color.fromARGB(155, 181, 54, 54),
                            ),
                            title: const Text('Last.fm'),
                            subtitle: Text(
                              S.of(context).Scrobble_Played_Tracks,
                            ),
                            onTap: () => context.go('/settings/lastfm'),
                            trailing: const Icon(
                              FluentIcons.chevron_right_24_filled,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),

                      ExpressiveListGroup(
                        title: S.of(context).Storage_Privacy,
                        children: [
                          ExpressiveListTile(
                            leading: SettingsColorIcon(
                              icon: FluentIcons.storage_24_filled,
                              color: const Color.fromARGB(155, 130, 146, 66),
                            ),
                            title: Text(S.of(context).Backup_And_Storage),
                            subtitle: Text(
                              S.of(context).Backup_Restore_Migrate,
                            ),
                            onTap: () => context.go('/settings/backup_storage'),
                            trailing: const Icon(
                              FluentIcons.chevron_right_24_filled,
                            ),
                          ),
                          ExpressiveListTile(
                            leading: SettingsColorIcon(
                              icon: FluentIcons.shield_keyhole_24_filled,
                              color: const Color.fromARGB(155, 46, 115, 76),
                            ),
                            title: Text(S.of(context).Privacy),
                            subtitle: Text(
                              S.of(context).Playback_Search_History,
                            ),
                            onTap: () => context.go('/settings/privacy'),
                            trailing: const Icon(
                              FluentIcons.chevron_right_24_filled,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),

                      ExpressiveListGroup(
                        title: S.of(context).About,
                        children: [
                          ExpressiveListTile(
                            leading: SettingsColorIcon(
                              icon: FluentIcons.info_24_filled,
                              color: const Color.fromARGB(155, 115, 84, 46),
                            ),
                            title: Text(S.of(context).About),
                            subtitle: Text(
                              S.of(context).App_Info_License_Links,
                            ),
                            onTap: () => context.go('/settings/about'),
                            trailing: const Icon(
                              FluentIcons.chevron_right_24_filled,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BatteryWarningTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListTile(
      tileColor: Theme.of(context).colorScheme.errorContainer.withAlpha(200),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      leading: ColorIcon(
        icon: Icons.battery_alert,
        boxColor: Colors.red,
        iconColor: Colors.white.withAlpha(255),
      ),
      title: Text(
        S.of(context).Battery_Optimisation_title,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      subtitle: Text(
        S.of(context).Battery_Optimisation_message,
        style: tinyTextStyle(context).copyWith(
          color: Theme.of(
            context,
          ).colorScheme.onErrorContainer.withValues(alpha: 0.7),
        ),
      ),
      onTap: () async {
        await context
            .read<SettingsSystemCubit>()
            .requestBatteryOptimizationIgnore();
      },
    );
  }
}
