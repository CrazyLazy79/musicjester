import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:gyawun/screens/settings/widgets/color_icon.dart';

import '../../../generated/l10n.dart';
import '../../../themes/text_styles.dart';
import '../../../utils/bottom_modals.dart';
import '../../../services/bottom_message.dart';

import 'cubit/backup_storage_cubit.dart';

class BackupStoragePage extends StatelessWidget {
  const BackupStoragePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BackupStorageCubit(),
      child: BlocListener<BackupStorageCubit, BackupStorageState>(
        listenWhen: (_, state) => state.lastResult != null,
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
                        '${result.relinked} downloaded tracks linked again.'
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
                        'Backups include favourites, playlists, history, search '
                        'settings, lyrics offsets and download records. They do '
                        'not include your Last.fm keys or your app folder path. '
                        'After a restore, files stay in your current folder. '
                        'Missing downloads can be found again by choosing their '
                        'new folder.',
                        style: tinyTextStyle(context),
                      ),
                    ),
                    SizedBox(height: 16),
                    ExpressiveListGroup(
                      title: 'Move from Gyawun',
                      children: [
                        ExpressiveListTile(
                          title: const Text('Migrate from Gyawun'),
                          subtitle: const Text(
                            'Import favourites, playlists, history, settings '
                            'and download records from a Gyawun backup file',
                          ),
                          leading: const SettingsColorIcon(
                            icon: Icons.swap_horiz_rounded,
                          ),
                          onTap: () => cubit.restore(context),
                        ),
                      ],
                    ),

                    SizedBox(height: 24),

                    ExpressiveListGroup(
                      title: S.of(context).Backup_And_Restore,
                      children: [
                        ExpressiveListTile(
                          title: Text(S.of(context).Backup),
                          leading: const SettingsColorIcon(
                            icon: Icons.backup_rounded,
                          ),
                          onTap: () async {
                            final result = await showBackupSelector(context);
                            if (result == null) return;

                            cubit.backup(action: result.$1, items: result.$2);
                          },
                        ),

                        ExpressiveListTile(
                          title: Text(S.of(context).Restore),
                          subtitle: const Text(
                            'Restore a Music Jester or Gyawun backup file',
                          ),
                          leading: const SettingsColorIcon(
                            icon: Icons.restore_rounded,
                          ),
                          onTap: () => cubit.restore(context),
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
    );
  }
}

Future<(String, List)?> showBackupSelector(BuildContext context) async {
  return await showModalBottomSheet(
    useRootNavigator: false,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    isScrollControlled: true,
    context: context,
    builder: (context) {
      final items = ValueNotifier<List<Map<String, dynamic>>>([
        {'name': 'Favourites', 'selected': false},
        {'name': 'Playlists', 'selected': false},
        {'name': 'Settings', 'selected': false},
        {'name': 'Song History', 'selected': false},
        {'name': 'Downloads', 'selected': false},
      ]);

      return BottomModalLayout(
        title: Text(
          S.of(context).Select_Backup,
          style: mediumTextStyle(context),
        ),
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
                        title: Text(item['name']),
                        value: item['selected'],
                        onChanged: (val) {
                          final newItems = List<Map<String, dynamic>>.from(
                            items.value,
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _backupActionButton(
                      context,
                      label: S.of(context).Share,
                      action: 'Share',
                      items: items,
                    ),
                    const SizedBox(width: 20),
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
    },
  );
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
