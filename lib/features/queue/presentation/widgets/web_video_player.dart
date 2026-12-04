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
        ..muted = widget.autoplay
        ..preload = 'metadata'
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'contain'
        ..style.backgroundColor = '#000000';
      video.setAttribute('playsinline', 'true');
      video.setAttribute('controlsList', 'nodownload');
      return video;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
