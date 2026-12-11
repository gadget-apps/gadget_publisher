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

/// Pacote texto + plano + brief já normalizado pelo motor.
/// Text pack + plan + brief already normalized by the engine.
class PromptBuildResult {
  const PromptBuildResult({
    required this.prompt,
    required this.plan,
    required this.brief,
  });

  /// Prompt técnico EN — contrato único para ImagineArt, Cursor e demais motores.
  /// Technical EN prompt — single contract for ImagineArt, Cursor and other engines.
  final String prompt;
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
    // Margem segura: tipografia/logo longe das bordas (evita corte no motion).
    // Safe margin: typography/logo away from edges (avoids crop in motion).
    const safeZone =
        'SAFE ZONE: keep all PT-BR tip text, logo and key faces inside the '
        'central 84% of the frame (≈8% clear margin on every edge). '
        'Never place overlay text flush to the crop edge.';
    final durationSec = brief.videoDuration.seconds;
    final simple = brief.motionStyle == MotionStyle.simpleFromStill &&
        brief.pieceKind == PieceKind.motionVideo;
    final pieceLine = brief.pieceKind == PieceKind.staticImage
        ? 'STATIC PIECE (single final frame for Feed/static Stories). No video frames.'
        : simple
            ? 'SIMPLE STILL ANIMATION (${durationSec}s): animate the APPROVED still only. '
                'Subtle object motion (float, shimmer, pulse, light travel). '
                'FORBIDDEN: reframe, redesign, rewrite typography, move/fade/erase logo/text, '
                'change layout. On-image PT-BR text and logo must stay identical, sharp and '
                'readable from the FIRST frame through the LAST frame (full clip — no mid-video drop). '
                'Keep composition pixel-locked except basic object motion.'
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
    // Motion (incluindo animação simples do still) sempre leva narração no pipeline.
    // Motion (including simple still animation) always carries narration in the pipeline.
    final motionNeedsVoice = brief.pieceKind == PieceKind.motionVideo &&
        spoken.trim().length >= 12;
    if (simple) {
      if (motionNeedsVoice) {
        audioLines.add(
          'AUDIO: off-camera Brazilian Portuguese NARRATOR + short SFX bed '
          '(${durationSec}s). Script (keep exact wording): "$spoken". '
          'SFX mood: ${brief.musicMood.trim().isEmpty ? 'quick digital whoosh' : brief.musicMood.trim()}. '
          'Actors on screen stay silent (no lip-sync).',
        );
        audioLines.add(
          BrandVoiceProfile.imagineArtTtsCommandEn(
            brand: brand,
            voiceCast: brief.voiceCast,
            officialMascotOn: brief.useAnjelino,
            narrationScript: spoken,
          ),
        );
      } else {
        audioLines.add(
          'AUDIO: short SFX only (${durationSec}s) — mood: '
          '${brief.musicMood.trim().isEmpty ? 'quick digital chime / soft whoosh' : brief.musicMood.trim()}. '
          'No full music bed.',
        );
      }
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
    // AC (e peças com gancho): tipografia da dica é obrigatória — cena sem texto = falha.
    // AC (and hooked pieces): tip typography is mandatory — scene without text = fail.
    final tipTypographyLock = hook.isEmpty
        ? ''
        : '''
${brand == PostBrand.angelsCare ? "ANGEL'S CARE TIP TYPOGRAPHY LOCK (NON-NEGOTIABLE — HARD FAIL):" : 'ON-IMAGE COPY LOCK (NON-NEGOTIABLE — HARD FAIL):'}
The still MUST display this exact Brazilian Portuguese tip as LARGE, sharp, readable sans-serif overlay typography (top band / text zone — high contrast). Quote:
"$hook"
${support.isEmpty ? '' : 'Optional support line (smaller, same zone): "$support"'}
HARD FAIL if: lifestyle scene only with NO readable tip; tip missing/cropped/blurry; tip replaced by a vague slogan; tip only as tiny scribble on a notepad/phone/prop; fake handwriting, lorem ipsum, or illegible marks pretending to be the tip.
Props (notebook, phone, clipboard) stay blank/closed — they do NOT carry the tip. The tip is overlay type, not writing on objects.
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
      ..writeln('1. Hook (large overlay typography — REQUIRED): "$hook"');
    if (support.isNotEmpty) {
      textOnArt.writeln(
        '2. Support (medium overlay — same text zone): "$support"',
      );
    }
    textOnArt.writeln(
      'Clean sans-serif overlay; high contrast; never hand-written on props. '
      'no illegible text, generic watermarks, or lorem ipsum. '
      '${BrandGoldenRule.plainLanguageStillLockEn}',
    );
    if (brief.pieceKind == PieceKind.motionVideo) {
      textOnArt.writeln(
        'MOTION TEXT HOLD (NON-NEGOTIABLE — HARD FAIL): quoted on-image PT-BR copy '
        'above MUST remain fully visible and sharp for the ENTIRE video duration '
        '(first frame → last frame). HARD FAIL if tip/hook typography disappears, '
        'blinks out, is covered, rewritten, or missing in any segment of the clip.',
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
Talking avatar (Avatar Studio): ${brief.useTalkingAvatar ? 'YES (if official brand mascot is also active, prefer official mascot + voice-over — do not replace with a generic avatar)' : 'NO'}.

FREE-FORM BRIEFING: $extraBriefing

AVOID IN THIS PIECE: $avoid

NEGATIVES (${brand.label} only):
$negatives
'''.trim();

    return PromptBuildResult(prompt: prompt, plan: plan, brief: brief);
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
