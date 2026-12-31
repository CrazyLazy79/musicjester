import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/utils/expressive_sheet.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:gyawun/core/widgets/expressive_switch_list_tile.dart';
import 'package:gyawun/screens/settings/widgets/color_icon.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/themes/theme_presets.dart';

import '../../../generated/l10n.dart';
import 'cubit/appearance_cubit.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AppearanceCubit(),
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              ExpressiveAppBar(
                title: S.of(context).Appearence,
                hasLeading: true,
              ),
            ];
          },
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: BlocBuilder<AppearanceCubit, AppearanceState>(
                builder: (context, state) {
                  final s = state as AppearanceLoaded;
                  final l10n = S.of(context);

                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    children: [
                      ExpressiveListGroup(
                        title: l10n.Appearance_Theme,
                        children: [
                          ExpressiveListTile(
                            title: Text(l10n.Theme_Mode),
                            subtitle: Text(_themeModeLabel(l10n, s.themeMode)),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.dark_theme_24_filled,
                            ),
                            onTap: () async {
                              final selected =
                                  await ExpressiveSheet.showSelection(
                                    context,
                                    title: l10n.Choose_Theme,
                                    options: [
                                      ExpressiveSheetOption(
                                        label: l10n.Theme_System_Default,
                                        icon: FluentIcons.system_24_filled,
                                        value: ThemeMode.system,
                                      ),
                                      ExpressiveSheetOption(
                                        label: l10n.Theme_Light_Mode,
                                        icon: FluentIcons.lightbulb_24_filled,
                                        value: ThemeMode.light,
                                      ),
                                      ExpressiveSheetOption(
                                        label: l10n.Theme_Dark_Mode,
                                        icon: FluentIcons.dark_theme_24_filled,
                                        value: ThemeMode.dark,
                                      ),
                                    ],
                                  );
                              if (selected == null) return;
                              if (context.mounted) {
                                context.read<AppearanceCubit>().setThemeMode(
                                  selected,
                                );
                              }
                            },
                          ),
                          ExpressiveListTile(
                            title: Text(l10n.App_Theme),
                            subtitle: Text(_presetLabel(l10n, s.themePreset)),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.paint_bucket_24_filled,
                            ),
                            trailing: CircleAvatar(
                              radius: 16,
                              backgroundColor: s.themePreset.seedColor,
                            ),
                            onTap: () async {
                              final selected =
                                  await ExpressiveSheet.showSelection<
                                    AppThemePreset
                                  >(
                                    context,
                                    title: l10n.Choose_App_Theme,
                                    options: AppThemePreset.values
                                        .map(
                                          (preset) => ExpressiveSheetOption(
                                            label: _presetLabel(l10n, preset),
                                            icon: FluentIcons.color_24_filled,
                                            value: preset,
                                            selected: preset == s.themePreset,
                                          ),
                                        )
                                        .toList(),
                                  );
                              if (selected == null) return;
                              if (context.mounted) {
                                context.read<AppearanceCubit>().setThemePreset(
                                  selected,
                                );
                              }
                            },
                          ),
                          ExpressiveListTile(
                            title: Text(l10n.Accent_Color),
                            leading: SettingsColorIcon(
                              icon: FluentIcons.color_24_filled,
                            ),
                            trailing: CircleAvatar(
                              radius: 20,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Row(
                                  children: [
                                    Container(
                                      color: s.accentColor ?? Colors.black,
                                      width: 20,
                                    ),
                                    Container(
                                      color: s.accentColor ?? Colors.white,
                                      width: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            onTap: () async {
                              final selected =
                                  await ExpressiveSheet.showColorSelection(
                                    context,
                                    title: l10n.Select_Accent_Color,
                                  );
                              if (selected != null) {
                                GetIt.I<SettingsManager>().accentColor =
                                    selected;
                              }
                            },
                          ),
                          ExpressiveSwitchListTile(
                            title: Text(l10n.Amoled_Black),
                            leading: const SettingsColorIcon(
                              icon: FluentIcons.drop_24_filled,
                            ),
                            value: s.amoledBlack,
                            onChanged: (value) {
                              context.read<AppearanceCubit>().setAmoledBlack(
                                value,
                              );
                            },
                          ),

                          /// Dynamic colors
                          ExpressiveSwitchListTile(
                            title: Text(S.of(context).Dynamic_Colors),
                            leading: const SettingsColorIcon(
                              icon: FluentIcons.color_background_24_filled,
                            ),
                            value: s.dynamicColors,
                            onChanged: (value) {
                              context.read<AppearanceCubit>().setDynamicColors(
                                value,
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

String _presetLabel(S l10n, AppThemePreset preset) {
  switch (preset) {
    case AppThemePreset.jester:
      return l10n.Theme_Jester_Green;
    case AppThemePreset.midnight:
      return l10n.Theme_Midnight_Blue;
    case AppThemePreset.sunset:
      return l10n.Theme_Sunset_Orange;
    case AppThemePreset.violet:
      return l10n.Theme_Royal_Violet;
    case AppThemePreset.rose:
      return l10n.Theme_Rose_Pink;
  }
}

String _themeModeLabel(S l10n, ThemeMode mode) {
  switch (mode) {
    case ThemeMode.system:
      return l10n.Theme_System_Default;
    case ThemeMode.light:
      return l10n.Theme_Light_Mode;
    case ThemeMode.dark:
      return l10n.Theme_Dark_Mode;
  }
}
