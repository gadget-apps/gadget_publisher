import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';

void main() {
  group('AngelsCareCaptionBank pickers', () {
    test('lensFromAudience', () {
      expect(
        AngelsCareCaptionBank.lensFromAudience(PieceAudience.family),
        AngelsCareTipLens.family,
      );
      expect(
        AngelsCareCaptionBank.lensFromAudience(PieceAudience.caregiver),
        AngelsCareTipLens.caregiver,
      );
      expect(
        AngelsCareCaptionBank.lensFromAudience(PieceAudience.mixedCare),
        AngelsCareTipLens.both,
      );
    });

    test('tipIdToCaptionId resolve em entries', () {
      final ids = AngelsCareCaptionBank.entries.map((e) => e.id).toSet();
      for (final e in AngelsCareCaptionBank.tipIdToCaptionId.entries) {
        expect(ids.contains(e.value), isTrue, reason: '${e.key}→${e.value}');
      }
    });

    test('tryMatchLocked: uniforme → AC-P05', () {
      final brief = CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: false,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.caregiver,
        objective: 'Sinalizar método e segurança',
        scene: 'Interior acolhedor com cuidadora de scrub claro e logo',
        hookOnArt: 'Uniforme fixo gera confiança',
        supportOnArt: 'Mesmo scrub/polo — presença profissional.',
      );
      final locked = AngelsCareCaptionBank.tryMatchLocked(brief: brief);
      expect(locked, isNotNull);
      expect(locked!.toLowerCase(), contains('uniforme'));
    });

    test('tryMatchLocked: haystack vazio → null', () {
      final brief = CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: false,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.caregiver,
        objective: 'xxxxxxxxxxxx',
        scene: 'cena sem tip conhecido de uniforme nem plantao xxx',
        hookOnArt: 'zzz',
      );
      expect(AngelsCareCaptionBank.tryMatchLocked(brief: brief), isNull);
    });

    test('tryMatchLocked: excludeText igual → null (regen varia)', () {
      final brief = CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: false,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.family,
        objective: 'Prevenir quedas em casa',
        scene: 'Corredor com luz suave',
        hookOnArt: 'caminho livre até o banheiro à noite',
        supportOnArt: 'nenhum tapete solto no trajeto',
      );
      final locked = AngelsCareCaptionBank.tryMatchLocked(brief: brief);
      expect(locked, isNotNull);
      expect(
        AngelsCareCaptionBank.tryMatchLocked(
          brief: brief,
          excludeText: locked,
        ),
        isNull,
      );
    });

    test('tryMatchLocked: imagePrompt envenenado não troca tip do brief', () {
      final brief = CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: false,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.caregiver,
        objective: 'Uniforme gera confiança',
        scene: 'Cuidadora com scrub',
        hookOnArt: 'Uniforme fixo gera confiança',
        supportOnArt: 'Mesmo scrub/polo — presença profissional.',
      );
      final poisoned =
          'CAPTION LOCK:\n"Família: caminho livre até o banheiro à noite — '
          'nenhum tapete solto no trajeto."\n\nSCENE: caregiver scrub';
      final locked = AngelsCareCaptionBank.tryMatchLocked(
        brief: brief,
        imagePrompt: poisoned,
      );
      expect(locked, isNotNull);
      expect(locked!.toLowerCase(), contains('uniforme'));
      expect(locked.toLowerCase(), isNot(contains('tapete')));
    });

    test('pickAligned prefere tip do hook; pick seed estável', () {
      final brief = CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: false,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.caregiver,
        objective: 'Método no plantão',
        scene: 'Cuidadora com scrub claro no interior residencial',
        hookOnArt: 'Uniforme fixo gera confiança',
        supportOnArt: 'scrub',
      );
      final aligned = AngelsCareCaptionBank.pickAligned(brief: brief);
      expect(aligned.toLowerCase(), anyOf(contains('uniforme'), contains('scrub')));
      final a = AngelsCareCaptionBank.pick(
        seed: 7,
        audience: PieceAudience.caregiver,
      );
      final b = AngelsCareCaptionBank.pick(
        seed: 7,
        audience: PieceAudience.caregiver,
      );
      expect(a, b);
    });

    test('styleGuidePt proíbe meta filler', () {
      expect(AngelsCareCaptionBank.styleGuidePt, isNotEmpty);
      expect(
        AngelsCareCaptionBank.styleGuidePt.toLowerCase(),
        contains('proibido'),
      );
    });
  });

  group('AngelsCareTipStrategy', () {
    test('themes não vazios e ids únicos', () {
      expect(AngelsCareTipStrategy.themes, isNotEmpty);
      final ids = AngelsCareTipStrategy.themes.map((t) => t.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('lensForSlot cicla família → profissional → ponte', () {
      final lenses = [
        for (var i = 0; i < 3; i++)
          AngelsCareTipStrategy.lensForSlot(slotIndex: i, weekSalt: 0),
      ];
      expect(lenses.toSet().length, 3);
      expect(lenses, contains(AngelsCareTipLens.family));
      expect(lenses, contains(AngelsCareTipLens.caregiver));
      expect(lenses, contains(AngelsCareTipLens.both));
    });

    test('pick forceLens + seed', () {
      final a = AngelsCareTipStrategy.pick(
        forceLens: AngelsCareTipLens.family,
        seed: 3,
      );
      final b = AngelsCareTipStrategy.pick(
        forceLens: AngelsCareTipLens.family,
        seed: 3,
      );
      expect(a.id, b.id);
      expect(a.lens, AngelsCareTipLens.family);
      expect(AngelsCareTipStrategy.lensLabelPt(AngelsCareTipLens.both), isNotEmpty);
    });
  });
}
