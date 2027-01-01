import 'dart:io';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:duration_picker/duration_picker.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/screens/settings/player/equalizer/equalizer_page.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:yt_music/yt_music.dart';

import 'playlist_icon.dart';
import 'song_source.dart';
import 'song_thumbnail.dart';
import 'url_policy.dart';
import 'playlist_icons.dart';
import 'playlist_icon_widget.dart';
import '../generated/l10n.dart';
import '../screens/settings/widgets/color_icon.dart';
import '../services/bottom_message.dart';
import '../services/download_manager.dart';
import '../services/favourites_manager.dart';
import '../services/library.dart';
import '../services/media_player.dart';
import '../services/playlist_import_service.dart';
import '../services/settings_manager.dart';
import '../services/vlc_player_service.dart';
import '../utils/download_actions.dart';
import '../utils/text_controller_builder.dart';
import '../utils/playlist_thumbnail.dart';
import '../themes/colors.dart';
import '../themes/text_styles.dart';
import 'adaptive_widgets/adaptive_widgets.dart';
import 'format_duration.dart';
import '../utils/extensions.dart';

part 'modals/playlist_modals.dart';
part 'modals/text_field_modal.dart';
part 'modals/modal_layout.dart';

class Modals {
  static Future showCenterLoadingModal(BuildContext context, {String? title}) {
    return showDialog(
      context: context,
      useRootNavigator: false,
      builder: (context) {
        return AlertDialog(
          title: Text(title ?? S.of(context).Progress),
          content: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [CircularProgressIndicator()],
          ),
        );
      },
    );
  }

  static Future<String?> showTextField(
    BuildContext context, {
    String? title,
    String? hintText,
    String? doneText,
  }) {
    return showModalBottomSheet<String?>(
      context: context,
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _textFieldBottomModal(
        context,
        title: title,
        hintText: hintText,
        doneText: doneText,
      ),
    );
  }

  static Future<T?> showSelection<T>(
    BuildContext context,
    List<SelectionItem> items,
  ) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _showSelection(context, items),
    );
  }

  static void showSongBottomModal(BuildContext context, Map song) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _songBottomModal(context, song),
    );
  }

  static void showPlayerOptionsModal(BuildContext context, Map song) {
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => _playerOptionsModal(context, song),
    );
  }

  static void showPlaylistBottomModal(BuildContext context, Map playlist) {
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => _playlistBottomModal(context, playlist),
    );
  }

  static void showFavouritesBottomModal(BuildContext context, Map playlist) {
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => _favouritesBottomModal(context, playlist),
    );
  }

  static void showDownloadBottomModal(BuildContext context) {
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => _downloadBottomModal(context),
    );
  }

  static void showDownloadDetailsBottomModal(
    BuildContext context,
    Map playlist,
  ) {
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => _downloadDetailsBottomModal(context, playlist),
    );
  }

  static Future showArtistsBottomModal(
    BuildContext context,
    List artists, {
    String? leading,
    bool shouldPop = false,
  }) {
    return showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) =>
          _artistsBottomModal(context, artists, shouldPop: shouldPop),
    );
  }

  static void showCreateplaylistModal(BuildContext context, {Map? item}) {
    PlaylistIcon selectedIcon = PlaylistIcons.musicNoteList;
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return _createPlaylistModal(
              context,
              item,
              selectedIcon,
              (icon) => setState(() => selectedIcon = icon),
            );
          },
        );
      },
    );
  }

  static Future<PlaylistIcon?> showSelectPlaylistIconModal(
    BuildContext context, {
    Map? item,
  }) async {
    return await showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => _selectPlaylistIconModal(context),
    );
  }

  static void showImportplaylistModal(BuildContext context, {Map? item}) {
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => _importPlaylistModal(context),
    );
  }

  static void showEditPlaylistBottomModal(
    BuildContext context, {
    required String playlistId,
    required String iconId,
    String? name,
  }) {
    PlaylistIcon selectedIcon = PlaylistIcons.byId(iconId);
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return _editPlaylistBottomModal(
              context,
              playlistId: playlistId,
              name: name,
              selectedIcon: selectedIcon,
              onIconChanged: (icon) => setState(() => selectedIcon = icon),
            );
          },
        );
      },
    );
  }

  static void addToPlaylist(BuildContext context, Map item) {
    showModalBottomSheet(
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => _addToPlaylist(context, item),
    );
  }

  static Future<bool> showConfirmBottomModal(
    BuildContext context, {
    required String message,
    bool isDanger = false,
    String? doneText,
    String? cancelText,
  }) async {
    return await showModalBottomSheet(
          useRootNavigator: false,
          backgroundColor: Colors.transparent,
          useSafeArea: true,
          isScrollControlled: true,
          context: context,
          builder: (context) => _confirmBottomModal(
            context,
            message: message,
            isDanger: isDanger,
            doneText: doneText,
            cancelText: cancelText,
          ),
        ) ??
        false;
  }

  static void showAccentSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: false,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _accentSelector(context),
    );
  }
}

Future<void> _shareUri(String url) {
  return SharePlus.instance.share(ShareParams(uri: Uri.parse(url)));
}

Future<void> _playInVlc(BuildContext context, Map song) async {
  BottomMessage.showText(context, 'Opening in VLC...');
  try {
    await VlcPlayerService.playSong(Map<String, dynamic>.from(song));
    if (context.mounted) Navigator.pop(context);
  } catch (_) {
    if (context.mounted) {
      BottomMessage.showText(context, 'Could not open VLC.');
    }
  }
}

BottomModalLayout _confirmBottomModal(
  BuildContext context, {
  required String message,
  bool isDanger = false,
  String? doneText,
  String? cancelText,
}) {
  return BottomModalLayout(
    title: Center(
      child: Text(S.of(context).Confirm, style: bigTextStyle(context)),
    ),
    actions: [
      AdaptiveButton(
        color: Platform.isAndroid
            ? Theme.of(context).colorScheme.primary.withAlpha(30)
            : null,
        onPressed: () {
          Navigator.pop(context, false);
        },
        child: Text(cancelText ?? S.of(context).No),
      ),
      const SizedBox(width: 16),
      AdaptiveFilledButton(
        onPressed: () {
          Navigator.pop(context, true);
        },
        color: isDanger ? Colors.red : Theme.of(context).colorScheme.primary,
        child: Text(
          doneText ?? S.of(context).Yes,
          style: TextStyle(color: isDanger ? Colors.white : null),
        ),
      ),
    ],
    child: SingleChildScrollView(
      child: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [Text(message, textAlign: TextAlign.center)],
        ),
      ),
    ),
  );
}

