import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  PostStatus status = PostStatus.revisaoStill,
  PostBrand brand = PostBrand.angelsCare,
  PostFormat format = PostFormat.reels,
  List<PostChannel> channels = const [PostChannel.instagram],
  String? stillUrl =
      'https://firebasestorage.googleapis.com/v0/b/x/o/still.jpg',
  String? mediaUrl,
  String? generationProvider,
  String? engineFallbackNotePt,
  String? errorMessage,
  String? publishNote,
  ArtEngine artEngine = ArtEngine.cursor,
  bool mascot = false,
}) {
  return SocialPost(
    id: 'handoff1',
    brand: brand,
    format: format,
    channels: channels,
    status: status,
    origin: PostOrigin.ia,
    caption: 'Legenda de handoff com corpo suficiente para o teste.',
    captionSuggested: 'Legenda de handoff com corpo suficiente para o teste.',
    captionEdited: false,
    mediaUrl: mediaUrl,
    stillUrl: stillUrl,
    briefing: 'Uniforme do cuidador',
    creativeBrief: CreativeBrief(
      pieceKind: format == PostFormat.reels
          ? PieceKind.motionVideo
          : PieceKind.staticImage,
      useAnjelino: mascot,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective: 'objetivo de teste suficientemente claro para o brief',
      scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
      hookOnArt: 'Uniforme fixo gera confiança',
      supportOnArt: 'Scrub',
    ),
    imagePrompt: 'prompt' * 20,
    imagineArtPlan: const ImagineArtPlan(
      steps: [],
      summaryPt: '',
      creditWarningPt: '',
    ),
    artEngine: artEngine,
    textEngine: TextEngine.gemini,
    improvementCount: 0,
    createdByUid: 't',
    createdByEmail: 't@t',
    createdAt: DateTime(2026, 12, 9),
    generationProvider: generationProvider,
    engineFallbackNotePt: engineFallbackNotePt,
    errorMessage: errorMessage,
    publishNote: publishNote,
  );
}

void main() {
  group('SocialPost handoff kit', () {
    test('pasta do post na marca / Marcas', () {
      final p = _post();
      expect(
        p.stillKitFolderWindows,
        "G:\\Meu Drive\\GadgetApps\\Marketing\\Angel's Care\\Posts Redes Sociais\\handoff1",
      );
      expect(
        SocialPost.brandPostsFolderWindows(PostBrand.gadgetApps),
        r'G:\Meu Drive\GadgetApps\Marketing\Gadget Apps\Posts Redes Sociais',
      );
      expect(
        SocialPost.brandPostsFolderWindows(PostBrand.diariaSegura),
        r'G:\Meu Drive\GadgetApps\Marketing\Diária Segura\Posts Redes Sociais',
      );
      expect(p.postsBrandFolderWindows, contains(r'\Marcas\angels_care'));
      expect(p.postsGeneratedFolderWindows, p.stillKitFolderWindows);
    });

    test('handoffKitFiles AC com/sem Lino', () {
      final off = _post(mascot: false).handoffKitFiles;
      expect(off, isNotEmpty);
      expect(off.any((e) => e.label.toLowerCase().contains('logo')), isTrue);
      final on = _post(mascot: true).handoffKitFiles;
      expect(on.length, greaterThan(off.length));
      expect(on.any((e) => e.path.contains('lino') || e.path.contains('Lino') || e.path.contains('mascote')), isTrue);
    });

    test('cursorStillHandoffPt / cursorHandoffPt', () {
      final p = _post();
      expect(p.cursorStillHandoffPt, contains("Angel's Care"));
      expect(p.cursorStillHandoffPt, contains('gerar STILL'));
      expect(p.cursorStillHandoffPt, contains('CAPTION LOCK'));
      expect(p.cursorStillHandoffPt, contains('Uniforme fixo gera confiança'));
      expect(p.cursorStillHandoffPt, contains('cena de teste'));
      expect(p.cursorStillHandoffPt.toLowerCase(), contains('cuidador'));
      expect(
        p.cursorStillHandoffPt.toLowerCase(),
        contains('não há ferramenta de imagem'),
      );
      // Pedido de still: sem nomear ferramenta/agente no texto colável.
      // Still request: do not name a tool/agent in the pasteable text.
      final stillLower = p.cursorStillHandoffPt.toLowerCase();
      expect(stillLower, isNot(contains('imagineart')));
      expect(stillLower, isNot(contains('neste chat cursor')));
      expect(stillLower, isNot(contains('chatgpt')));
      // AC Lino OFF: Gemini Apps exige @angelscare (estilo na Library).
      // AC Lino OFF: Gemini Apps requires @angelscare (style in the Library).
      expect(stillLower, contains('@angelscare'));
      expect(stillLower, isNot(contains('canva')));
      expect(stillLower, isNot(contains('dall')));
      final withLino = _post(mascot: true).cursorStillHandoffPt;
      expect(withLino, contains('LINO SIZE LOCK'));
      expect(withLino, contains('1.50'));
      expect(p.cursorHandoffPt, contains('gerar a arte final'));
      expect(p.cursorHandoffPt, contains('Legenda:'));
      expect(
        p.cursorHandoffPt.toLowerCase(),
        contains('não há ferramenta de imagem'),
      );
      expect(p.cursorHandoffPt.toLowerCase(), isNot(contains('chatgpt')));
    });
  });

  group('SocialPost flags restantes', () {
    test('wantsYoutube / canAttachCursorArt / canAnimateStillSimple', () {
      expect(
        _post(channels: [PostChannel.youtube]).wantsYoutube,
        isTrue,
      );
      expect(_post().wantsYoutube, isFalse);
      // Fluxo mínimo: sem still→motion no app e sem anexo Cursor legado.
      // Minimal flow: no in-app still→motion and no legacy Cursor attach.
      expect(
        _post(
          status: PostStatus.aguardandoArteCursor,
          artEngine: ArtEngine.cursor,
        ).canAttachCursorArt,
        isFalse,
      );
      expect(
        _post(
          status: PostStatus.revisaoStill,
          format: PostFormat.feed,
        ).canAnimateStillSimple,
        isFalse,
      );
    });

    test('fellBackFromImagineArtNoCredit / isPublishFailure', () {
      expect(
        _post(generationProvider: 'fallback_no_credits')
            .fellBackFromImagineArtNoCredit,
        isTrue,
      );
      expect(
        _post(engineFallbackNotePt: 'caiu para Cursor')
            .fellBackFromImagineArtNoCredit,
        isTrue,
      );
      expect(
        _post(
          status: PostStatus.erro,
          errorMessage: 'Meta Graph falhou',
        ).isPublishFailure,
        isTrue,
      );
      expect(
        _post(status: PostStatus.erro, errorMessage: 'outro').isPublishFailure,
        isFalse,
      );
    });

    test('enums fromId / tryParse / labelPt', () {
      expect(PostBrand.fromId('angels_care'), PostBrand.angelsCare);
      expect(PostFormat.fromId('reels'), PostFormat.reels);
      expect(PostOrigin.fromId('ia'), PostOrigin.ia);
      expect(PostStatus.fromId('revisao_still'), PostStatus.revisaoStill);
      expect(PostChannel.tryParse('yt'), PostChannel.youtube);
      expect(PostChannel.tryParse('thread'), PostChannel.threads);
      for (final s in PostStatus.values) {
        expect(s.labelPt, isNotEmpty);
      }
      expect(TextEngine.gemini.next, TextEngine.gemini);
      expect(ArtEngine.cursor.available, isTrue);
      expect(ArtEngine.cursor.helpPt, isNotEmpty);
    });
  });
}
