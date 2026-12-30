import 'dart:io';

import 'package:audiotags/audiotags.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/utils/enhanced_image.dart';

import '../services/download_manager.dart';
import 'song_source.dart';

class SongThumbnail extends StatefulWidget {
  final Map song;
  final double? dp;
  final double? width;
  final double? height;
  final FilterQuality filterQuality;
  final BoxFit? fit;
  final Widget Function(BuildContext, String, Object)? errorWidget;
  final void Function(ImageProvider)? onImageReady;

  const SongThumbnail({
    super.key,
    required this.song,
    this.dp,
    this.height,
    this.width,
    this.filterQuality = FilterQuality.high,
    this.fit,
    this.errorWidget,
    this.onImageReady,
  });

  @override
  State<SongThumbnail> createState() => _SongThumbnailState();
}

class _SongThumbnailState extends State<SongThumbnail> {
  MemoryImage? _localImageProvider;
  bool _isCheckingLocal = true;
  ImageProvider? _lastNotifiedProvider;

  @override
  void initState() {
    super.initState();
    _checkLocalThumbnail();
  }

  @override
  void didUpdateWidget(covariant SongThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);

    final oldId = oldWidget.song['videoId'] ?? '';
    final newId = widget.song['videoId'] ?? '';

    if (oldId != newId) {
      _lastNotifiedProvider = null;
      _checkLocalThumbnail();
    }
  }

  Future<void> _checkLocalThumbnail() async {
    if (!_isCheckingLocal) setState(() => _isCheckingLocal = true);
    MemoryImage? foundImage;
    final downloadSong = GetIt.I<DownloadManager>().getDownload(
      widget.song['videoId'],
    );
    if (downloadSong != null &&
        downloadSong['status'] == "DOWNLOADED" &&
        downloadSong['path'] != null) {
      try {
        final Tag? tag = await AudioTags.read(downloadSong['path']);
        if (tag?.pictures.isNotEmpty == true) {
          foundImage = MemoryImage(tag!.pictures.first.bytes);
        }
      } catch (e) {
        debugPrint("Errore lettura tag: $e");
        _localImageProvider = null;
        _isCheckingLocal = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _localImageProvider = foundImage;
      _isCheckingLocal = false;
    });
  }

  Widget _buildDisplayImage(ImageProvider provider) {
    if (widget.onImageReady != null && provider != _lastNotifiedProvider) {
      _lastNotifiedProvider = provider;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onImageReady!(provider);
      });
    }
    return RepaintBoundary(
      child: Image(
        image: provider,
        height: widget.height,
        width: widget.width,
        fit: widget.fit,
        filterQuality: widget.filterQuality,
        gaplessPlayback: true,
      ),
    );
  }

  Widget _buildCachedNetworkImage(List<String> urls, int index) {
    return RepaintBoundary(
      child: CachedNetworkImage(
        imageUrl: urls[index],
        height: widget.height,
        width: widget.width,
        fit: widget.fit,
        filterQuality: widget.filterQuality,
        imageBuilder: (context, provider) => _buildDisplayImage(provider),
        placeholder: (context, url) =>
            SizedBox(height: widget.height, width: widget.width),
        errorWidget: (index + 1 < urls.length)
            ? (context, url, error) => _buildCachedNetworkImage(urls, index + 1)
            : widget.errorWidget,
      ),
    );
  }

  Widget _fallbackIcon() {
    final size = widget.width ?? widget.height ?? 48.0;
    final icon = songSourceOf(widget.song).isRadio
        ? Icons.radio
        : Icons.music_note;
    return SizedBox(
      height: widget.height,
      width: widget.width,
      child: Center(child: Icon(icon, size: size * 0.6)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingLocal) {
      return SizedBox(height: widget.height, width: widget.width);
    }
    if (_localImageProvider != null) {
      return _buildDisplayImage(_localImageProvider!);
    }
    final localArt = widget.song['localArtPath']?.toString() ?? '';
    if (localArt.isNotEmpty && File(localArt).existsSync()) {
      return RepaintBoundary(
        child: Image.file(
          File(localArt),
          height: widget.height,
          width: widget.width,
          fit: widget.fit,
          filterQuality: widget.filterQuality,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) => _fallbackIcon(),
        ),
      );
    }
    final thumbnails = widget.song['thumbnails'];
    final String baseUrl =
        (thumbnails is List &&
            thumbnails.isNotEmpty &&
            thumbnails.first is Map &&
            thumbnails.first['url'] != null)
        ? thumbnails.first['url'].toString()
        : '';
    if (baseUrl.trim().isEmpty) {
      return _fallbackIcon();
    }
    final List<String> urls = [
      getEnhancedImage(baseUrl, dp: widget.dp, width: widget.width),
      getEnhancedImage(baseUrl, quality: 'medium'),
      getEnhancedImage(baseUrl, quality: 'low'),
    ];
    return _buildCachedNetworkImage(urls, 0);
  }
}
