import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/repost_platforms.dart';
import 'package:gadget_publisher/features/queue/presentation/widgets/repost_platforms_dialog.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  PostFormat format = PostFormat.feed,
  String? mediaUrl = 'https://x/y.jpg',
  String caption = 'Legenda de teste com corpo suficiente para o teste.',
  PostStatus status = PostStatus.publicado,
  PieceKind? pieceKind,
  String? stillUrl,
}) {
  return SocialPost(
    id: 'p1',
    brand: PostBrand.angelsCare,
    format: format,
    channels: const [PostChannel.facebookPage, PostChannel.instagram],
    status: status,
    origin: PostOrigin.ia,
    caption: caption,
    captionSuggested: 'Legenda de teste com corpo suficiente para o teste.',
    captionEdited: false,
    mediaUrl: mediaUrl,
    stillUrl: stillUrl,
    briefing: 'Brief',
    creativeBrief: CreativeBrief(
      pieceKind:
          pieceKind ??
          (format == PostFormat.reels
              ? PieceKind.motionVideo
              : PieceKind.staticImage),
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
  );
}

void main() {
  test('imagem pode ir ao LinkedIn, mas não ao YouTube', () {
    final p = _post();
    expect(RepostPlatforms.immediateError(p, [PostChannel.linkedin]), isNull);
    expect(RepostPlatforms.immediateError(p, [PostChannel.youtube]), isNotNull);
    expect(RepostPlatforms.immediateError(p, []), isNotNull);
  });

  test('vídeo pode ir ao YouTube, mas não ao LinkedIn', () {
    final p = _post(format: PostFormat.reels, mediaUrl: 'https://x/y.mp4');
    expect(RepostPlatforms.immediateError(p, [PostChannel.youtube]), isNull);
    expect(
      RepostPlatforms.immediateError(p, [PostChannel.linkedin]),
      isNotNull,
    );
  });

  test('Feed com imagem libera LinkedIn mesmo com brief de vídeo', () {
    for (final url in [
      'https://x/y.jpg?alt=media&token=abc',
      'https://x/ffmpeg_motion/y.png',
      'https://x/y.mp4.jpg',
      'https://x/image-without-extension',
    ]) {
      final p = _post(mediaUrl: url, pieceKind: PieceKind.motionVideo);
      expect(
        RepostPlatforms.immediateError(p, [PostChannel.linkedin]),
        isNull,
        reason: url,
      );
      expect(RepostPlatforms.linkedinMediaOf(p), url);
      expect(
        RepostPlatforms.briefFor(p, [PostChannel.linkedin]).pieceKind,
        PieceKind.staticImage,
      );
    }
  });

  test('Feed em vídeo usa a imagem salva no LinkedIn', () {
    final p = _post(
      mediaUrl: 'https://x/y.mp4',
      stillUrl: 'https://x/y.jpg',
      pieceKind: PieceKind.motionVideo,
    );
    expect(RepostPlatforms.immediateError(p, [PostChannel.linkedin]), isNull);
    expect(RepostPlatforms.linkedinMediaOf(p), 'https://x/y.jpg');
    expect(RepostPlatforms.mediaOf(p), 'https://x/y.mp4');
    expect(
      RepostPlatforms.splitsLinkedin(p, [
        PostChannel.linkedin,
        PostChannel.instagram,
      ]),
      isTrue,
    );
    expect(RepostPlatforms.splitsLinkedin(p, [PostChannel.linkedin]), isFalse);

    final noStill = _post(mediaUrl: 'https://x/y.mp4');
    expect(
      RepostPlatforms.unavailableReason(noStill, PostChannel.linkedin),
      isNotNull,
    );
    final onlyStill = _post(
      mediaUrl: null,
      stillUrl: 'https://x/y.jpg',
      pieceKind: PieceKind.motionVideo,
    );
    expect(
      RepostPlatforms.immediateError(onlyStill, [PostChannel.linkedin]),
      isNull,
    );
  });

  test('Story repostado fora do Instagram vira Feed', () {
    final p = _post(format: PostFormat.stories);
    expect(
      RepostPlatforms.formatFor(p, [PostChannel.instagram]),
      PostFormat.stories,
    );
    expect(
      RepostPlatforms.formatFor(p, [PostChannel.linkedin]),
      PostFormat.feed,
    );
  });

  test('bloqueia publicação imediata sem conteúdo final', () {
    expect(
      RepostPlatforms.immediateError(_post(caption: 'Revise o prompt'), [
        PostChannel.linkedin,
      ]),
      isNotNull,
    );
    expect(
      RepostPlatforms.immediateError(_post(status: PostStatus.pendente), [
        PostChannel.linkedin,
      ]),
      isNotNull,
    );
    expect(
      RepostPlatforms.immediateError(
        _post(format: PostFormat.reels, mediaUrl: 'https://x/y.jpg'),
        [PostChannel.instagram],
      ),
      isNotNull,
    );
  });

  Future<void> open(
    WidgetTester tester,
    SocialPost post,
    Future<RepostResult> Function(List<PostChannel>, bool) submit, {
    Size size = const Size(1200, 1400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<RepostResult>(
                context: context,
                builder: (_) =>
                    RepostPlatformsDialog(post: post, onSubmit: submit),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final f = find.byKey(ValueKey(key));
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pump();
  }

  testWidgets('botão do LinkedIn reposta imediatamente só no LinkedIn', (
    tester,
  ) async {
    final calls = <(List<PostChannel>, bool)>[];
    final done = Completer<RepostResult>();
    await open(tester, _post(), (channels, immediate) {
      calls.add((channels, immediate));
      return done.future;
    });

    await tap(tester, 'repost-select-instagram');
    await tap(tester, 'repost-now-linkedin');
    expect(calls, isEmpty);
    expect(find.text('Publicar agora em: LinkedIn'), findsOneWidget);

    await tap(tester, 'repost-confirm');
    await tap(tester, 'repost-confirm');
    expect(calls.length, 1);
    expect(calls.single.$1, [PostChannel.linkedin]);
    expect(calls.single.$2, isTrue);

    done.complete(const RepostResult(id: 'new', message: 'ok'));
    await tester.pumpAndSettle();
    expect(find.byType(RepostPlatformsDialog), findsNothing);
  });

  testWidgets('várias plataformas e cópia para revisão no celular', (
    tester,
  ) async {
    final calls = <(List<PostChannel>, bool)>[];
    await open(tester, _post(), (channels, immediate) async {
      calls.add((channels, immediate));
      return const RepostResult(id: 'new', message: 'ok');
    }, size: const Size(360, 740));
    expect(tester.takeException(), isNull);
    final youtube = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey('repost-now-youtube')),
    );
    expect(youtube.onPressed, isNull);

    await tap(tester, 'repost-select-linkedin');
    await tap(tester, 'repost-select-threads');
    await tap(tester, 'repost-draft');
    await tester.pumpAndSettle();
    expect(calls.single.$1, [PostChannel.threads, PostChannel.linkedin]);
    expect(calls.single.$2, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkbox do LinkedIn fica habilitado para Feed com imagem', (
    tester,
  ) async {
    final calls = <List<PostChannel>>[];
    await open(tester, _post(pieceKind: PieceKind.motionVideo), (
      channels,
      immediate,
    ) async {
      calls.add(channels);
      return const RepostResult(id: 'new', message: 'ok');
    });
    final checkbox = tester.widget<Checkbox>(
      find.byKey(const ValueKey('repost-select-linkedin')),
    );
    expect(checkbox.onChanged, isNotNull);
    await tap(tester, 'repost-select-linkedin');
    await tap(tester, 'repost-selected');
    await tap(tester, 'repost-confirm');
    await tester.pumpAndSettle();
    expect(calls.single, [PostChannel.linkedin]);
  });

  testWidgets('erro ao criar repostagem aparece no diálogo', (tester) async {
    await open(tester, _post(), (channels, immediate) async {
      throw StateError('sem conexão');
    });
    await tap(tester, 'repost-now-linkedin');
    await tap(tester, 'repost-confirm');
    await tester.pumpAndSettle();
    expect(find.textContaining('sem conexão'), findsOneWidget);
    expect(find.byType(RepostPlatformsDialog), findsOneWidget);
  });
}
