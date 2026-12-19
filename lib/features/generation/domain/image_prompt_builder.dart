import '../../queue/domain/angels_care_feature_posts.dart';
import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';
import '../../queue/domain/spoken_narration.dart';
import 'brand_golden_rule.dart';
import 'brand_visual_profile.dart';
import 'brand_voice_profile.dart';
import 'caption_lock.dart';
import 'imagineart_catalog.dart';
import 'imagineart_router.dart';
import 'motion_lecture_strategy.dart';
import 'text_only_motion_prompt.dart';

/// Pacote texto + plano + brief já normalizado pelo motor.
/// Text pack + plan + brief already normalized by the engine.
class PromptBuildResult {
  const PromptBuildResult({
    required this.prompt,
    required this.plan,
    required this.brief,
    this.motionPrompt = '',
  });

  /// Prompt técnico EN do still — contrato para ImagineArt/Cursor.
  /// Technical EN still prompt — contract for ImagineArt/Cursor.
  final String prompt;

  /// Prompt I2V/Veo: animação só tipografia (laranja/marrom + coreografia).
  /// I2V/Veo prompt: typography-only animation (orange/brown + choreography).
  final String motionPrompt;
  final ImagineArtPlan plan;
  final CreativeBrief brief;
}

/// Monta prompt técnico EN (kit + brief) — um contrato para todos os motores.
/// Builds technical EN prompt (kit + brief) — one contract for every engine.
class ImagePromptBuilder {
  const ImagePromptBuilder({
    this.router = const ImagineArtRouter(),
  });

  final ImagineArtRouter router;

  /// Normaliza brief, decide pipeline e monta o prompt (EN para a API).
  /// Normalizes brief, decides pipeline and builds the prompt (EN for the API).
  ///
  /// [captionLock] = gancho da legenda (curto) — o still deve ilustrá-lo.
  /// [captionLock] = caption hook (short) — the still must illustrate it.
  PromptBuildResult buildWithPlan({
    required PostBrand brand,
    required PostFormat format,
    required String briefing,
    required CreativeBrief creativeBrief,
    String? captionLock,
  }) {
    final decision = router.decideAndNormalize(
      brand: brand,
      format: format,
      creativeBrief: creativeBrief,
    );
    final brief = decision.brief;
    final plan = decision.plan;

    // Bloqueios do motor impedem prompt “bonito” que queima crédito.
    // Engine blockers prevent a pretty prompt that burns credit.
    if (plan.blockersPt.isNotEmpty) {
      throw ArgumentError(
        'Decisão ainda não está segura para ImagineArt:\n'
        '${plan.blockersPt.map((e) => '• $e').join('\n')}',
      );
    }

    final profile = BrandVisualProfile.forBrand(brand);
    final aspect =
        format == PostFormat.feed ? '1:1 (1080x1080)' : '9:16 (1080x1920)';
    // Margem segura: Stories tem chrome IG (topo/base) que corta mais que Reels.
    // Safe margin: Stories has IG chrome (top/bottom) that crops more than Reels.
    final safeZone = format == PostFormat.stories
        ? 'STORIES UI SAFE ZONE (HARD FAIL — IG chrome crops more than Reels): '
            'keep ALL PT-BR tip text, logo and key faces inside the MIDDLE band '
            '(≈15%–78% of frame height; ≥12% clear top, ≥20% clear bottom, '
            '≈8% left/right). FORBIDDEN: tip/logo flush to top or bottom; '
            'same tight framing as Reels without extra vertical margin; '
            '1:1 Feed canvas (would be cropped on Stories).'
        : 'SAFE ZONE: keep all PT-BR tip text, logo and key faces inside the '
            'central 84% of the frame (≈8% clear margin on every edge). '
            'Never place overlay text flush to the crop edge.';
    final durationSec = brief.videoDuration.seconds;
    final simple = brief.motionStyle == MotionStyle.simpleFromStill &&
        brief.pieceKind == PieceKind.motionVideo;
    final pieceLine = brief.pieceKind == PieceKind.staticImage
        ? 'STATIC PIECE (single final frame for Feed/static Stories). No video frames.'
        : simple
            ? 'EXTERNAL MOTION VIDEO (${durationSec}s) — generate COMPLETE silent MP4 '
                '(no separate still). Animate ONLY tip typography: phrase1 enters → '
                'phrase2 replaces it → both hold ("fecha"), centered, brand colors '
                '(${TextOnlyMotionPrompt.phrase1LabelEn(brand)} '
                '${TextOnlyMotionPrompt.phrase1Hex(brand)} / '
                '${TextOnlyMotionPrompt.phrase2LabelEn(brand)} '
                '${TextOnlyMotionPrompt.phrase2Hex(brand)}). '
                'Scene/logo/people stay stable.'
            : 'SIMPLE LECTURE-FORMAT MOTION/VIDEO (${durationSec}s): brand-led presentation '
                '(logo, palette, tip typography, mascot if ON) sharp in the foreground; '
                'optional contextual real background motion stays blurred/secondary. '
                'On-image PT-BR tip/hook text and logo stay identical, sharp and '
                'readable from the FIRST frame through the LAST frame of the full clip — '
                'never fade, rewrite, morph, crop out or erase text mid-motion. '
                'Still describe the key visual frame.';

    final spoken = SpokenNarration.ensureSigned(brief.narrationScript, brand);
    final lectureLock = !simple &&
            brief.pieceKind == PieceKind.motionVideo &&
            brief.audioPlan.needsNarration
        ? MotionLectureStrategy.promptLockEn(
            mascotOn: brief.useAnjelino,
            narrationOrTip: spoken.isNotEmpty ? spoken : brief.hookOnArt,
          )
        : '';

    final audioLines = <String>[];
    final motionNeedsVoice = brief.pieceKind == PieceKind.motionVideo &&
        !simple &&
        spoken.trim().length >= 12;
    if (simple) {
      // Motion externo: tipografia + tema oficial no kit.
      // External motion: typography + official theme bed in the kit.
      audioLines.add(
        'AUDIO: official Gadget Apps Posts Theme bed only '
        '(gadget_apps_posts_theme.wav from motion kit).',
      );
    } else {
      switch (brief.audioPlan) {
        case AudioPlan.none:
          audioLines.add(
            motionNeedsVoice
                ? 'AUDIO: off-camera Brazilian Portuguese NARRATOR. Script: "$spoken".'
                : 'AUDIO: none (silent piece).',
          );
        case AudioPlan.musicOnly:
          audioLines.add(
            motionNeedsVoice
                ? 'AUDIO: soft bed (${brief.musicMood.trim()}) + off-camera Brazilian Portuguese NARRATOR '
                    '(keep exact wording): "$spoken".'
                : 'AUDIO: background music — mood: ${brief.musicMood.trim()}. No narration. '
                    '(Track is post-production; the art should “breathe” as if music were present.)',
          );
        case AudioPlan.narrationOnly:
          audioLines.add(
            'AUDIO: off-camera Brazilian Portuguese NARRATOR only. Script (keep exact wording): '
            '"$spoken". No music. '
            'Actors on screen stay silent (no lip-sync). '
            'Leave clean visual space for reading + voice.',
          );
        case AudioPlan.musicAndNarration:
          audioLines.add(
            'AUDIO: soft bed (${brief.musicMood.trim()}) + off-camera Brazilian Portuguese NARRATOR '
            '(keep exact wording): "$spoken". '
            'Music under the voice; actors on screen stay silent (no lip-sync); no visual clutter.',
          );
      }
      if (brief.audioPlan.needsNarration || motionNeedsVoice) {
        audioLines.add(
          BrandVoiceProfile.imagineArtTtsCommandEn(
            brand: brand,
            voiceCast: brief.voiceCast,
            officialMascotOn: brief.useAnjelino,
            narrationScript: spoken,
          ),
        );
      }
    }

    final hook = brief.hookOnArt.trim();
    final support = brief.supportOnArt.trim();
    // Post de funcionalidade do app AC: o celular/tablet mostra o app (exceção às travas de "tela").
    // AC app-feature post: the phone/tablet shows the app (exception to the "screen" bans).
    final appFeature = brand == PostBrand.angelsCare &&
        AngelsCareFeaturePosts.byHook(hook) != null;
    const appScreenExceptionEn =
        'APP SCREEN EXCEPTION (APP-FEATURE POST — overrides any earlier ban on screens/UI '
        'mockups for THIS piece only): the phone/tablet in the scene MAY show the Angel\'s Care '
        'app as a SIMPLE, clean UI drawn only with shapes, icons, colored status dots, cards, '
        'a map circle or chat bubbles, exactly as described in the scene context. '
        'No readable small text, no invented screens, no other app brands, no code/metrics. '
        'The tip is still the overlay type — never written on the screen or on other props.';
    // AC (e peças com gancho): tipografia da dica é obrigatória — cena sem texto = falha.
    // AC (and hooked pieces): tip typography is mandatory — scene without text = fail.
    final tipTypographyLock = hook.isEmpty
        ? ''
        : '''
${brand == PostBrand.angelsCare ? "ANGEL'S CARE TIP TYPOGRAPHY LOCK (NON-NEGOTIABLE — HARD FAIL):" : 'ON-IMAGE COPY LOCK (NON-NEGOTIABLE — HARD FAIL):'}
${TextOnlyMotionPrompt.stillTypographyLockEn(brand: brand, hook: hook, support: support)}
HARD FAIL if: lifestyle scene only with NO readable tip; tip missing/cropped/blurry; tip replaced by a vague slogan; tip only as tiny scribble on a notepad/phone/prop; fake handwriting, lorem ipsum, or illegible marks pretending to be the tip; white caption boxes behind tip text.
${appFeature ? appScreenExceptionEn : 'Props (notebook, phone, clipboard) stay blank/closed — they do NOT carry the tip. The tip is overlay type, not writing on objects.'}
${brand == PostBrand.angelsCare ? '''TIP SCENE CONTEXT LOCK (NON-NEGOTIABLE):
People (and Lino if ON) must be ACTING this tip — visible cause/effect matching the objective — not a random brand portrait.
OBJECTIVE CONTEXT: ${brief.objective.trim()}
If Lino is ON: Lino joins the SAME tip action with a matching helpful gesture; still no tip text on his props.
${BrandGoldenRule.linoSizeLockEn}
HARD FAIL: smiling group with no tip action / generic living-room pose unrelated to the tip.''' : ''}
'''.trim();

    final textOnArt = StringBuffer()
      ..writeln(
        'ON-IMAGE TEXT (must remain Brazilian Portuguese exactly as quoted; clear hierarchy):',
      )
      ..writeln(
        '1. Hook (large, ${TextOnlyMotionPrompt.phrase1LabelEn(brand)} '
        '${TextOnlyMotionPrompt.phrase1Hex(brand)}, '
        'centered — REQUIRED): "$hook"',
      );
    if (support.isNotEmpty) {
      textOnArt.writeln(
        '2. Support (medium, ${TextOnlyMotionPrompt.phrase2LabelEn(brand)} '
        '${TextOnlyMotionPrompt.phrase2Hex(brand)}, '
        'same centered stack): "$support"',
      );
    }
    textOnArt.writeln(
      'Clean sans-serif overlay; high contrast; NEVER white box/plate behind letters; '
      'never hand-written on props; no illegible text, generic watermarks, or lorem ipsum. '
      '${BrandGoldenRule.plainLanguageStillLockEn}',
    );
    if (simple) {
      textOnArt.writeln(
        'NOTE: deliver a COMPLETE motion video with the tipography choreography '
        '(1 → 2 → both). Do NOT produce a separate still first.',
      );
    }

    final avoid = brief.avoidNotes.trim().isEmpty
        ? 'Follow only the brand-kit prohibitions above.'
        : brief.avoidNotes.trim();

    final extraBriefing = briefing.trim().isEmpty
        ? '(no extra free-form briefing)'
        : briefing.trim();

    final audienceEn = _audienceEn(brief.audience);
    final negatives = BrandGoldenRule.negativesEn(
      brand: brand,
      mascotOn: brief.useAnjelino,
    );

    // Só o gancho ilustrável — nunca a legenda social inteira no prompt técnico.
    // Illustration hook only — never the full social caption in the technical prompt.
    final caption = CaptionLock.illustrationFromCaption(captionLock);
    final captionBlock = caption.isEmpty
        ? 'CAPTION LOCK: (none yet — follow brief only).'
        : 'CAPTION LOCK (NON-NEGOTIABLE — still must illustrate THIS caption):\n'
            '"$caption"\n'
            'LANGUAGE SPLIT: the quoted line above is a SHORT Brazilian Portuguese '
            'hook only (not the full social post). '
            'All scene/camera/lighting instructions below stay English only — '
            'never paste Portuguese caption prose into the English scene block. '
            'The frame must make this hook true/visible. '
            'Do not invent a second story that ignores the caption.';

    // Contrato único (todos os motores): prefácio curto → tarefa → pipeline →
    // identidade 1× → peça → direção → quotes → áudio → negativos só da marca.
    // Single contract (all engines): short preamble → task → pipeline →
    // identity 1× → piece → direction → quotes → audio → brand-only negatives.
    final prompt = '''
${BrandGoldenRule.promptPreambleEn(brand)}

LANGUAGE RULE: Instructions in English for every art engine (ImagineArt, Cursor, others).
Quoted on-image copy and narration stay in Brazilian Portuguese exactly — do not translate those quotes.

TASK: create social marketing creative for ${brand.label}, format ${format.label} ($aspect).
$safeZone
$pieceLine
${lectureLock.isEmpty ? '' : '\n$lectureLock\n'}
$captionBlock

${plan.toPromptBlockEn()}

${profile.toPromptBlock(brief: brief)}

AUDIENCE FOR THIS PIECE: $audienceEn.
PIECE OBJECTIVE: ${brief.objective.trim()}.
${tipTypographyLock.isEmpty ? '' : '\n$tipTypographyLock\n'}
SCENE / COMPOSITION (follow strictly — still obey tip typography lock above): ${brief.scene.trim()}.

${brief.sceneDirection.toPromptBlockEn()}

${textOnArt.toString().trim()}

${audioLines.join('\n')}
MOUTH LOCK: faces may gesture and move, but mouths stay CLOSED. No lip-sync, no talking, no Avatar Studio.
Talking avatar: NO (forbidden).

FREE-FORM BRIEFING: $extraBriefing

AVOID IN THIS PIECE: $avoid

NEGATIVES (${brand.label} only):
$negatives
'''.trim();

    final motionPrompt = simple && hook.isNotEmpty
        ? TextOnlyMotionPrompt.motionDirectEn(
            brand: brand,
            hook: hook,
            support: support,
            durationSec: durationSec,
            format: format,
            sceneEn: appFeature
                ? '${brief.scene.trim()} $appScreenExceptionEn'
                : brief.scene,
            objectiveEn: brief.objective,
          )
        : '';

    // Motion: prompt técnico = pedido DIRETO de MP4 para IA externa (sem still).
    // Motion: technical prompt = DIRECT MP4 request for external AI (no still).
    final effectivePrompt = (simple && motionPrompt.length >= 80)
        ? motionPrompt
        : prompt;

    return PromptBuildResult(
      prompt: effectivePrompt,
      motionPrompt: motionPrompt.isNotEmpty ? motionPrompt : effectivePrompt,
      plan: plan,
      brief: brief,
    );
  }

  String build({
    required PostBrand brand,
    required PostFormat format,
    required String briefing,
    required CreativeBrief creativeBrief,
    String? captionLock,
  }) =>
      buildWithPlan(
        brand: brand,
        format: format,
        briefing: briefing,
        creativeBrief: creativeBrief,
        captionLock: captionLock,
      ).prompt;

  String _audienceEn(PieceAudience audience) {
    switch (audience) {
      case PieceAudience.mixedCare:
        return 'Family + professional caregiver (Angel\'s Care)';
      case PieceAudience.family:
        return 'Family / hiring side';
      case PieceAudience.caregiver:
        return 'Professional caregiver';
      case PieceAudience.b2b:
        return 'B2B / companies (Gadget Apps)';
      case PieceAudience.diarista:
        return 'Domestic worker / diarista (DiáriaSegura)';
      case PieceAudience.general:
        return 'General brand audience';
    }
  }
}
