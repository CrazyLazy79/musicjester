import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/bottom_message.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/download_utils.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/utils/bottom_modals.dart';
import 'package:gyawun/utils/desktop_file_picker.dart';
import 'package:gyawun/utils/song_thumbnail.dart';

/// Shows the download size and folder, and lets the user delete several
/// downloads or choose another folder for future downloads.
class DownloadStoragePage extends StatefulWidget {
  const DownloadStoragePage({super.key});

  @override
  State<DownloadStoragePage> createState() => _DownloadStoragePageState();
}

class _DownloadStoragePageState extends State<DownloadStoragePage> {
  final DownloadManager _downloads = GetIt.I<DownloadManager>();
  final FileStorage _storage = GetIt.I<FileStorage>();
  final SettingsManager _settings = GetIt.I<SettingsManager>();

  List<Map<String, dynamic>> _songs = [];
  final Set<String> _selected = {};
  int? _totalBytes;
  bool _changingFolder = false;

  @override
  void initState() {
    super.initState();
    _downloads.downloadsNotifier.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _downloads.downloadsNotifier.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final songs = _downloads.downloadsNotifier.value
        .whereType<Map>()
        .where((song) => song['status'] == 'DOWNLOADED')
        .map((song) => Map<String, dynamic>.from(song))
        .toList();
    final total = await _downloads.totalDownloadedBytes();
    if (!mounted) return;
    setState(() {
      _songs = songs;
      _totalBytes = total;
      _selected.removeWhere(
        (id) => !songs.any((song) => song['videoId']?.toString() == id),
      );
    });
  }

  Future<void> _changeFolder() async {
    if (_changingFolder) return;
    setState(() => _changingFolder = true);
    try {
      final folder = await pickDirectory(
        context,
        initialDirectory: _settings.appFolder.isEmpty
            ? null
            : _settings.appFolder,
        recentDirectories: _settings.recentFolders,
      );
      if (folder == null) return;
      _settings.appFolder = folder;
      await _storage.setupPaths();
      await _settings.addRecentFolder(_settings.appFolder);
      if (!mounted) return;
      setState(() {});
      BottomMessage.showText(context, 'Download folder changed.');
    } catch (_) {
      if (mounted) {
        BottomMessage.showText(
          context,
          'Could not change the download folder.',
        );
      }
    } finally {
      if (mounted) setState(() => _changingFolder = false);
    }
  }

  Future<void> _deleteSelected() async {
    if (_selected.isEmpty) return;
    final count = _selected.length;
    final confirmed = await Modals.showConfirmBottomModal(
      context,
      message: count == 1
          ? 'Delete 1 downloaded song from this device?'
          : 'Delete $count downloaded songs from this device?',
      isDanger: true,
      doneText: 'Delete',
      cancelText: 'Cancel',
    );
    if (confirmed != true || !mounted) return;
    final ids = Set<String>.from(_selected);
    setState(() => _selected.clear());
    await _downloads.deleteDownloads(ids);
    if (mounted) {
      BottomMessage.showText(
        context,
        count == 1 ? '1 download deleted.' : '$count downloads deleted.',
      );
    }
  }

  void _toggleAll() {
    setState(() {
      if (_selected.length == _songs.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(_songs.map((song) => song['videoId'].toString()));
      }
    });
  }

  String _subtitle(Map<String, dynamic> song) {
    final subtitle = song['subtitle']?.toString() ?? '';
    if (subtitle.isNotEmpty) return subtitle;
    final artists = song['artists'];
    if (artists is List) {
      return artists
          .map((artist) => artist is Map ? artist['name'] : artist)
          .where((name) => name != null)
          .join(', ');
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalText = _totalBytes == null
        ? 'Calculating...'
        : formatDownloadSize(_totalBytes!);
    return Scaffold(
      appBar: AppBar(title: const Text('Download storage')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total download size', style: theme.textTheme.labelLarge),
                const SizedBox(height: 2),
                Text(totalText, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  'Folder: ${_storage.musicPath}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('download-storage-change-folder'),
                      onPressed: _changingFolder ? null : _changeFolder,
                      icon: const Icon(Icons.folder_open, size: 18),
                      label: const Text('Change folder'),
                    ),
                    if (_songs.isNotEmpty)
                      TextButton(
                        key: const ValueKey('download-storage-toggle-all'),
                        onPressed: _toggleAll,
                        child: Text(
                          _selected.length == _songs.length
                              ? 'Clear selection'
                              : 'Select all',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _songs.isEmpty
                ? const Center(child: Text('No downloaded songs.'))
                : ListView.builder(
                    key: const ValueKey('download-storage-list'),
                    itemCount: _songs.length,
                    itemBuilder: (context, index) {
                      final song = _songs[index];
                      final id = song['videoId'].toString();
                      final subtitle = _subtitle(song);
                      return CheckboxListTile(
                        key: ValueKey('download-storage-song-$id'),
                        value: _selected.contains(id),
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selected.add(id);
                            } else {
                              _selected.remove(id);
                            }
                          });
                        },
                        title: Text(
                          song['title']?.toString() ?? 'Unknown title',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: subtitle.isEmpty
                            ? null
                            : Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        secondary: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SongThumbnail(
                            song: song,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_selected.isNotEmpty)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('download-storage-delete'),
                    onPressed: _deleteSelected,
                    icon: const Icon(Icons.delete_outline),
                    label: Text('Delete selected (${_selected.length})'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
