import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';
import 'brand_golden_rule.dart';
import 'brand_visual_profile.dart';
import 'imagineart_catalog.dart';
import 'imagineart_router.dart';

/// Pacote texto + plano + brief já normalizado pelo motor.
/// Text pack + plan + brief already normalized by the engine.
class PromptBuildResult {
  const PromptBuildResult({
    required this.prompt,
    required this.plan,
    required this.brief,
  });

  /// Prompt em inglês para a API ImagineArt.
  /// English prompt for the ImagineArt API.
  final String prompt;
  final ImagineArtPlan plan;
  final CreativeBrief brief;
}

/// Monta prompt ImagineArt em inglês a partir do kit + brief criativo.
/// Builds an English ImagineArt prompt from brand kit + creative brief.
class ImagePromptBuilder {
  const ImagePromptBuilder({
    this.router = const ImagineArtRouter(),
  });

  final ImagineArtRouter router;

  /// Normaliza brief, decide pipeline e monta o prompt (EN para a API).
  /// Normalizes brief, decides pipeline and builds the prompt (EN for the API).
  PromptBuildResult buildWithPlan({
    required PostBrand brand,
    required PostFormat format,
    required String briefing,
    required CreativeBrief creativeBrief,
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
    final pieceLine = brief.pieceKind == PieceKind.staticImage
        ? 'STATIC PIECE (single final frame for Feed/static Stories). No video frames.'
        : 'SHORT VERTICAL MOTION/VIDEO piece: compose for light movement '
            '(text fade, minimal sway). Still describe the key visual frame.';

    final audioLines = <String>[];
    switch (brief.audioPlan) {
      case AudioPlan.none:
        audioLines.add('AUDIO: none (silent piece).');
      case AudioPlan.musicOnly:
        audioLines.add(
          'AUDIO: background music — mood: ${brief.musicMood.trim()}. No narration. '
          '(Track is post-production; the art should “breathe” as if music were present.)',
        );
      case AudioPlan.narrationOnly:
        audioLines.add(
          'AUDIO: Brazilian Portuguese narration. Script (keep exact wording): '
          '"${brief.narrationScript.trim()}". No music. Leave clean visual space for reading + voice.',
        );
      case AudioPlan.musicAndNarration:
        audioLines.add(
          'AUDIO: background music (${brief.musicMood.trim()}) + Brazilian Portuguese narration '
          '(keep exact wording): "${brief.narrationScript.trim()}". '
          'Music under the voice; no visual clutter.',
        );
    }

    final textOnArt = StringBuffer()
      ..writeln(
        'ON-IMAGE TEXT (must remain Brazilian Portuguese exactly as quoted; clear hierarchy):',
      )
      ..writeln('1. Hook (large): "${brief.hookOnArt.trim()}"');
    if (brief.supportOnArt.trim().isNotEmpty) {
      textOnArt.writeln('2. Support (medium): "${brief.supportOnArt.trim()}"');
    }
    textOnArt.writeln(
      'Clean sans-serif typography; high contrast against the brand background; '
      'no illegible text, generic watermarks, or lorem ipsum.',
    );

    final avoid = brief.avoidNotes.trim().isEmpty
        ? 'Follow only the brand-kit prohibitions above.'
        : brief.avoidNotes.trim();

    final extraBriefing = briefing.trim().isEmpty
        ? '(no extra free-form briefing)'
        : briefing.trim();

    final audienceEn = _audienceEn(brief.audience);

    final prompt = '''
${BrandGoldenRule.promptPreambleEn(brand)}

LANGUAGE RULE: All instructions below are in English for the ImagineArt API. 
Quoted on-image copy and narration scripts stay in Brazilian Portuguese exactly as provided — do not translate those quotes.

TASK: create social marketing creative for ${brand.label}, format ${format.label} ($aspect).
$pieceLine

${plan.toPromptBlockEn()}

${profile.toPromptBlock(brief: brief)}

AUDIENCE FOR THIS PIECE: $audienceEn.
PIECE OBJECTIVE: ${brief.objective.trim()}.
SCENE / COMPOSITION (follow strictly): ${brief.scene.trim()}.

${brief.sceneDirection.toPromptBlockEn()}

${textOnArt.toString().trim()}
TYPOGRAPHY LOCK: speaker/presenter hierarchy; clean sans; high contrast without a heavy white card plate.
LOGO LOCK: official transparent logo cutout only — never place the logo on a white card, pill, badge plate, or solid backing.

${audioLines.join('\n')}
Talking avatar (Avatar Studio): ${brief.useTalkingAvatar ? 'YES (if official brand mascot is also active, prefer official mascot + voice-over — do not replace with a generic avatar)' : 'NO'}.

FREE-FORM BRIEFING: $extraBriefing

AVOID IN THIS PIECE: $avoid

QUALITY / DELIVERY:
- One composition, one focus; safe margin for the official logo.
- Colors strictly from the brand palette above.
- Fit for Instagram/Facebook; no elements from another ecosystem brand.
- Do not invent mascot, logo, or typography outside the kit.
- Follow the listed ImagineArt pipeline strictly (do not swap Create Image for Avatar without need).
- If Angel's Care Anjelino/Lino is active: official AC mascot (orange hoodie, golden wings); never redraw; no extra head halo; grounded in the environment with a purposeful contextual gesture/posture — never flying/floating or a random pasted pose.
- If Gadget Apps mascot is active: official floating white-silver humanoid with orange accents and rocket chest logo (Style Reference); never redraw; base orange ring only — no extra head halo.
- Humans: Brazilian/Latin American only; reject Korean/East-Asian “AI default” faces.
- Angel's Care caregiver lock: any character in the professional caregiver role MUST wear a caregiver uniform (never casual/home clothes for that role).
- Angel's Care cast count: entire scene at most 3 personas + LINO. Never a 4th human. Never background extras.
- Angel's Care age lock: care recipient (assistido) must appear 70+ years old.
- Angel's Care touch lock (HARD FAIL): ZERO contact family↔professional (no hand on back/shoulder/waist, no hug, no caress). Keep a visible gap between them. Touch/affection ONLY with the 70+ care recipient (family↔recipient and caregiver↔recipient OK). Caregiver must never put a hand on the family member.
- Text never covers faces or the main interaction; logo never covers text or mascot face.
- If the frame is tight: remove props first, never compress people.
'''.trim();

    return PromptBuildResult(prompt: prompt, plan: plan, brief: brief);
  }

  String build({
    required PostBrand brand,
    required PostFormat format,
    required String briefing,
    required CreativeBrief creativeBrief,
  }) =>
      buildWithPlan(
        brand: brand,
        format: format,
        briefing: briefing,
        creativeBrief: creativeBrief,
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
