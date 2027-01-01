import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gyawun/core/extensions/string_extensions.dart';
import 'package:gyawun/core/utils/expressive_sheet.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:gyawun/core/widgets/expressive_switch_list_tile.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/settings/widgets/color_icon.dart';
import 'package:gyawun/services/app_logger.dart';
import 'package:gyawun/services/bottom_message.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/utils/bottom_modals.dart';

import 'cubit/ytmusic_cubit.dart';

class _LoadingDialogHandle {
  _LoadingDialogHandle(this._navigator, this._route);

  final NavigatorState _navigator;
  final DialogRoute<void> _route;
  bool _closed = false;

  void close() {
    if (_closed) return;
    _closed = true;
    if (_navigator.mounted && _route.isActive) {
      _navigator.removeRoute(_route);
    }
  }
}

class YTMusicPage extends StatelessWidget {
  const YTMusicPage({super.key});

  _LoadingDialogHandle _showLoadingDialog(BuildContext context) {
    final navigator = Navigator.of(context, rootNavigator: false);
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(S.of(dialogContext).Progress),
          content: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [CircularProgressIndicator()],
          ),
        ),
      ),
    );
    navigator.push(route);
    return _LoadingDialogHandle(navigator, route);
  }

  Future<void> _runWithLoading(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    if (!context.mounted) return;
    final loading = _showLoadingDialog(context);
    try {
      await action();
    } catch (e, s) {
      AppLogger.error(
        'settings',
        'Could not update YouTube Music setting',
        error: e,
        stackTrace: s,
      );
      if (context.mounted) {
        BottomMessage.showText(context, S.of(context).Could_Not_Update_Setting);
      }
    } finally {
      loading.close();
    }
  }

  Future<void> _setLocation(
    BuildContext context,
    Map<String, String> location,
  ) async {
    {
      final selected = await ExpressiveSheet.showSelection(
        context,
        title: S.of(context).Choose_Country,
        options: context
            .read<YTMusicCubit>()
            .locations
            .map(
              (l) => ExpressiveSheetOption(
                value: l,
                label: l['name']!.trim(),
                selected: l['value'] == location['value'],
              ),
            )
            .toList(),
      );
      if (selected == null) return;
      if (context.mounted) {
        context.read<YTMusicCubit>().setLocation(selected);
      }
    }
  }

  Future<void> _setLanguage(
    BuildContext context,
    Map<String, String> language,
  ) async {
    {
      final selected = await ExpressiveSheet.showSelection(
        context,
        title: S.of(context).Choose_Language,
        options: context
            .read<YTMusicCubit>()
            .languages
            .map(
              (l) => ExpressiveSheetOption(
                value: l,
                label: l['name']!.trim(),
                selected: l == language,
              ),
            )
            .toList(),
      );
      if (selected == null) return;
      if (context.mounted) {
        context.read<YTMusicCubit>().setLanguage(selected);
      }
    }
  }

  Future<void> _setStreamingQuality(
    BuildContext context,
    AudioQuality quality,
  ) async {
    {
      final selected = await ExpressiveSheet.showSelection(
        context,
        title: S.of(context).Choose_Streaming_Quality,
        options: context
            .read<YTMusicCubit>()
            .audioQualities
            .map(
              (l) => ExpressiveSheetOption(
                value: l,
                label: l.name.capitalize(),
                selected: l == quality,
              ),
            )
            .toList(),
      );
      if (selected == null) return;
      if (context.mounted) {
        context.read<YTMusicCubit>().setStreamingQuality(selected);
      }
    }
  }

  Future<void> _setDownloadingQuality(
    BuildContext context,
    AudioQuality quality,
  ) async {
    {
      final selected = await ExpressiveSheet.showSelection(
        context,
        title: S.of(context).Choose_Download_Quality,
        options: context
            .read<YTMusicCubit>()
            .audioQualities
            .map(
              (l) => ExpressiveSheetOption(
                value: l,
                label: l.name.capitalize(),
                selected: l == quality,
              ),
            )
            .toList(),
      );
      if (selected == null) return;
      if (context.mounted) {
        context.read<YTMusicCubit>().setDownloadQuality(selected);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => YTMusicCubit(),
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              ExpressiveAppBar(title: S.of(context).YTMusic, hasLeading: true),
            ];
          },
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: BlocBuilder<YTMusicCubit, YTMusicState>(
                builder: (context, state) {
                  final cubit = context.read<YTMusicCubit>();
                  final l10n = S.of(context);

                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    children: [
                      ExpressiveListGroup(
                        title: l10n.General,
                        children: [
                          ExpressiveListTile(
                            title: Text(l10n.Country),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.location_24_filled,
                            ),
                            subtitle: state.location['name'] != null
                                ? Text(
                                    state.autoDetectCountry
                                        ? l10n.Country_Automatic(
                                            state.location['name']!,
                                          )
                                        : state.location['name']!,
                                  )
                                : null,
                            onTap: () => _setLocation(context, state.location),
                          ),
                          ExpressiveSwitchListTile(
                            title: Text(l10n.Music_From_My_Country_First),
                            subtitle: Text(
                              state.location['name'] != null
                                  ? l10n.Music_From_Country_First(
                                      state.location['name']!,
                                    )
                                  : l10n.Music_From_Country_First_Generic,
                            ),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.music_note_2_24_filled,
                            ),
                            value: state.countryMusicFirst,
                            onChanged: cubit.setCountryMusicFirst,
                          ),
                          ExpressiveSwitchListTile(
                            title: Text(l10n.Detect_Country_Automatically),
                            subtitle: Text(l10n.Detect_Country_Subtitle),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.location_24_filled,
                            ),
                            value: state.autoDetectCountry,
                            onChanged: cubit.setAutoDetectCountry,
                          ),
                          ExpressiveListTile(
                            title: Text(l10n.Language),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.local_language_24_filled,
                            ),
                            subtitle: state.language['name'] != null
                                ? Text(state.language['name']!)
                                : null,
                            onTap: () => _setLanguage(context, state.language),
                          ),
                          ExpressiveSwitchListTile(
                            title: Text(S.of(context).Translate_Lyrics),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.translate_24_filled,
                            ),
                            value: state.translateLyrics,
                            onChanged: cubit.setTranslateLyrics,
                          ),
                          ExpressiveSwitchListTile(
                            title: Text(S.of(context).Autofetch_Songs),
                            leading: SettingsColorIcon(
                              icon: FluentIcons
                                  .arrow_rotate_counterclockwise_24_filled,
                            ),
                            value: state.autofetchSongs,
                            onChanged: cubit.setAutofetchSongs,
                          ),
                        ],
                      ),
                      SizedBox(height: 24),
                      ExpressiveListGroup(
                        title: l10n.Playback_And_Download,
                        children: [
                          ExpressiveListTile(
                            title: Text(S.of(context).Streaming_Quality),
                            leading: SettingsColorIcon(
                              icon: Icons.spatial_audio_rounded,
                            ),
                            subtitle: Text(
                              state.streamingQuality.name.capitalize(),
                            ),
                            onTap: () => _setStreamingQuality(
                              context,
                              state.streamingQuality,
                            ),
                          ),
                          ExpressiveListTile(
                            title: Text(S.of(context).DOwnload_Quality),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.cloud_arrow_down_24_filled,
                            ),
                            subtitle: Text(
                              state.downloadQuality.name.capitalize(),
                            ),
                            onTap: () => _setDownloadingQuality(
                              context,
                              state.downloadQuality,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),

                      ExpressiveListGroup(
                        title: l10n.Privacy,
                        children: [
                          ExpressiveSwitchListTile(
                            title: Text(S.of(context).Personalised_Content),
                            leading: const SettingsColorIcon(
                              icon: Icons.recommend_rounded,
                            ),
                            value: state.personalisedContent,
                            onChanged: (v) async {
                              await _runWithLoading(
                                context,
                                () => cubit.setPersonalisedContent(v),
                              );
                            },
                          ),
                          ExpressiveListTile(
                            title: Text(S.of(context).Enter_Visitor_Id),
                            leading: const SettingsColorIcon(
                              icon: FluentIcons.edit_24_filled,
                            ),
                            onTap: () async {
                              final text = await Modals.showTextField(
                                context,
                                title: S.of(context).Enter_Visitor_Id,
                                hintText: S.of(context).Visitor_Id,
                              );
                              if (text == null || !context.mounted) return;
                              await cubit.setVisitorId(text);
                            },
                          ),

                          ExpressiveListTile(
                            title: Text(S.of(context).Reset_Visitor_Id),
                            leading: const SettingsColorIcon(
                              icon: FluentIcons.key_reset_24_filled,
                            ),
                            subtitle: Text(state.visitorId),
                            trailing: state.visitorId.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.copy),
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: state.visitorId),
                                      );
                                    },
                                  ),
                            onTap: () async {
                              await _runWithLoading(
                                context,
                                () => cubit.resetVisitorId(),
                              );
                            },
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
