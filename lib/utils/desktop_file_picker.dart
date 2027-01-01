import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

/// Opens a small file picker that fits on a 1280x720 desktop screen.
Future<String?> showDesktopFilePicker(
  BuildContext context, {
  required String initialDirectory,
  required List<String> allowedExtensions,
}) {
  return showDialog<String?>(
    context: context,
    barrierDismissible: true,
    builder: (context) => _DesktopFilePickerDialog(
      initialDirectory: initialDirectory,
      allowedExtensions: allowedExtensions,
    ),
  );
}

/// Picks a folder. Uses a small built-in dialog on Linux.
Future<String?> pickDirectory(
  BuildContext context, {
  String? initialDirectory,
  List<String> recentDirectories = const [],
}) async {
  if (Platform.isLinux) {
    return showDesktopFolderPicker(
      context,
      initialDirectory: initialDirectory ?? '',
      recentDirectories: recentDirectories,
    );
  }
  try {
    // getDirectoryPath resolves Android SAF tree URIs to filesystem paths.
    // Local Music scanning and download writes need a filesystem path, but
    // pickDirectory() returns content:// tree URIs on Android.
    return await FilePicker.getDirectoryPath(
      dialogTitle: 'Choose a folder',
      initialDirectory: initialDirectory,
    );
  } catch (_) {
    return null;
  }
}

Future<String?> showDesktopFolderPicker(
  BuildContext context, {
  required String initialDirectory,
  List<String> recentDirectories = const [],
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (context) => _DesktopFolderPickerDialog(
      initialDirectory: initialDirectory,
      recentDirectories: recentDirectories,
    ),
  );
}

class _DesktopFolderPickerDialog extends StatefulWidget {
  const _DesktopFolderPickerDialog({
    required this.initialDirectory,
    this.recentDirectories = const [],
  });

  final String initialDirectory;
  final List<String> recentDirectories;

  @override
  State<_DesktopFolderPickerDialog> createState() =>
      _DesktopFolderPickerDialogState();
}

class _DesktopFolderPickerDialogState
    extends State<_DesktopFolderPickerDialog> {
  late Directory _directory;
  final TextEditingController _pathController = TextEditingController();
  List<Directory> _folders = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _directory = _startDirectory();
    _load(_directory);
  }

  @override
  void dispose() {
    _pathController.dispose();
    super.dispose();
  }

  void _openTypedPath(String raw) {
    var value = raw.trim();
    if (value == '~') {
      value = Platform.environment['HOME'] ?? value;
    } else if (value.startsWith('~/')) {
      value = '${Platform.environment['HOME'] ?? ''}${value.substring(1)}';
    }
    if (value.isNotEmpty && FileSystemEntity.isDirectorySync(value)) {
      _load(Directory(value));
    } else {
      setState(() => _error = 'Cannot open this folder.');
    }
  }

  Directory _startDirectory() {
    for (final candidate in [
      widget.initialDirectory,
      Platform.environment['HOME'] ?? '',
    ]) {
      if (candidate.isNotEmpty && FileSystemEntity.isDirectorySync(candidate)) {
        return Directory(candidate);
      }
    }
    return Directory('/');
  }

  void _load(Directory directory) {
    try {
      final folders =
          directory
              .listSync(followLinks: false)
              .whereType<Directory>()
              .where((dir) => !p.basename(dir.path).startsWith('.'))
              .toList()
            ..sort(
              (a, b) => p
                  .basename(a.path)
                  .toLowerCase()
                  .compareTo(p.basename(b.path).toLowerCase()),
            );
      setState(() {
        _directory = directory;
        _pathController.text = directory.path;
        _folders = folders;
        _error = null;
      });
    } catch (_) {
      setState(() => _error = 'Cannot open this folder.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parent = _directory.parent;
    return AlertDialog(
      title: const Text('Choose a folder'),
      content: SizedBox(
        width: 520,
        height: 360,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Up one folder',
                  onPressed: parent.path == _directory.path
                      ? null
                      : () => _load(parent),
                  icon: const Icon(Icons.arrow_upward),
                ),
                Expanded(
                  child: TextField(
                    controller: _pathController,
                    style: theme.textTheme.bodySmall,
                    textInputAction: TextInputAction.go,
                    onSubmitted: _openTypedPath,
                    decoration: const InputDecoration(
                      hintText: 'Type or paste a folder path',
                      isDense: true,
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Go to folder',
                  onPressed: () => _openTypedPath(_pathController.text),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            ),
            if (widget.recentDirectories.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final recent in widget.recentDirectories)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: Text(
                              p.basename(recent).isEmpty
                                  ? recent
                                  : p.basename(recent),
                              overflow: TextOverflow.ellipsis,
                            ),
                            tooltip: recent,
                            onPressed: () {
                              if (FileSystemEntity.isDirectorySync(recent)) {
                                _load(Directory(recent));
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const Divider(height: 1),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            Expanded(
              child: _folders.isEmpty
                  ? const Center(child: Text('No subfolders here.'))
                  : ListView(
                      children: [
                        for (final folder in _folders)
                          ListTile(
                            leading: const Icon(Icons.folder),
                            title: Text(p.basename(folder.path)),
                            onTap: () => _load(folder),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _directory.path),
          child: const Text('Use this folder'),
        ),
      ],
    );
  }
}

class _DesktopFilePickerDialog extends StatefulWidget {
  const _DesktopFilePickerDialog({
    required this.initialDirectory,
    required this.allowedExtensions,
  });

  final String initialDirectory;
  final List<String> allowedExtensions;

  @override
  State<_DesktopFilePickerDialog> createState() =>
      _DesktopFilePickerDialogState();
}

class _DesktopFilePickerDialogState extends State<_DesktopFilePickerDialog> {
  late Directory _directory;
  List<FileSystemEntity> _entries = const [];
  String? _selectedPath;
  String? _error;

  @override
  void initState() {
    super.initState();
    _directory = _startDirectory();
    _load(_directory);
  }

  Directory _startDirectory() {
    final initial = Directory(widget.initialDirectory);
    if (initial.existsSync()) return initial;

    final home = Platform.environment['HOME'];
    if (home != null && Directory(home).existsSync()) {
      return Directory(home);
    }
    return Directory('/');
  }

  bool _isAllowed(String path) {
    final lower = path.toLowerCase();
    return widget.allowedExtensions.any(
      (extension) => lower.endsWith('.${extension.toLowerCase()}'),
    );
  }

  void _load(Directory directory) {
    try {
      final entries =
          directory
              .listSync(followLinks: false)
              .where(
                (entry) =>
                    entry is Directory ||
                    (entry is File && _isAllowed(entry.path)),
              )
              .toList()
            ..sort((a, b) {
              final aIsDirectory = a is Directory;
              final bIsDirectory = b is Directory;
              if (aIsDirectory != bIsDirectory) {
                return aIsDirectory ? -1 : 1;
              }
              return p
                  .basename(a.path)
                  .toLowerCase()
                  .compareTo(p.basename(b.path).toLowerCase());
            });

      setState(() {
        _directory = directory;
        _entries = entries;
        _selectedPath = null;
        _error = null;
      });
    } catch (_) {
      setState(() {
        _error = 'Cannot open this folder.';
      });
    }
  }

  Future<void> _openSelected() async {
    final selected = _selectedPath;
    if (selected == null) return;

    try {
      final file = File(selected);
      // Check that the file can be opened without loading all its bytes.
      final handle = await file.open();
      await handle.close();
      if (!mounted) return;
      Navigator.pop(context, file.path);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Cannot read this file.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final width = math.min(900.0, screen.width - 48);
    final height = math.min(600.0, screen.height - 48);
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: width,
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  const Icon(Icons.folder_open),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Open backup file',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _directory.path,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: _entries.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final parent = _directory.parent;
                    final canGoUp = parent.path != _directory.path;
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.arrow_upward),
                      title: const Text('Parent folder'),
                      enabled: canGoUp,
                      onTap: canGoUp ? () => _load(parent) : null,
                    );
                  }

                  final entry = _entries[index - 1];
                  final isDirectory = entry is Directory;
                  final name = p.basename(entry.path);
                  final selected = !isDirectory && entry.path == _selectedPath;

                  return ListTile(
                    dense: true,
                    selected: selected,
                    leading: Icon(
                      isDirectory
                          ? Icons.folder
                          : Icons.insert_drive_file_outlined,
                    ),
                    title: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      if (isDirectory) {
                        _load(Directory(entry.path));
                      } else {
                        setState(() {
                          _selectedPath = entry.path;
                          _error = null;
                        });
                      }
                    },
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _selectedPath == null ? null : _openSelected,
                    child: const Text('Open'),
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
