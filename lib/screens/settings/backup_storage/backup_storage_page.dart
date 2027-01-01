import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:gyawun/screens/settings/widgets/color_icon.dart';

import '../../../generated/l10n.dart';
import '../../../services/bottom_message.dart';
import '../../../themes/text_styles.dart';
import '../../../utils/bottom_modals.dart';

import 'backup_restore_prompts.dart';
import 'cubit/backup_storage_cubit.dart';

class BackupStoragePage extends StatelessWidget {
  const BackupStoragePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BackupStorageCubit(),
      child: BlocListener<BackupStorageCubit, BackupStorageState>(
        listenWhen: (previous, state) =>
            state.lastResult != null &&
            !identical(previous.lastResult, state.lastResult),
        listener: (context, state) {
          final result = state.lastResult;
          if (result == null) return;

          if (result is BackupSuccess) {
            BottomMessage.showText(
              context,
              '${S.of(context).Backup_Success} ${result.path}',
            );
          } else if (result is BackupFailure) {
            BottomMessage.showText(context, S.of(context).Backup_Failed);
          } else if (result is RestoreSuccess) {
            BottomMessage.showText(
              context,
              result.relinked > 0
                  ? '${S.of(context).Restore_Success} '
                        '${S.of(context).Downloaded_Tracks_Linked_Again(result.relinked)}'
                  : S.of(context).Restore_Success,
            );
          } else if (result is RestoreFailure) {
            BottomMessage.showText(context, S.of(context).Restore_Failed);
          }
        },
        child: const _BackupStoragePage(),
      ),
    );
  }
}

class _BackupStoragePage extends StatelessWidget {
  const _BackupStoragePage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            ExpressiveAppBar(
              title: S.of(context).Backup_And_Restore,
              hasLeading: true,
            ),
          ];
        },
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: BlocBuilder<BackupStorageCubit, BackupStorageState>(
              builder: (context, state) {
                final cubit = context.read<BackupStorageCubit>();

                return ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        S.of(context).Backup_Description,
                        style: tinyTextStyle(context),
                      ),
                    ),
                    SizedBox(height: 16),
                    Opacity(
                      opacity: state.isBusy ? 0.5 : 1,
                      child: ExpressiveListGroup(
                        title: S.of(context).Move_From_Gyawun,
                        children: [
                          ExpressiveListTile(
                            title: Text(S.of(context).Migrate_From_Gyawun),
                            subtitle: Text(
                              S.of(context).Migrate_From_Gyawun_Desc,
                            ),
                            subtitleMaxLines: 2,
                            leading: const SettingsColorIcon(
                              icon: Icons.swap_horiz_rounded,
                            ),
                            onTap: state.isBusy
                                ? null
                                : () => _restoreBackup(context),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 24),

                    Opacity(
                      opacity: state.isBusy ? 0.5 : 1,
                      child: ExpressiveListGroup(
                        title: S.of(context).Backup_And_Restore,
                        children: [
                          ExpressiveListTile(
                            title: Text(S.of(context).Backup),
                            leading: const SettingsColorIcon(
                              icon: Icons.backup_rounded,
                            ),
                            onTap: state.isBusy
                                ? null
                                : () async {
                                    final result = await showBackupSelector(
                                      context,
                                    );
                                    if (result == null) return;
                                    if (!context.mounted) return;

                                    await cubit.backup(
                                      action: result.$1,
                                      items: result.$2,
                                    );
                                  },
                          ),

                          ExpressiveListTile(
                            title: Text(S.of(context).Restore),
                            subtitle: Text(
                              S.of(context).Restore_Backup_Subtitle,
                            ),
                            subtitleMaxLines: 2,
                            leading: const SettingsColorIcon(
                              icon: Icons.restore_rounded,
                            ),
                            onTap: state.isBusy
                                ? null
                                : () => _restoreBackup(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _restoreBackup(BuildContext context) async {
  await context.read<BackupStorageCubit>().restoreBackup(
    BackupRestorePromptsAdapter(context),
  );
}

Future<(String, List)?> showBackupSelector(BuildContext context) {
  return showModalBottomSheet<(String, List)?>(
    useRootNavigator: false,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    isScrollControlled: true,
    context: context,
    builder: (_) => const _BackupSelectorSheet(),
  );
}

class _BackupSelectorSheet extends StatefulWidget {
  const _BackupSelectorSheet();

  @override
  State<_BackupSelectorSheet> createState() => _BackupSelectorSheetState();
}

class _BackupSelectorSheetState extends State<_BackupSelectorSheet> {
  late final ValueNotifier<List<Map<String, dynamic>>> items;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final strings = S.of(context);
    items = ValueNotifier<List<Map<String, dynamic>>>([
      {'name': 'Favourites', 'label': strings.Favourites, 'selected': false},
      {'name': 'Playlists', 'label': strings.Playlists, 'selected': false},
      {'name': 'Settings', 'label': strings.Settings, 'selected': false},
      {
        'name': 'Song History',
        'label': strings.Song_History,
        'selected': false,
      },
      {'name': 'Downloads', 'label': strings.Downloads, 'selected': false},
    ]);
  }

  bool _initialized = false;

  @override
  void dispose() {
    if (_initialized) items.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BottomModalLayout(
      title: Text(S.of(context).Select_Backup, style: mediumTextStyle(context)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(),
            ValueListenableBuilder(
              valueListenable: items,
              builder: (_, backups, _) {
                return Column(
                  children: backups.indexed.map((el) {
                    final index = el.$1;
                    final item = el.$2;

                    return CheckboxListTile(
                      title: Text(item['label']),
                      value: item['selected'],
                      onChanged: (val) {
                        final newItems = List<Map<String, dynamic>>.from(
                          items.value.map(
                            (entry) => Map<String, dynamic>.from(entry),
                          ),
                        );
                        newItems[index]['selected'] = val;
                        items.value = newItems;
                      },
                    );
                  }).toList(),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!Platform.isLinux) ...[
                    _backupActionButton(
                      context,
                      label: S.of(context).Share,
                      action: 'Share',
                      items: items,
                    ),
                    const SizedBox(width: 20),
                  ],
                  _backupActionButton(
                    context,
                    label: S.of(context).Save,
                    action: 'Save',
                    items: items,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _backupActionButton(
  BuildContext context, {
  required String label,
  required String action,
  required ValueNotifier<List<Map<String, dynamic>>> items,
}) {
  return MaterialButton(
    color: Theme.of(context).colorScheme.primary,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    onPressed: () {
      final selected = items.value
          .where((e) => e['selected'] == true)
          .map((e) => e['name'].toLowerCase())
          .toList();

      Navigator.pop(context, selected.isEmpty ? null : (action, selected));
    },
    child: Text(
      label,
      style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor),
    ),
  );
}
