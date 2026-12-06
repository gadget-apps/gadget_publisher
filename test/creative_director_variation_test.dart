import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/creative_director.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('CreativeDirector auto variation', () {
    test('Reels sempre sai motion', () {
      final p = const CreativeDirector().propose(
        brand: PostBrand.gadgetApps,
        format: PostFormat.reels,
        random: Random(1),
      );
      expect(p.brief.pieceKind, PieceKind.motionVideo);
    });

    test('avulso GAT Feed varia entre sementes', () {
      final director = const CreativeDirector();
      final a = director.propose(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
        random: Random(1),
      );
      final b = director.propose(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
        random: Random(99),
      );
      final same = a.brief.pieceKind == b.brief.pieceKind &&
          a.brief.useAnjelino == b.brief.useAnjelino &&
          a.brief.audioPlan == b.brief.audioPlan &&
          a.brief.voiceCast == b.brief.voiceCast &&
          a.brief.audience == b.brief.audience &&
          a.brief.useTalkingAvatar == b.brief.useTalkingAvatar;
      expect(same, isFalse);
    });

    test('grade: mesmo slot → mesmo mix (uniforme estável)', () {
      final day = DateTime(2026, 12, 9); // qua GAT Feed 11:30
      final a = const CreativeDirector().propose(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
        gridDay: day,
        gridTime: '11:30',
      );
      final b = const CreativeDirector().propose(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
        gridDay: day,
        gridTime: '11:30',
      );
      expect(a.brief.audioPlan, b.brief.audioPlan);
      expect(a.brief.useTalkingAvatar, b.brief.useTalkingAvatar);
      expect(a.brief.useAnjelino, b.brief.useAnjelino);
      expect(a.brief.voiceCast, b.brief.voiceCast);
    });

    test('DS ativo pode ligar mascote no mix da semana', () {
      expect(CreativeBrief.officialMascotAllowed(PostBrand.diariaSegura), isTrue);
      final p = const CreativeDirector().propose(
        brand: PostBrand.diariaSegura,
        format: PostFormat.feed,
        gridDay: DateTime(2026, 12, 10), // qui DS Feed
        gridTime: '11:30',
      );
      // Só garante que a proposta monta; mascote depende do índice+sal.
      expect(p.brief.audience, isNotNull);
    });
  });
}
