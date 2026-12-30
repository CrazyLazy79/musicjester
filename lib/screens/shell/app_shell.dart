import 'dart:async';
import 'dart:io';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/update_service/update_service.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../../generated/l10n.dart';
import '../../utils/saved_playback_dialog.dart';
import 'widgets/bottom_player.dart';

class AppShell extends StatefulWidget {
  const AppShell({Key? key, required this.navigationShell})
    : super(key: key ?? const ValueKey('AppShell'));
  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  StreamSubscription? _intentSub;
  bool _resumePromptShown = false;

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      _intentSub = ReceiveSharingIntent.instance.getMediaStream().listen((
        value,
      ) {
        if (value.isNotEmpty) _handleIntent(value.first);
      });

      ReceiveSharingIntent.instance.getInitialMedia().then((value) {
        if (value.isNotEmpty) _handleIntent(value.first);
        ReceiveSharingIntent.instance.reset();
      });
    }

    UpdateService.autoCheck(context);
    if (!Platform.isAndroid && !Platform.isIOS) {
      HardwareKeyboard.instance.addHandler(_onDesktopKey);
    }
    // Android has no startup playback popup. Saved queues stay in Settings.
    if (!Platform.isAndroid) {
      final mediaPlayer = GetIt.I<MediaPlayer>();
      mediaPlayer.addListener(_onMediaPlayerChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _maybeOfferSavedPlayback();
      });
    }
  }

  bool _isEditingText() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return false;
    return context.widget is EditableText ||
        context.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  /// Desktop shortcuts: Space = play/pause, arrows = previous/next, / = search.
  bool _onDesktopKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (_isEditingText()) return false;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return false;
    }
    final player = GetIt.I<MediaPlayer>().player;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.space:
        player.playing ? player.pause() : player.play();
        return true;
      case LogicalKeyboardKey.arrowRight:
        if (player.hasNext) player.seekToNext();
        return true;
      case LogicalKeyboardKey.arrowLeft:
        player.seekToPrevious();
        return true;
      case LogicalKeyboardKey.slash:
        if (!mounted || GoRouterState.of(context).uri.path == '/search') {
          return true;
        }
        context.push('/search');
        return true;
    }
    return false;
  }

  void _onMediaPlayerChanged() {
    if (!mounted || _resumePromptShown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeOfferSavedPlayback();
    });
  }

  void _maybeOfferSavedPlayback() {
    if (!mounted || _resumePromptShown) return;
    final mediaPlayer = GetIt.I<MediaPlayer>();
    if (mediaPlayer.pendingSavedPlaybacks.isEmpty) return;
    _resumePromptShown = true;
    showSavedPlaybackPicker(context, startup: true);
  }

  void _handleIntent(SharedMediaFile value) {
    if (value.mimeType == 'text/plain' &&
        value.path.contains('music.youtube.com')) {
      Uri? uri = Uri.tryParse(value.path);
      if (uri != null) {
        if (uri.pathSegments.first == 'watch' &&
            uri.queryParameters['v'] != null) {
          context.push('/player', extra: uri.queryParameters['v']);
        } else if (uri.pathSegments.first == 'playlist' &&
            uri.queryParameters['list'] != null) {
          String id = uri.queryParameters['list']!;
          context.push(
            '/browse',
            extra: {
              'endpoint': {'browseId': id.startsWith('VL') ? id : 'VL$id'},
            },
          );
        }
      }
    }
  }

  @override
  void dispose() {
    if (!Platform.isAndroid && !Platform.isIOS) {
      HardwareKeyboard.instance.removeHandler(_onDesktopKey);
    }
    GetIt.I<MediaPlayer>().removeListener(_onMediaPlayerChanged);
    _intentSub?.cancel();
    super.dispose();
  }

  void _goBranch(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final frameColor = isDark
        ? Colors.black
        : theme.colorScheme.surfaceContainerLow;
    final panelColor = isDark
        ? const Color(0xFF121212)
        : theme.colorScheme.surface;
    final selectedIndex = widget.navigationShell.currentIndex;
    final wideSidebar = screenWidth >= 900;

    final destinations = [
      _NavDestination(
        icon: FluentIcons.home_24_regular,
        selectedIcon: FluentIcons.home_24_filled,
        label: S.of(context).Home,
      ),
      _NavDestination(
        icon: FluentIcons.library_24_regular,
        selectedIcon: FluentIcons.library_24_filled,
        label: 'Library',
      ),
      const _NavDestination(
        icon: Icons.radio_outlined,
        selectedIcon: Icons.radio,
        label: 'Radio',
      ),
      _NavDestination(
        icon: FluentIcons.settings_24_regular,
        selectedIcon: FluentIcons.settings_24_filled,
        label: S.of(context).Settings,
      ),
    ];

    return Scaffold(
      backgroundColor: frameColor,
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                if (screenWidth >= 450)
                  Container(
                    width: wideSidebar ? 240 : 72,
                    margin: const EdgeInsets.fromLTRB(8, 8, 0, 8),
                    decoration: BoxDecoration(
                      color: panelColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: wideSidebar
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            wideSidebar ? 20 : 0,
                            20,
                            16,
                            16,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                FluentIcons.music_note_2_24_filled,
                                color: theme.colorScheme.primary,
                              ),
                              if (wideSidebar) ...[
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Music Jester',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        for (var i = 0; i < destinations.length; i++)
                          _SidebarItem(
                            destination: destinations[i],
                            selected: selectedIndex == i,
                            expanded: wideSidebar,
                            onTap: () => _goBranch(i),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ColoredBox(
                        color: panelColor,
                        child: widget.navigationShell,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const BottomPlayer(),
        ],
      ),
      bottomNavigationBar: screenWidth < 450
          ? NavigationBar(
              selectedIndex: selectedIndex,
              labelBehavior: .onlyShowSelected,
              destinations: [
                for (final destination in destinations)
                  NavigationDestination(
                    selectedIcon: Icon(destination.selectedIcon),
                    icon: Icon(destination.icon),
                    label: destination.label,
                  ),
              ],
              backgroundColor: panelColor,
              onDestinationSelected: _goBranch,
            )
          : null,
    );
  }
}

class _NavDestination {
  const _NavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.destination,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  final _NavDestination destination;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;
    final content = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Icon(
          selected ? destination.selectedIcon : destination.icon,
          color: color,
          size: 24,
        ),
        if (expanded) ...[
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: color,
                fontSize: 15,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
    final item = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          hoverColor: theme.colorScheme.onSurface.withValues(alpha: 0.08),
          child: Container(
            height: 44,
            padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 0),
            alignment: expanded ? Alignment.centerLeft : Alignment.center,
            child: content,
          ),
        ),
      ),
    );
    if (expanded) return item;
    return Tooltip(message: destination.label, child: item);
  }
}
