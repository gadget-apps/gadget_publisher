import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

/// Player de vídeo HTML no Flutter Web (validação do motion).
/// HTML video player on Flutter Web (motion validation).
class WebVideoPlayer extends StatefulWidget {
  const WebVideoPlayer({
    super.key,
    required this.url,
    this.autoplay = false,
  });

  final String url;
  final bool autoplay;

  @override
  State<WebVideoPlayer> createState() => _WebVideoPlayerState();
}

class _WebVideoPlayerState extends State<WebVideoPlayer> {
  late final String _viewType;
  html.VideoElement? _video;

  @override
  void initState() {
    super.initState();
    _viewType =
        'publisher-video-${widget.url.hashCode}-${DateTime.now().microsecondsSinceEpoch}';
    // ignore: undefined_prefixed_name
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final video = html.VideoElement()
        ..src = widget.url
        ..controls = true
        ..autoplay = widget.autoplay
        ..muted = false
        ..preload = 'auto'
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'contain'
        ..style.backgroundColor = '#000000';
      video.setAttribute('playsinline', 'true');
      video.setAttribute('controlsList', 'nodownload');
      _video = video;
      return video;
    });
  }

  @override
  void didUpdateWidget(covariant WebVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Troca o arquivo na hora: depois da trilha a prévia não pode ficar no MP4 mudo.
    // Swap the file immediately: after the theme, preview must not stay on the silent MP4.
    if (oldWidget.url == widget.url) return;
    final video = _video;
    if (video == null) return;
    video
      ..src = widget.url
      ..muted = false
      ..load();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
