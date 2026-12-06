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

    test('GAT Feed varia mascote/peça/público entre sementes', () {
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

    test('DS ativo pode ligar mascote (~50%), como AC/GAT', () {
      var onCount = 0;
      for (var i = 0; i < 40; i++) {
        final p = const CreativeDirector().propose(
          brand: PostBrand.diariaSegura,
          format: PostFormat.feed,
          random: Random(i),
        );
        if (p.brief.useAnjelino) onCount++;
      }
      expect(onCount, greaterThan(0));
      expect(onCount, lessThan(40));
      expect(CreativeBrief.officialMascotAllowed(PostBrand.diariaSegura), isTrue);
    });
  });
}
