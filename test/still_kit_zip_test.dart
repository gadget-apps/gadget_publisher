import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/generation/domain/still_kit_zip.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  PostBrand brand = PostBrand.angelsCare,
  bool mascot = true,
  String id = 'kitZip1',
  PieceKind pieceKind = PieceKind.staticImage,
  PostFormat format = PostFormat.feed,
  PostStatus status = PostStatus.aguardandoStillCursor,
}) {
  return SocialPost(
    id: id,
    brand: brand,
    format: format,
    channels: const [PostChannel.instagram],
    status: status,
    origin: PostOrigin.ia,
    caption: 'Legenda do kit zip com corpo suficiente para o teste.',
    captionSuggested: 'Legenda do kit zip com corpo suficiente para o teste.',
    captionEdited: false,
    mediaUrl: null,
    briefing: 'Brief kit zip',
    creativeBrief: CreativeBrief(
      pieceKind: pieceKind,
      useAnjelino: mascot,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective: 'objetivo de teste suficientemente claro para o brief',
      scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
      hookOnArt: 'Hook do kit',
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
    createdAt: DateTime(2026, 3, 9),
  );
}

Future<ByteData> _fakeLoad(String assetPath) async {
  final payload = utf8.encode('asset:$assetPath');
  return ByteData.sublistView(Uint8List.fromList(payload));
}

void main() {
  group('stillKitAssetEntries', () {
    test('Angel\'s Care com mascote inclui Lino + cena', () {
      final entries = stillKitAssetEntries(
        brand: PostBrand.angelsCare,
        withMascot: true,
      );
      expect(entries.map((e) => e.zipName), containsAll([
        'logo.png',
        'icone.png',
        'lino_mascote.png',
        'cena_sala_residencial.jpg',
      ]));
    });

    test('Angel\'s Care sem mascote só logo/ícone', () {
      final entries = stillKitAssetEntries(
        brand: PostBrand.angelsCare,
        withMascot: false,
      );
      expect(entries.map((e) => e.zipName).toList(), ['logo.png', 'icone.png']);
    });

    test('Gadget Apps com mascote', () {
      final entries = stillKitAssetEntries(
        brand: PostBrand.gadgetApps,
        withMascot: true,
      );
      expect(entries.map((e) => e.zipName), contains('mascote_oficial.png'));
    });

    test('DiáriaSegura sem mascote no kit', () {
      final entries = stillKitAssetEntries(
        brand: PostBrand.diariaSegura,
        withMascot: true,
      );
      expect(entries.map((e) => e.zipName).toList(), ['logo.png', 'icone.png']);
    });
  });

  group('buildStillKitZipBytes', () {
    test('ZIP traz pedido e assets', () async {
      final post = _post();
      final bytes = await buildStillKitZipBytes(
        post: post,
        loadAsset: _fakeLoad,
      );
      expect(bytes.length, greaterThan(32));
      expect(stillKitZipFileName(post), 'kitZip1.zip');

      final archive = ZipDecoder().decodeBytes(bytes);
      final names = archive.map((f) => f.name).toSet();
      expect(names, containsAll([
        'pedido_still.txt',
        'legenda.txt',
        'logo.png',
        'lino_mascote.png',
      ]));
      expect(names, isNot(contains('LEIA-ME.txt')));
      expect(names.any((n) => n.contains('/')), isFalse);

      final pedido = archive.findFile('pedido_still.txt')!;
      final pedidoText = utf8.decode(pedido.content as List<int>);
      expect(pedidoText, contains(post.id));
      final legenda = archive.findFile('legenda.txt')!;
      final legendaText = utf8.decode(legenda.content as List<int>);
      expect(legendaText, contains('Legenda do kit zip'));
    });

    test('asset ausente não quebra o ZIP', () async {
      final post = _post(mascot: false);
      final bytes = await buildStillKitZipBytes(
        post: post,
        loadAsset: (path) async {
          if (path.contains('icone')) {
            throw StateError('missing');
          }
          return _fakeLoad(path);
        },
      );
      final archive = ZipDecoder().decodeBytes(bytes);
      final names = archive.map((f) => f.name).toSet();
      expect(names, contains('pedido_still.txt'));
      expect(names, contains('logo.png'));
      expect(names, isNot(contains('icone.png')));
    });
  });

  group('buildMotionKitZipBytes', () {
    test('ZIP motion traz pedido, refs e tema', () async {
      final post = SocialPost(
        id: 'kitMotion1',
        brand: PostBrand.angelsCare,
        format: PostFormat.reels,
        channels: const [PostChannel.instagram],
        status: PostStatus.revisaoPrompt,
        origin: PostOrigin.ia,
        caption: 'Legenda motion kit com corpo suficiente para o teste.',
        captionSuggested: 'Legenda motion kit com corpo suficiente para o teste.',
        captionEdited: false,
        mediaUrl: null,
        briefing: 'Brief motion kit',
        creativeBrief: CreativeBrief(
          pieceKind: PieceKind.motionVideo,
          useAnjelino: false,
          audioPlan: AudioPlan.none,
          audience: PieceAudience.caregiver,
          objective: 'objetivo de teste suficientemente claro para o brief',
          scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
          hookOnArt: 'Hook motion',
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
        createdAt: DateTime(2026, 3, 9),
      );
      final bytes = await buildMotionKitZipBytes(
        post: post,
        loadAsset: _fakeLoad,
      );
      final archive = ZipDecoder().decodeBytes(bytes);
      final names = archive.map((f) => f.name).toSet();
      expect(names, contains('pedido_motion.txt'));
      expect(names, contains('legenda.txt'));
      expect(names, contains('logo.png'));
      // AGC usa o tema próprio do Angel's Care (não o oficial GAT/DS).
      // AGC uses Angel's Care's own theme (not the GAT/DS official one).
      expect(names, contains('angels_care_theme.wav'));
      expect(names, isNot(contains('gadget_apps_posts_theme.wav')));
      expect(names.any((n) => n.contains('/')), isFalse);
      final pedido = archive.findFile('pedido_motion.txt')!;
      final pedidoText = utf8.decode(pedido.content as List<int>);
      expect(pedidoText, contains('angels_care_theme.wav'));
      expect(pedidoText, isNot(contains('gadget_apps_posts_theme.wav')));
      expect(pedidoText.toLowerCase(), contains('mudo'));
    });
  });

  // Kit real (assets do bundle, sem fake): cada marca grava o SEU tema no ZIP.
  // Real kit (bundle assets, no fake): each brand writes ITS OWN theme in the ZIP.
  group('buildMotionKitZipBytes tema por marca (assets reais)', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    SocialPost motionPost(PostBrand brand) => _post(
          brand: brand,
          mascot: false,
          id: 'kitTheme_${brand.name}',
          pieceKind: PieceKind.motionVideo,
          format: PostFormat.reels,
          status: PostStatus.revisaoPrompt,
        );

    Future<Map<String, List<int>>> kitWavs(PostBrand brand) async {
      final bytes = await buildMotionKitZipBytes(post: motionPost(brand));
      final archive = ZipDecoder().decodeBytes(bytes);
      return {
        for (final f in archive)
          if (f.name.endsWith('.wav')) f.name: f.content as List<int>,
      };
    }

    final agcSource = File('assets/brand_kits/angels_care/angels_care_theme.wav')
        .readAsBytesSync();
    final gatSource = File('assets/brand_kits/comum/gadget_apps_posts_theme.wav')
        .readAsBytesSync();

    test('as duas fontes são trilhas diferentes', () {
      expect(agcSource.length, isNot(gatSource.length));
    });

    test('AGC grava o tema do Angel\'s Care (byte a byte) e nenhum outro', () async {
      final wavs = await kitWavs(PostBrand.angelsCare);
      expect(wavs.keys.toList(), ['angels_care_theme.wav']);
      expect(wavs['angels_care_theme.wav'], orderedEquals(agcSource));
    });

    test('GAT grava o tema Gadget Apps (byte a byte) e nenhum outro', () async {
      final wavs = await kitWavs(PostBrand.gadgetApps);
      expect(wavs.keys.toList(), ['gadget_apps_posts_theme.wav']);
      expect(wavs['gadget_apps_posts_theme.wav'], orderedEquals(gatSource));
    });

    test('DS grava o mesmo tema do Angel\'s Care (byte a byte) e nenhum outro',
        () async {
      final wavs = await kitWavs(PostBrand.diariaSegura);
      expect(wavs.keys.toList(), ['angels_care_theme.wav']);
      expect(wavs['angels_care_theme.wav'], orderedEquals(agcSource));
    });

    test('asset do tema AGC está registrado no bundle', () async {
      final data = await rootBundle
          .load('assets/brand_kits/angels_care/angels_care_theme.wav');
      expect(data.lengthInBytes, agcSource.length);
    });
  });
}
