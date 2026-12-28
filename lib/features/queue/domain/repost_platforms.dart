import '../../generation/domain/caption_quality.dart';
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

  /// Motivo pelo qual a plataforma não aceita este conteúdo, ou null.
  /// Reason the platform does not accept this content, or null.
  static String? unavailableReason(SocialPost post, PostChannel channel) {
    final media = mediaOf(post);
    final video =
        post.isMotionPiece ||
        SocialPost.looksLikeVideoUrl(media) ||
        _workerVideo(media);
    switch (channel) {
      case PostChannel.linkedin:
        if (video) {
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

  static List<PostChannel> ordered(Iterable<PostChannel> channels) => [
    for (final c in PostChannel.values)
      if (channels.contains(c)) c,
  ];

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

  static String? immediateError(
    SocialPost post,
    Iterable<PostChannel> channels,
  ) {
    final error = selectionError(post, channels);
    if (error != null) return error;
    return contentError(post);
  }

  static String? contentError(SocialPost post) {
    final media = mediaOf(post);
    if (media.isEmpty || (post.isMotionPiece && !post.hasPublishableFinalArt)) {
      return 'Anexe a arte final antes de repostar imediatamente.';
    }
    if (post.isStubMedia ||
        media.contains('local_stub') ||
        media.contains('placehold.co')) {
      return 'Substitua a mídia provisória antes de repostar imediatamente.';
    }
    if (isCaptionPlaceholder(captionOf(post))) {
      return 'Este post precisa de uma legenda válida para ser repostado agora.';
    }
    return null;
  }
}
