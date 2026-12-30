import 'dart:io' show Platform;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:gyawun/core/widgets/expressive_switch_list_tile.dart';
import 'package:gyawun/screens/settings/widgets/color_icon.dart';
import 'package:gyawun/services/crossfade.dart';

import '../../../generated/l10n.dart';
import '../../../utils/saved_playback_dialog.dart';
import 'cubit/player_settings_cubit.dart';

class PlayerSettingsPage extends StatelessWidget {
  const PlayerSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PlayerSettingsCubit(),
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [ExpressiveAppBar(title: "Player", hasLeading: true)];
          },
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: BlocBuilder<PlayerSettingsCubit, PlayerSettingsState>(
                builder: (context, state) {
                  final s = state as PlayerSettingsLoaded;

                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    children: [
                      ExpressiveListGroup(
                        children: [
                          ExpressiveListTile(
                            title: Text(S.of(context).Loudness_And_Equalizer),
                            leading: SettingsColorIcon(
                              icon: Icons.equalizer_rounded,
                            ),
                            trailing: Icon(FluentIcons.chevron_right_24_filled),
                            onTap: () =>
                                context.go('/settings/player/equalizer'),
                          ),
                          ExpressiveSwitchListTile(
                            title: Text(S.of(context).Skip_Silence),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.fast_forward_24_filled,
                            ),
                            value: s.skipSilence,
                            onChanged: (value) {
                              context
                                  .read<PlayerSettingsCubit>()
                                  .setSkipSilence(value);
                            },
                          ),
                          ExpressiveSwitchListTile(
                            title: Text(S.of(context).Play_Downloads_First),
                            subtitle: Text(
                              S.of(context).Play_Downloads_First_Desc,
                            ),
                            leading: const SettingsColorIcon(
                              icon: Icons.download_done_rounded,
                            ),
                            value: s.playDownloadsFirst,
                            onChanged: (value) {
                              context
                                  .read<PlayerSettingsCubit>()
                                  .setPlayDownloadsFirst(value);
                            },
                          ),
                          if (!Platform.isAndroid)
                            ExpressiveSwitchListTile(
                              title: const Text('Gapless playback'),
                              subtitle: const Text(
                                'No gap between songs. Applies after restart.',
                              ),
                              leading: const SettingsColorIcon(
                                icon: Icons.all_inclusive,
                              ),
                              value: s.gaplessPlayback,
                              onChanged: (value) {
                                context
                                    .read<PlayerSettingsCubit>()
                                    .setGaplessPlayback(value);
                              },
                            ),
                          ExpressiveListTile(
                            title: const Text('Crossfade'),
                            subtitle: const Text(
                              'Fade out the end of a song and fade in the next one',
                            ),
                            leading: const SettingsColorIcon(
                              icon: Icons.swap_horiz,
                            ),
                            trailing: DropdownButton<int>(
                              value: s.crossfadeSeconds,
                              underline: const SizedBox.shrink(),
                              items: [
                                for (final seconds in crossfadeOptions)
                                  DropdownMenuItem(
                                    value: seconds,
                                    child: Text(
                                      seconds == 0 ? 'Off' : '$seconds seconds',
                                    ),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value == null) return;
                                context
                                    .read<PlayerSettingsCubit>()
                                    .setCrossfadeSeconds(value);
                              },
                            ),
                          ),
                          ExpressiveListTile(
                            title: const Text('Saved queues'),
                            subtitle: const Text(
                              'Continue or delete saved playback queues',
                            ),
                            leading: const SettingsColorIcon(
                              icon: Icons.queue_music,
                            ),
                            trailing: const Icon(
                              FluentIcons.chevron_right_24_filled,
                            ),
                            onTap: () => showSavedPlaybackPicker(context),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
