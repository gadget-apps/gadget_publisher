import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  String? errorMessage,
  String? youtubeVideoId,
  Map<String, dynamic>? progress,
  Map<String, dynamic>? result,
}) {
  return SocialPost(
    id: 'p1',
    brand: PostBrand.angelsCare,
    format: PostFormat.reels,
    channels: const [
      PostChannel.facebookPage,
      PostChannel.instagram,
      PostChannel.threads,
      PostChannel.youtube,
    ],
    status: PostStatus.erro,
    origin: PostOrigin.ia,
    caption: 'Legenda de teste com corpo suficiente para o teste.',
    captionSuggested: 'Legenda de teste com corpo suficiente para o teste.',
    captionEdited: false,
    mediaUrl: 'https://x/y.mp4',
    briefing: 'Brief',
    creativeBrief: CreativeBrief(
      pieceKind: PieceKind.motionVideo,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective: 'objetivo de teste suficientemente claro para o brief',
      scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
      hookOnArt: 'Hook',
      supportOnArt: 'Apoio',
    ),
    imagePrompt: 'prompt' * 20,
    imagineArtPlan: const ImagineArtPlan(
      steps: [],
      summaryPt: '',
      creditWarningPt: '',
    ),
    artEngine: ArtEngine.cursor,
    textEngine: TextEngine.gemini,
    improvementCount: 0,
    createdByUid: 't',
    createdByEmail: 't@t',
    createdAt: DateTime(2026, 12, 17),
    errorMessage: errorMessage,
    youtubeVideoId: youtubeVideoId,
    publishProgress: progress,
    publishResult: result,
  );
}

ChannelPublishState _s(SocialPost p, PostChannel c) =>
    p.channelPublishInfos.firstWhere((i) => i.channel == c).state;

void main() {
  test('post novo: andamento por rede separa publicado de falhou', () {
    final p = _post(
      errorMessage: 'YouTube OAuth: Token has been expired or revoked.',
      progress: {
        'facebook': {'state': 'ok', 'id': 'fb1'},
        'instagram': {'state': 'ok', 'id': 'ig1'},
        'threads': {'state': 'ok', 'postId': 't1'},
        'youtube': {'state': 'failed'},
      },
    );
    expect(_s(p, PostChannel.facebookPage), ChannelPublishState.published);
    expect(_s(p, PostChannel.instagram), ChannelPublishState.published);
    expect(_s(p, PostChannel.threads), ChannelPublishState.published);
    expect(_s(p, PostChannel.youtube), ChannelPublishState.failed);
  });

  test('post antigo sem registro: falha só no canal citado no erro', () {
    final p = _post(
      errorMessage: 'YouTube OAuth: Token has been expired or revoked.',
    );
    expect(_s(p, PostChannel.youtube), ChannelPublishState.failed);
    expect(_s(p, PostChannel.facebookPage), ChannelPublishState.unknown);
    expect(_s(p, PostChannel.instagram), ChannelPublishState.unknown);
  });

  test('envio sem confirmação aparece como incerto', () {
    final p = _post(progress: {
      'instagram': {'state': 'sending'},
    });
    expect(_s(p, PostChannel.instagram), ChannelPublishState.uncertain);
  });

  test('youtubeVideoId preenchido = publicado', () {
    final p = _post(youtubeVideoId: 'abc123');
    expect(_s(p, PostChannel.youtube), ChannelPublishState.published);
  });

  test('resultado antigo com erro marca falha por rede', () {
    final p = _post(result: {
      'meta': {
        'facebook': {'id': 'fb9'},
        'instagram': {'error': 'x'},
      },
    });
    expect(_s(p, PostChannel.facebookPage), ChannelPublishState.published);
    expect(_s(p, PostChannel.instagram), ChannelPublishState.failed);
  });
}
