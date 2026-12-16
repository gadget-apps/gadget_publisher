import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/creative_director.dart';
import 'package:gadget_publisher/features/generation/domain/diaria_segura_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/gadget_apps_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/hook_rotation.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('HookRotation.pickIndex', () {
    const hooks = ['A.', 'B.', 'C.', 'D.'];

    test('nunca devolve gancho usado recentemente enquanto houver livre', () {
      for (var seed = 0; seed < 200; seed++) {
        final i = HookRotation.pickIndex(
          hooks: hooks,
          seed: seed,
          recentHooksNewestFirst: const ['a', 'B', ' c.'],
        );
        expect(i, 3); // só o D é inédito
      }
    });

    test('todos usados: devolve o usado há mais tempo', () {
      final i = HookRotation.pickIndex(
        hooks: hooks,
        seed: 7,
        recentHooksNewestFirst: const ['C.', 'A.', 'D.', 'B.'], // B é o mais antigo
      );
      expect(i, 1);
    });

    test('sem histórico: qualquer índice válido', () {
      final i = HookRotation.pickIndex(hooks: hooks, seed: 123);
      expect(i, inInclusiveRange(0, 3));
    });
  });

  group('CreativeDirector com histórico', () {
    const director = CreativeDirector();

    Set<String> hooksProposed(PostBrand brand, PostFormat format, List<String> recent, int n) {
      final out = <String>{};
      for (var s = 0; s < n; s++) {
        final p = director.propose(
          brand: brand,
          format: format,
          recentHooks: recent,
          random: math.Random(s),
        );
        out.add(p.brief.hookOnArt);
      }
      return out;
    }

    test('GAT não repete os ganchos recentes', () {
      final all = [for (final a in GadgetAppsCaptionBank.onArt) a.hook];
      final recent = all.take(20).toList(); // 4 livres
      final proposed = hooksProposed(PostBrand.gadgetApps, PostFormat.reels, recent, 60);
      expect(proposed.intersection(recent.toSet()), isEmpty);
      expect(proposed.length, greaterThan(1));
    });

    test('DS não repete os ganchos recentes', () {
      final all = [for (final a in DiariaSeguraCaptionBank.onArt) a.hook];
      final recent = all.take(20).toList();
      final proposed = hooksProposed(PostBrand.diariaSegura, PostFormat.reels, recent, 60);
      expect(proposed.intersection(recent.toSet()), isEmpty);
    });

    test('AGC não repete as dicas recentes', () {
      final all = [for (final t in AngelsCareTipStrategy.themes) t.hookOnArt];
      final recent = all.take(all.length - 3).toList();
      final proposed = hooksProposed(PostBrand.angelsCare, PostFormat.reels, recent, 60);
      expect(proposed.intersection(recent.toSet()), isEmpty);
    });

    test('rodízio completo: 24 posts seguidos de GAT sem repetir gancho', () {
      final recent = <String>[];
      final seen = <String>{};
      for (var s = 0; s < GadgetAppsCaptionBank.onArt.length; s++) {
        final p = director.propose(
          brand: PostBrand.gadgetApps,
          format: PostFormat.reels,
          recentHooks: List.of(recent),
          random: math.Random(s * 17),
        );
        final h = p.brief.hookOnArt;
        expect(seen.add(h), isTrue, reason: 'repetiu "$h" no post ${s + 1}');
        recent.insert(0, h);
      }
    });
  });
}
