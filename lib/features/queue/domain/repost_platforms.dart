import '../../generation/domain/caption_quality.dart';
import 'creative_brief.dart';
import 'social_post.dart';

/// Regras de repostagem por plataforma, alinhadas ao worker de publicação.
/// Per-platform repost rules, aligned with the publishing worker.
abstract final class RepostPlatforms {
  static String mediaOf(SocialPost post) {
    final media = (post.mediaUrl ?? '').trim();
    if (media.isNotEmpty) return media;
    if (post.isStaticPiece) return (post.stillUrl ?? '').trim();
    return '';
  }

  static String captionOf(SocialPost post) {
    if (post.caption.trim().isNotEmpty) return post.caption;
    return post.captionSuggested;
  }

  static String subjectOf(SocialPost post) {
    final hook = post.creativeBrief.hookOnArt.trim();
    if (hook.isNotEmpty) return hook;
    final objective = post.creativeBrief.objective.trim();
    if (objective.isNotEmpty) return objective;
    return post.briefing.trim();
  }

  static bool _workerVideo(String media) {
    final raw = media.toLowerCase();
    final path = raw.split('?').first;
    return path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.webm') ||
        raw.contains('video%2fmp4') ||
        raw.contains('contenttype=video') ||
        raw.contains('/veo_') ||
        raw.contains('ffmpeg_motion') ||
        RegExp(r'imagineart_[^/]*\.mp4').hasMatch(raw);
  }

  static bool _isVideoMedia(String media) =>
      SocialPost.looksLikeVideoUrl(media) || _workerVideo(media);

  /// No Feed, a extensão final do arquivo define se a mídia é imagem.
  /// In Feed, the file's final extension determines whether the media is an image.
  static bool _feedVideo(String media) {
    var path = media.split('?').first.split('#').first;
    try {
      path = Uri.decodeComponent(path);
    } on ArgumentError {
      // Mantém o caminho original.
      // Keep the original path.
    }
    path = path.toLowerCase();
    if (RegExp(r'\.(jpe?g|png|webp|gif)$').hasMatch(path)) return false;
    if (RegExp(r'\.(mp4|mov|webm|m4v)$').hasMatch(path)) return true;
    return _isVideoMedia(media);
  }

  /// Imagem que o LinkedIn recebe ao repostar um Feed.
  /// Image LinkedIn receives when reposting a Feed.
  static String linkedinMediaOf(SocialPost post) {
    if (post.format != PostFormat.feed) return mediaOf(post);
    final media = (post.mediaUrl ?? '').trim();
    final still = (post.stillUrl ?? '').trim();
    if (media.isNotEmpty && !_feedVideo(media)) return media;
    if (still.isNotEmpty && !_feedVideo(still)) return still;
    return media.isNotEmpty ? media : still;
  }

  /// Feed em vídeo que usa a imagem salva somente no LinkedIn.
  /// Video Feed that uses its saved image only on LinkedIn.
  static bool usesSeparateLinkedinImage(SocialPost post) {
    if (post.format != PostFormat.feed) return false;
    final image = linkedinMediaOf(post);
    return image.isNotEmpty && !_feedVideo(image) && image != mediaOf(post);
  }

  static bool splitsLinkedin(SocialPost post, Iterable<PostChannel> channels) =>
      channels.contains(PostChannel.linkedin) &&
      channels.any((c) => c != PostChannel.linkedin) &&
      usesSeparateLinkedinImage(post);

  static bool usesFeedImageForLinkedin(
    SocialPost post,
    Iterable<PostChannel> channels,
  ) {
    if (post.format != PostFormat.feed ||
        !channels.contains(PostChannel.linkedin)) {
      return false;
    }
    final image = linkedinMediaOf(post);
    return image.isNotEmpty && !_feedVideo(image);
  }

  /// Motivo pelo qual a plataforma não aceita este conteúdo, ou null.
  /// Reason the platform does not accept this content, or null.
  static String? unavailableReason(SocialPost post, PostChannel channel) {
    final media = mediaOf(post);
    switch (channel) {
      case PostChannel.linkedin:
        if (post.format == PostFormat.feed) {
          final image = linkedinMediaOf(post);
          if (_feedVideo(image)) {
            return 'Este Feed contém um vídeo e não tem imagem salva para o LinkedIn.';
          }
          return null;
        }
        if (post.isMotionPiece || _isVideoMedia(media)) {
          return 'O LinkedIn aceita somente imagens neste Publisher.';
        }
        return null;
      case PostChannel.youtube:
        if (!_workerVideo(media)) {
          return 'O YouTube Shorts exige um vídeo.';
        }
        return null;
      case PostChannel.facebookPage:
      case PostChannel.instagram:
      case PostChannel.threads:
        return null;
    }
  }

  static bool convertsStoryToFeed(
    SocialPost post,
    Iterable<PostChannel> channels,
  ) =>
      post.format == PostFormat.stories &&
      channels.any((c) => c != PostChannel.instagram);

  static PostFormat formatFor(
    SocialPost post,
    Iterable<PostChannel> channels,
  ) => convertsStoryToFeed(post, channels) ? PostFormat.feed : post.format;

  static String? selectionError(
    SocialPost post,
    Iterable<PostChannel> channels,
  ) {
    if (!post.canRepost) {
      return 'Este post ainda não pode ser repostado.';
    }
    if (channels.isEmpty) {
      return 'Selecione ao menos uma plataforma.';
    }
    for (final c in ordered(channels)) {
      final reason = unavailableReason(post, c);
      if (reason != null) return '${c.label}: $reason';
    }
    return null;
  }

  static List<PostChannel> ordered(Iterable<PostChannel> channels) => [
    for (final c in PostChannel.values)
      if (channels.contains(c)) c,
  ];

  static String? immediateError(
    SocialPost post,
    Iterable<PostChannel> channels,
  ) {
    final error = selectionError(post, channels);
    if (error != null) return error;
    return contentError(post, channels);
  }

  static String? contentError(
    SocialPost post, [
    Iterable<PostChannel>? channels,
  ]) {
    if (channels != null && usesFeedImageForLinkedin(post, channels)) {
      final image = linkedinMediaOf(post);
      final imageError = _mediaError(image, imageOnly: true, post: post);
      if (imageError != null) return imageError;
      if (splitsLinkedin(post, channels)) return contentError(post);
      return _captionError(post);
    }
    final media = mediaOf(post);
    if (media.isEmpty || (post.isMotionPiece && !post.hasPublishableFinalArt)) {
      return 'Anexe a arte final antes de repostar imediatamente.';
    }
    final mediaError = _mediaError(media, imageOnly: false, post: post);
    if (mediaError != null) return mediaError;
    return _captionError(post);
  }

  static String? _mediaError(
    String media, {
    required bool imageOnly,
    required SocialPost post,
  }) {
    if (media.isEmpty) {
      return 'Anexe a arte final antes de repostar imediatamente.';
    }
    final stub = imageOnly
        ? (post.generationProvider ?? '').contains('local_stub')
        : post.isStubMedia;
    if (stub ||
        media.contains('local_stub') ||
        media.contains('placehold.co')) {
      return 'Substitua a mídia provisória antes de repostar imediatamente.';
    }
    return null;
  }

  static String? _captionError(SocialPost post) {
    if (isCaptionPlaceholder(captionOf(post))) {
      return 'Este post precisa de uma legenda válida para ser repostado agora.';
    }
    return null;
  }

  static CreativeBrief briefFor(
    SocialPost post,
    Iterable<PostChannel> channels,
  ) {
    if (usesFeedImageForLinkedin(post, channels) &&
        post.creativeBrief.pieceKind != PieceKind.staticImage) {
      return post.creativeBrief.copyWith(pieceKind: PieceKind.staticImage);
    }
    return post.creativeBrief;
  }
}
