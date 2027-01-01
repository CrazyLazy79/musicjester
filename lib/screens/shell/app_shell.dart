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
import '../../services/app_logger.dart';
import 'widgets/bottom_player.dart';

/// Finds a supported YouTube Music link in shared text.
/// Returns null for unsupported text or links.
@visibleForTesting
({String? videoId, String? playlistId})? parseSharedYouTubeTarget(String text) {
  final match = RegExp(
    r'https?://(?:www\.)?music\.youtube\.com/\S*',
    caseSensitive: false,
  ).firstMatch(text);
  final rawCandidate = match?.group(0) ?? text.trim();
  final candidate = rawCandidate.replaceFirst(
    RegExp(r'''[\s.,;:!?)\]}>"'”’]+$'''),
    '',
  );
  final uri = Uri.tryParse(candidate);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      (uri.host != 'music.youtube.com' &&
          uri.host != 'www.music.youtube.com')) {
    return null;
  }
  final segments = uri.pathSegments;
  if (segments.isEmpty) return null;
  if (segments.first == 'watch') {
    final videoId = uri.queryParameters['v'];
    if (videoId == null || videoId.isEmpty) return null;
    return (videoId: videoId, playlistId: null);
  }
  if (segments.first == 'playlist') {
    final id = uri.queryParameters['list'];
    if (id == null || id.isEmpty) return null;
    return (videoId: null, playlistId: id);
  }
  return null;
}

class AppShell extends StatefulWidget {
  const AppShell({Key? key, required this.navigationShell})
    : super(key: key ?? const ValueKey('AppShell'));
  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  StreamSubscription? _intentSub;

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      _intentSub = ReceiveSharingIntent.instance.getMediaStream().listen((
        value,
      ) {
        if (!mounted) return;
        if (value.isNotEmpty) _handleIntent(value.first);
      });

      _loadInitialIntent();
    }

    UpdateService.instance.autoCheck(context);
    if (!Platform.isAndroid && !Platform.isIOS) {
      HardwareKeyboard.instance.addHandler(_onDesktopKey);
    }
  }

  Future<void> _loadInitialIntent() async {
    try {
      final value = await ReceiveSharingIntent.instance.getInitialMedia();
      if (!mounted) return;
      if (value.isNotEmpty) _handleIntent(value.first);
    } catch (e, s) {
      AppLogger.error(
        'share_intent',
        'Could not read shared media',
        error: e,
        stackTrace: s,
      );
    } finally {
      try {
        await ReceiveSharingIntent.instance.reset();
      } catch (_) {
        // Best effort: the platform could be unavailable on this device.
      }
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
        unawaited(GetIt.I<MediaPlayer>().togglePlayPause());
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

  void _handleIntent(SharedMediaFile value) {
    if (!mounted || value.mimeType != 'text/plain') return;
    final target = parseSharedYouTubeTarget(value.path);
    if (target == null) return;
    final videoId = target.videoId;
    if (videoId != null) {
      context.push('/player', extra: videoId);
      return;
    }
    final id = target.playlistId;
    if (id != null) {
      context.push(
        '/browse',
        extra: {
          'endpoint': {'browseId': id.startsWith('VL') ? id : 'VL$id'},
        },
      );
    }
  }

  @override
  void dispose() {
    if (!Platform.isAndroid && !Platform.isIOS) {
      HardwareKeyboard.instance.removeHandler(_onDesktopKey);
    }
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
        label: S.of(context).Library,
      ),
      _NavDestination(
        icon: Icons.radio_outlined,
        selectedIcon: Icons.radio,
        label: S.of(context).Radio,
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
