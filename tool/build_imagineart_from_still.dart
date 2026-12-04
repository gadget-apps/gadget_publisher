// ignore_for_file: avoid_print
import 'package:gadget_publisher/features/generation/domain/image_prompt_builder.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/scene_direction.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

/// Monta prompt ImagineArt (motores do Publisher) a partir do still aprovado GAT.
/// Builds ImagineArt prompt (Publisher engines) from the approved GAT still.
void main() {
  const brief = CreativeBrief(
    pieceKind: PieceKind.staticImage,
    useAnjelino: true,
    audioPlan: AudioPlan.none,
    audience: PieceAudience.b2b,
    objective:
        'Posicionar a Gadget Apps como parceira de método (análise → proposta → '
        'desenvolvimento → implantação), não de improviso.',
    scene:
        'Bright modern Brazilian B2B office. Photorealistic young Brazilian man '
        '(dark hair, beard, light grey shirt) on the left and photorealistic young '
        'Brazilian woman (dark hair in ponytail, white shirt) on the right, both '
        'focused on a high-tech interactive desk with floating UI cards / tablet. '
        'Between them, the official Gadget Apps mascot (Style Reference) floats as '
        'the visual hero above its disc base with orange energy ring, right arm '
        'gesturing as if explaining the method. Soft cinematic office light, '
        'neutral blurred background. Official Gadget Apps logo top-left. '
        'Preserve the approved still composition, cast, lighting and hierarchy.',
    hookOnArt: 'Método, não improviso.',
    supportOnArt: 'Análise, proposta, desenvolvimento e implantação.',
    avoidNotes:
        'Do not redesign the mascot. No Anjelino/Lino. No caregiving scenes. '
        'No East-Asian AI-default faces. No white logo plate. Do not invent '
        'extra humans or change the approved still layout.',
    sceneDirection: SceneDirection(
      cameraAngle: 'eye_level_medium',
      emotionPrimary: 'confident_clarity',
      primaryGesture: 'explaining_method',
      secondaryInteraction: 'collaborative_desk_work',
    ),
  );

  final result = const ImagePromptBuilder().buildWithPlan(
    brand: PostBrand.gadgetApps,
    format: PostFormat.feed,
    briefing:
        'APPROVED STILL LOCK: treat the attached approved still as the visual '
        'source of truth. ImagineArt must refine/finalize quality while keeping '
        'the same composition, characters, mascot pose, logo placement and '
        'Portuguese on-image text. Use Style Reference for the official mascot '
        'and the approved still as composition reference.',
    creativeBrief: brief,
  );

  print('===== IMAGINEART_PLAN =====');
  print(result.plan.summaryPt);
  print(result.plan.toolsLine);
  print(result.plan.creditWarningPt);
  for (final r in result.plan.rationalePt) {
    print('- $r');
  }
  print('===== IMAGINEART_PROMPT_EN =====');
  print(result.prompt);
}
