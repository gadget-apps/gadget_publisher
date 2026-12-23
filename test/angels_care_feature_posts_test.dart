import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/creative_director.dart';
import 'package:gadget_publisher/features/generation/domain/image_prompt_builder.dart';
import 'package:gadget_publisher/features/generation/domain/text_only_motion_prompt.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_feature_posts.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('AngelsCareFeaturePosts', () {
    test('tem 13 temas do app + 10 do site, ids e ganchos únicos, legenda fixa em todos', () {
      final themes = AngelsCareFeaturePosts.themes;
      expect(AngelsCareFeaturePosts.appThemes.length, 13);
      expect(AngelsCareFeaturePosts.siteThemes.length, 10);
      expect(themes.length, 23);
      expect(themes.map((t) => t.id).toSet().length, 23);
      expect(themes.map((t) => t.hookOnArt).toSet().length, 23);
      for (final t in themes) {
        expect(t.fixedCaption, isNotNull, reason: t.id);
        expect(t.fixedCaption!.contains('#AngelsCare'), isTrue, reason: t.id);
      }
    });

    test('não colide com as dicas atuais', () {
      final tipHooks =
          AngelsCareTipStrategy.themes.map((t) => t.hookOnArt).toSet();
      for (final t in AngelsCareFeaturePosts.themes) {
        expect(tipHooks.contains(t.hookOnArt), isFalse, reason: t.id);
      }
    });

    test('funções Premium da família levam a linha de Premium', () {
      const premium = [
        'ac_app_match',
        'ac_app_chat',
        'ac_app_agenda',
        'ac_app_remedio',
        'ac_app_avisos',
        'ac_app_ponto',
        'ac_app_sos',
        'ac_app_queda',
        'ac_app_zona',
        'ac_app_reembolso',
      ];
      for (final t in AngelsCareFeaturePosts.themes) {
        if (premium.contains(t.id)) {
          expect(
            t.fixedCaption!.contains(AngelsCareFeaturePosts.premiumFamilyLine),
            isTrue,
            reason: t.id,
          );
        }
      }
    });

    test('textos sem promessas que o app não confirma', () {
      for (final t in AngelsCareFeaturePosts.themes) {
        final c = t.fixedCaption!.toLowerCase();
        expect(c.contains('quem deu'), isFalse, reason: t.id);
        expect(c.contains('telefone, e-mail e endereço'), isFalse, reason: t.id);
        expect(c.contains('pixar'), isFalse, reason: t.id);
      }
    });

    test('1 post de funcionalidade a cada 3 posts da marca', () {
      final feature = AngelsCareFeaturePosts.themes.first.hookOnArt;
      const tip = 'Antes de cuidar, avise.';
      // Sem histórico: é a vez da funcionalidade.
      expect(AngelsCareFeaturePosts.isFeatureTurn(const []), isTrue);
      // Último foi funcionalidade: não.
      expect(AngelsCareFeaturePosts.isFeatureTurn([feature, tip]), isFalse);
      // Penúltimo foi funcionalidade: ainda não (só 1 dica depois).
      expect(AngelsCareFeaturePosts.isFeatureTurn([tip, feature]), isFalse);
      // Dois seguidos de dica: é a vez.
      expect(AngelsCareFeaturePosts.isFeatureTurn([tip, tip, feature]), isTrue);
    });

    test('legenda oficial sai pelo gancho exato; outro gancho não casa', () {
      final t = AngelsCareFeaturePosts.themes[3];
      expect(AngelsCareFeaturePosts.captionForHook(t.hookOnArt), t.fixedCaption);
      expect(AngelsCareFeaturePosts.captionForHook('Antes de cuidar, avise.'),
          isNull);
    });

    test('rótulo claro: funcionalidade com nome ou dica', () {
      expect(
        AngelsCareFeaturePosts.kindLabelPt(
          AngelsCareFeaturePosts.themes[0].hookOnArt,
        ),
        'FUNCIONALIDADE DO APP · Match',
      );
      expect(
        AngelsCareFeaturePosts.kindLabelPt('Antes de cuidar, avise.'),
        'DICA',
      );
      for (final t in AngelsCareFeaturePosts.themes) {
        expect(
          AngelsCareFeaturePosts.kindLabelPt(t.hookOnArt),
          startsWith(t.id.startsWith('ac_site_') ? 'FUNCIONALIDADE DO SITE · ' : 'FUNCIONALIDADE DO APP · '),
          reason: t.id,
        );
      }
    });

    test('prompt: post de funcionalidade aplica trava de aparelho sem mostrar tela; dica também proíbe tela', () {
      const director = CreativeDirector();
      const builder = ImagePromptBuilder();
      final tipHooks =
          AngelsCareTipStrategy.themes.map((t) => t.hookOnArt).toList();

      final feature = director.propose(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
        recentHooks: [tipHooks[0], tipHooks[1]],
      );
      final featurePrompt = builder
          .buildWithPlan(
            brand: PostBrand.angelsCare,
            format: PostFormat.feed,
            briefing: '',
            creativeBrief: feature.brief,
          )
          .prompt;
      expect(featurePrompt.contains('DEVICE LOCK'), isTrue);
      expect(featurePrompt.contains('ZERO VISIBLE SCREEN'), isTrue);
      expect(featurePrompt.contains('DEVICE SCREEN BAN LOCK'), isTrue);
      expect(featurePrompt.contains('FOOTER GRADIENT TRANSITION LOCK'), isTrue);
      expect(featurePrompt.contains(feature.brief.hookOnArt), isTrue);

      final tip = director.propose(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
        recentHooks: [AngelsCareFeaturePosts.themes.first.hookOnArt],
      );
      final tipPrompt = builder
          .buildWithPlan(
            brand: PostBrand.angelsCare,
            format: PostFormat.feed,
            briefing: '',
            creativeBrief: tip.brief,
          )
          .prompt;
      expect(tipPrompt.contains('DEVICE LOCK'), isFalse);
      expect(tipPrompt.contains('DEVICE SCREEN BAN LOCK'), isTrue);
      expect(tipPrompt.contains('FOOTER GRADIENT TRANSITION LOCK'), isTrue);
    });

    test('cena de funcionalidade: aparelho visto por trás/tampa sem mostrar tela', () {
      const director = CreativeDirector();
      final tipHooks =
          AngelsCareTipStrategy.themes.map((t) => t.hookOnArt).toList();
      for (var i = 0; i < 10; i++) {
        final p = director.propose(
          brand: PostBrand.angelsCare,
          format: PostFormat.feed,
          recentHooks: [tipHooks[0], tipHooks[1]],
        );
        expect(p.brief.scene, contains('PEÇA DE FUNCIONALIDADE DO'));
        expect(p.brief.scene, contains('TELA 100% OCULTA DA LENTE'));
        expect(p.brief.scene, contains('PROIBIDO virado de frente para a câmera'));
        expect(p.brief.scene.contains('POR CIMA DO OMBRO'), isFalse);
        expect(p.brief.scene.contains('casa/ação de cuidado densa'), isFalse);
        expect(p.brief.scene.contains('apresentação simples sobre organização'),
            isFalse);
      }
    });

    test('motion de funcionalidade: mundo AGC do app sem tela visível e rodapé gradual', () {
      final theme = AngelsCareFeaturePosts.appThemes.last;
      final prompt = TextOnlyMotionPrompt.motionDirectEn(
        brand: PostBrand.angelsCare,
        hook: theme.hookOnArt,
        support: theme.supportOnArt,
        durationSec: 15,
        sceneEn: 'scene',
        objectiveEn: 'obj',
      );
      expect(prompt, contains('APP-FEATURE POST'));
      expect(prompt, contains('NEVER turned toward the camera lens'));
      expect(prompt, contains('DEVICE SCREEN BAN LOCK'));
      expect(prompt, contains('FOOTER GRADIENT TRANSITION LOCK'));
      expect(prompt.contains('over-the-shoulder'), isFalse);
      expect(prompt.contains('Real caregiving moment with cast matching the tip'),
          isFalse);
    });

    test('tamanho do texto: padrão único 8–9% / 52–55% em todas as marcas', () {
      for (final brand in PostBrand.values) {
        final lock = TextOnlyMotionPrompt.tipStyleLockEn(
          brand: brand,
          hook: 'Gancho de teste.',
          support: 'Apoio de teste.',
        );
        expect(lock, contains('8–9%'), reason: brand.id);
        expect(lock, contains('52–55%'), reason: brand.id);
        expect(lock.contains('10–12%'), isFalse, reason: brand.id);
      }
    });

    test('diretor: padrão F, T, T com histórico e legenda fixa no brief', () {
      const director = CreativeDirector();
      final feature = AngelsCareFeaturePosts.themes.first.hookOnArt;
      final tipHooks =
          AngelsCareTipStrategy.themes.map((t) => t.hookOnArt).toList();
      final featureHooks =
          AngelsCareFeaturePosts.themes.map((t) => t.hookOnArt).toSet();

      // Depois de uma funcionalidade, vêm dicas.
      final afterFeature = director.propose(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
        recentHooks: [feature],
      );
      expect(tipHooks.contains(afterFeature.brief.hookOnArt), isTrue);

      // Duas dicas seguidas: vem funcionalidade, com legenda oficial.
      final afterTips = director.propose(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
        recentHooks: [tipHooks[0], tipHooks[1]],
      );
      expect(featureHooks.contains(afterTips.brief.hookOnArt), isTrue);
      expect(
        AngelsCareCaptionBank.pickAligned(brief: afterTips.brief),
        AngelsCareFeaturePosts.captionForHook(afterTips.brief.hookOnArt),
      );
    });

    test('site: legenda com chamada do site e Premium onde o app exige', () {
      const premiumSite = [
        'ac_site_agenda',
        'ac_site_chat',
        'ac_site_ponto',
        'ac_site_reembolso',
        'ac_site_mapa',
        'ac_site_seguranca',
      ];
      for (final t in AngelsCareFeaturePosts.siteThemes) {
        final c = t.fixedCaption!;
        expect(c, contains(AngelsCareFeaturePosts.siteCtaLine), reason: t.id);
        expect(
          c.contains(AngelsCareFeaturePosts.premiumFamilyLine),
          premiumSite.contains(t.id),
          reason: t.id,
        );
        // O site não tem SOS, detecção de queda nem registro de ponto do profissional.
        expect(c.toLowerCase().contains('botão de emergência'), isFalse,
            reason: t.id);
        expect(t.sceneContextEn, contains('LAPTOP'), reason: t.id);
      }
    });

    test('site: prompt still e motion usam notebook, não celular', () {
      final theme = AngelsCareFeaturePosts.siteThemes.first;
      expect(AngelsCareFeaturePosts.isSiteHook(theme.hookOnArt), isTrue);
      expect(
        AngelsCareFeaturePosts.isSiteHook(
          AngelsCareFeaturePosts.appThemes.first.hookOnArt,
        ),
        isFalse,
      );
      final motion = TextOnlyMotionPrompt.motionDirectEn(
        brand: PostBrand.angelsCare,
        hook: theme.hookOnArt,
        support: theme.supportOnArt,
        durationSec: 15,
        sceneEn: 'scene',
        objectiveEn: 'obj',
      );
      expect(motion, contains('SITE-FEATURE POST'));
      expect(motion, contains('SITE DEVICE LOCK'));
      expect(motion.contains('APP DEVICE LOCK'), isFalse);
    });

    test('nenhuma dica ou funcionalidade pede tela visível, tablet em pé ou corte reto no rodapé', () {
      final allThemes = [
        ...AngelsCareTipStrategy.themes,
        ...AngelsCareFeaturePosts.themes,
      ];
      for (final t in allThemes) {
        final s = t.sceneContextEn.toLowerCase();
        expect(s.contains('showing angel'), isFalse, reason: t.id);
        expect(s.contains('phone or tablet showing'), isFalse, reason: t.id);
        expect(s.contains('over-the-shoulder'), isFalse, reason: t.id);
      }
      for (final brand in PostBrand.values) {
        final lock = TextOnlyMotionPrompt.tipStyleLockEn(
          brand: brand,
          hook: 'Gancho.',
          support: 'Apoio.',
        );
        expect(lock, contains('FOOTER GRADIENT TRANSITION LOCK'), reason: brand.id);
        expect(lock.contains('solid cream/off-white LOWER tip BAND'), isFalse,
            reason: brand.id);
      }
    });

    test('personagens não falam: só se movimentam, com sinal de vida, nas 3 marcas', () {
      final allThemes = [
        ...AngelsCareTipStrategy.themes,
        ...AngelsCareFeaturePosts.themes,
      ];
      final speech = RegExp(r'\b(speaking|speaks|talking|announcing)\b');
      for (final t in allThemes) {
        expect(speech.hasMatch(t.sceneContextEn.toLowerCase()), isFalse, reason: t.id);
      }
      for (final brand in PostBrand.values) {
        final motion = TextOnlyMotionPrompt.motionDirectEn(
          brand: brand,
          hook: 'Gancho.',
          support: 'Apoio.',
          durationSec: 8,
        );
        expect(motion, contains('CHARACTERS NEVER SPEAK, THEY ONLY MOVE'), reason: brand.id);
        expect(motion, contains('NO lip-sync'), reason: brand.id);
        expect(motion, contains('PERFORMANCE LOCK'), reason: brand.id);
        expect(motion, contains('READ FIRST — LIVING PEOPLE'), reason: brand.id);
        expect(motion, contains('MOVE NATURALLY IN EVERY SECOND'), reason: brand.id);
        expect(motion, contains('NEVER A FROZEN PHOTO'), reason: brand.id);
        expect(motion, contains('POSING FOR A PHOTOGRAPH'), reason: brand.id);
        expect(motion, contains('AS NATURAL AS POSSIBLE'), reason: brand.id);
        expect(TextOnlyMotionPrompt.performanceLockPt, contains('POSANDO PARA UMA FOTO'));
        expect(motion, contains('only camera parallax'), reason: brand.id);
        expect(motion.contains('standing almost still is OK'), isFalse, reason: brand.id);
        // O aviso de pessoas vivas vem logo no início do pedido.
        // The living-people note comes right at the start of the request.
        expect(motion.indexOf('READ FIRST'), lessThan(600), reason: brand.id);
      }
      const post = 'ATUAÇÃO: personagens NÃO FALAM';
      expect(TextOnlyMotionPrompt.performanceLockPt, startsWith(post));
      expect(TextOnlyMotionPrompt.performanceLockPt, contains('sem lip-sync'));
    });

    test('site entra no rodízio: aparece como post de funcionalidade', () {
      const director = CreativeDirector();
      final tipHooks =
          AngelsCareTipStrategy.themes.map((t) => t.hookOnArt).toList();
      var sawSite = false;
      var sawApp = false;
      for (var i = 0; i < 60 && !(sawSite && sawApp); i++) {
        final p = director.propose(
          brand: PostBrand.angelsCare,
          format: PostFormat.feed,
          recentHooks: [tipHooks[0], tipHooks[1]],
        );
        if (AngelsCareFeaturePosts.isSiteHook(p.brief.hookOnArt)) {
          sawSite = true;
          expect(p.brief.scene, contains('PEÇA DE FUNCIONALIDADE DO SITE'));
        } else {
          sawApp = true;
        }
      }
      expect(sawSite, isTrue);
      expect(sawApp, isTrue);
    });
  });
}
