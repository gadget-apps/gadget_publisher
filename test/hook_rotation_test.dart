import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/creative_director.dart';
import 'package:gadget_publisher/features/generation/domain/diaria_segura_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/gadget_apps_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/hook_rotation.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_feature_posts.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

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

    test('GAT avança em ordem fixa dos 5 pilares sem repetir contexto seguido', () {
      final recent = <String>[];
      GatPillar? prevPillar;
      for (var s = 0; s < 15; s++) {
        final p = director.propose(
          brand: PostBrand.gadgetApps,
          format: PostFormat.reels,
          recentHooks: List.of(recent),
          random: math.Random(100 + s * 13),
        );
        final pillar = GadgetAppsCaptionBank.pillarForHook(p.brief.hookOnArt);
        expect(pillar, isNotNull);
        if (prevPillar != null) {
          final expectedNext = GatPillar
              .values[(GatPillar.values.indexOf(prevPillar) + 1) %
                  GatPillar.values.length];
          expect(pillar, expectedNext, reason: 'post ${s + 1} fora da ordem');
        }
        prevPillar = pillar;
        recent.insert(0, p.brief.hookOnArt);
      }
    });

    test('DSG avança em ordem fixa dos 4 tópicos com cenas distintas', () {
      final recent = <String>[];
      final scenes = <String>{};
      DsgTopic? prevTopic;
      for (var s = 0; s < 16; s++) {
        final p = director.propose(
          brand: PostBrand.diariaSegura,
          format: PostFormat.reels,
          recentHooks: List.of(recent),
          random: math.Random(200 + s * 11),
        );
        final topic = DiariaSeguraCaptionBank.topicForHook(p.brief.hookOnArt);
        expect(topic, isNotNull);
        if (prevTopic != null) {
          final expectedNext = DsgTopic
              .values[(DsgTopic.values.indexOf(prevTopic) + 1) %
                  DsgTopic.values.length];
          expect(topic, expectedNext, reason: 'post DS ${s + 1} fora da ordem');
        }
        prevTopic = topic;
        scenes.add(p.brief.scene);
        recent.insert(0, p.brief.hookOnArt);
      }
      expect(scenes.length, 16);
    });

    test('AGC alterna contextos, evita colisão de cluster e alterna app ↔ site', () {
      final recent = <String>[];
      final featureSites = <bool>[];
      String? prevCluster;
      AngelsCareTipLens? prevTipLens;
      for (var s = 0; s < 12; s++) {
        final p = director.propose(
          brand: PostBrand.angelsCare,
          format: s.isEven ? PostFormat.reels : PostFormat.feed,
          recentHooks: List.of(recent),
          random: math.Random(300 + s * 19),
        );
        final hook = p.brief.hookOnArt;
        final cluster = AngelsCareFeaturePosts.conceptClusterForHook(hook);
        expect(cluster, isNotEmpty);
        if (prevCluster != null) {
          expect(
            cluster,
            isNot(prevCluster),
            reason: 'repetiu cluster "$cluster" no post AC ${s + 1}',
          );
        }
        final isFeat = AngelsCareFeaturePosts.byHook(hook) != null;
        if (isFeat) {
          featureSites.add(AngelsCareFeaturePosts.isSiteHook(hook));
        } else {
          final lens = AngelsCareTipStrategy.byHook(hook)?.lens;
          expect(lens, isNotNull);
          if (prevTipLens != null &&
              AngelsCareFeaturePosts.byHook(recent.first) == null) {
            expect(lens, isNot(prevTipLens));
          }
          prevTipLens = lens;
        }
        prevCluster = cluster;
        recent.insert(0, hook);
      }
      // 4 ciclos de 3 posts = 4 funcionalidades, alternando estritamente app e site.
      // 4 cycles of 3 posts = 4 features, strictly alternating app and site.
      expect(featureSites.length, 4);
      for (var i = 1; i < featureSites.length; i++) {
        expect(
          featureSites[i],
          isNot(featureSites[i - 1]),
          reason: 'não alternou app e site na funcionalidade ${i + 1}',
        );
      }
    });

    test('orderedRecentHooksForSlot prioriza mesma semana e cliques da sessão', () {
      SocialPost fakePost(String id, String hook, DateTime scheduled) {
        return SocialPost(
          id: id,
          brand: PostBrand.angelsCare,
          format: PostFormat.feed,
          channels: const [PostChannel.instagram],
          origin: PostOrigin.ia,
          status: PostStatus.aprovado,
          artEngine: ArtEngine.cursor,
          textEngine: TextEngine.gemini,
          briefing: '',
          caption: '',
          captionSuggested: '',
          captionEdited: false,
          mediaUrl: 'https://example.com/a.jpg',
          imagePrompt: '',
          imagineArtPlan: const ImagineArtPlan(
            steps: [],
            summaryPt: '',
            creditWarningPt: '',
          ),
          creativeBrief: CreativeBrief(
            pieceKind: PieceKind.staticImage,
            useAnjelino: false,
            audioPlan: AudioPlan.none,
            audience: PieceAudience.family,
            objective: 'obj',
            scene: 'scene',
            hookOnArt: hook,
          ),
          improvementCount: 0,
          createdByUid: 'u',
          createdByEmail: 'u@test.com',
          createdAt: DateTime(2026, 12, 22, 10),
          scheduleAt: scheduled,
        );
      }

      final posts = [
        // Criado depois para duas semanas à frente
        fakePost('future', 'Gancho futuro', DateTime(2027, 1, 14, 12)),
        // Já agendado na MESMA semana do slot alvo (28/12/2026)
        fakePost('same_week', 'Gancho mesma semana', DateTime(2026, 12, 29, 12)),
      ];

      final ordered = HookRotation.orderedRecentHooksForSlot(
        posts: posts,
        brand: PostBrand.angelsCare,
        gridDay: DateTime(2026, 12, 31),
        sessionHooksNewestFirst: const ['Gancho clicado agora'],
      );

      expect(
        ordered,
        equals([
          'Gancho clicado agora',
          'Gancho mesma semana',
          'Gancho futuro',
        ]),
      );
    });
  });
}
