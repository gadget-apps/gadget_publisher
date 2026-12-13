import '../../queue/domain/social_post.dart';
import 'posts_theme_audio.dart';

/// Animação só tipografia: frase1→frase2→ambas, centralizada; cores por marca.
/// Typography-only animation: phrase1→phrase2→both, centered; brand colors.
class TextOnlyMotionPrompt {
  const TextOnlyMotionPrompt._();

  /// Cor da frase 1 (gancho) por marca.
  /// Phrase 1 (hook) color by brand.
  static String phrase1Hex(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return '#E67E22'; // laranja AC
      case PostBrand.gadgetApps:
        return '#E67E22'; // primary GAT
      case PostBrand.diariaSegura:
        return '#1B6CA8'; // blue DS
    }
  }

  /// Cor da frase 2 (suporte) por marca.
  /// Phrase 2 (support) color by brand.
  static String phrase2Hex(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return '#7A3E1D'; // marrom AC
      case PostBrand.gadgetApps:
        return '#AA6523'; // copper GAT
      case PostBrand.diariaSegura:
        return '#1A334C'; // navy DS
    }
  }

  static String phrase1LabelEn(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return 'orange';
      case PostBrand.gadgetApps:
        return 'GAT primary orange';
      case PostBrand.diariaSegura:
        return 'DiáriaSegura blue';
    }
  }

  static String phrase2LabelEn(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return 'brown';
      case PostBrand.gadgetApps:
        return 'GAT copper';
      case PostBrand.diariaSegura:
        return 'DiáriaSegura navy';
    }
  }

  /// Tipografia no still = estado final (“fecha”), centralizado.
  /// Still typography = final hold (“fecha”), centered.
  static String stillTypographyLockEn({
    required PostBrand brand,
    required String hook,
    required String support,
  }) {
    final h = hook.trim();
    final s = support.trim();
    if (h.isEmpty) return '';
    final c1 = phrase1Hex(brand);
    final c2 = phrase2Hex(brand);
    final l1 = phrase1LabelEn(brand);
    final l2 = phrase2LabelEn(brand);
    final supportLine = s.isEmpty
        ? ''
        : 'Phrase 2 (support) exact PT-BR in $l2 $c2, '
            'directly under phrase 1, same centered stack: "$s".';
    return '''
TEXT-ONLY TIP LOCK (STILL — FINAL HOLD "fecha" — NON-NEGOTIABLE — ${brand.label}):
Centered, organized tip stack in the middle text band (safe margins).
Clean sans-serif. Brand colors ONLY ($l1 $c1 / $l2 $c2) — never borrow another brand palette.
Prefer a soft rounded cream/white pill behind the lower line when both are shown
(organized card), never a random opaque blotch covering faces/logo.
Phrase 1 (hook) exact PT-BR in $l1 $c1: "$h"
$supportLine
This still is the FINAL HOLD: both phrases visible together when support exists,
centered as one tidy block — end state of motion ("as duas no lugar da 2").
Props stay blank — tip is overlay type, never handwriting on objects.
'''.trim();
  }

  /// Prompt I2V/Veo: 1 entra → 2 no lugar da 1 → ambas no lugar da 2.
  /// I2V/Veo prompt: 1 enters → 2 replaces 1 → both where 2 was.
  static String motionFromStillEn({
    required PostBrand brand,
    required String hook,
    required String support,
    required int durationSec,
    String baseScenePrompt = '',
  }) {
    final h = hook.trim();
    final s = support.trim();
    final d = durationSec <= 0 ? 15 : durationSec;
    final t1 = (d / 3).toStringAsFixed(1);
    final t2 = ((2 * d) / 3).toStringAsFixed(1);
    final c1 = phrase1Hex(brand);
    final c2 = phrase2Hex(brand);
    final l1 = phrase1LabelEn(brand);
    final l2 = phrase2LabelEn(brand);

    final ctx = baseScenePrompt.trim();
    final ctxClip = ctx.isEmpty
        ? ''
        : '\nSTILL CONTEXT (identity only — do not re-stage):\n'
            '${ctx.length > 900 ? ctx.substring(0, 900) : ctx}';

    final audio = PostsThemeAudio.promptLockEn();

    if (s.isEmpty) {
      return '''
TEXT-ONLY MOTION FROM APPROVED STILL (${d}s) — EXTERNAL AI I2V/Veo — ${brand.label}:
Locked keyframe = approved still. People, props, logo, lighting, camera FROZEN.
Animate ONLY centered tip typography. No Ken Burns / pan / zoom / scene motion.
Brand colors ONLY: phrase 1 = $l1 $c1.

Phrase 1 ($l1 $c1), exact PT-BR: "$h"

CHOREOGRAPHY (centered, organized):
1) 0→~${t1}s: phrase 1 ENTERS centered.
2) ~${t1}s→${d}s HOLD ("fecha"): phrase 1 stays centered.

$audio
$ctxClip
'''.trim();
    }

    return '''
TEXT-ONLY MOTION FROM APPROVED STILL (${d}s) — EXTERNAL AI I2V/Veo — ${brand.label}:
Locked keyframe = approved still. People, props, logo, lighting, camera FROZEN.
Animate ONLY the tip typography. No Ken Burns, no pan/zoom, no body/face motion, no stickers.
Always CENTERED and organized (one tidy vertical stack in the middle text band).
Brand colors ONLY (never AC brown-on-GAT, never DS blue-on-GAT, etc.):
- Phrase 1 — $l1 $c1: "$h"
- Phrase 2 — $l2 $c2: "$s"

CHOREOGRAPHY (NON-NEGOTIABLE order):
1) Phrase 1 ENTERS centered (alone).
2) Phrase 2 ENTERS in the SAME place as phrase 1 (phrase 1 leaves; phrase 2 replaces it, centered).
3) BOTH ENTER together in the place where phrase 2 was (stacked, centered — final HOLD "fecha").
Rough timing: beat1 0→~${t1}s | beat2 ~${t1}s→~${t2}s | beat3+hold ~${t2}s→${d}s.

$audio

HARD FAIL: corner drift, messy layout, wrong brand colors, rewritten tip,
moving people/scene, or inventing music inside the AI clip (silent output only).
$ctxClip
'''.trim();
  }

  /// Aspecto EN obrigatório por formato do post (Feed 1:1 / Reels-Stories 9:16).
  /// Mandatory EN aspect by this post's format (Feed 1:1 / Reels-Stories 9:16).
  static String aspectLockEn(PostFormat format) {
    switch (format) {
      case PostFormat.feed:
        return '''
ASPECT RATIO — THIS POST IS FEED (NON-NEGOTIABLE):
Output canvas MUST be SQUARE 1:1 — exactly 1080×1080 pixels.
Match THIS post format: Feed → 1:1 only.
FORBIDDEN: 16:9 landscape, 9:16 portrait, YouTube/widescreen, letterbox/pillarbox bars,
or cropping a 16:9 render into a square after the fact.
Compose the FULL scene inside the square from frame 1 to the last frame.''';
      case PostFormat.reels:
        return '''
ASPECT RATIO — THIS POST IS REELS (NON-NEGOTIABLE):
Output canvas MUST be VERTICAL 9:16 — exactly 1080×1920 pixels.
Match THIS post format: Reels → 9:16 only.
FORBIDDEN: 16:9 landscape, 1:1 square, letterbox/pillarbox bars,
or cropping a landscape render into vertical after the fact.
Compose the FULL scene inside the 9:16 frame from frame 1 to the last frame.''';
      case PostFormat.stories:
        return '''
ASPECT RATIO — THIS POST IS STORIES (NON-NEGOTIABLE):
Output canvas MUST be VERTICAL 9:16 — exactly 1080×1920 pixels.
Match THIS post format: Stories → 9:16 only.
FORBIDDEN: 16:9 landscape, 1:1 square, letterbox/pillarbox bars,
or cropping a landscape render into vertical after the fact.
Compose the FULL scene inside the 9:16 frame from frame 1 to the last frame.''';
    }
  }

  /// Exige motor de vídeo nativo — proíbe montagem de PNG/slideshow.
  /// Requires native video engine — forbids PNG/slideshow compositing.
  static String nativeVideoEngineLockEn() {
    return '''
NATIVE GENERATIVE VIDEO ONLY (NON-NEGOTIABLE):
You MUST use a real text-to-video / image-to-video model that SYNTHESIZES every frame
(Veo, Kling, Runway Gen, Luma, Sora, Pika, or equivalent).
HARD FAIL if you only have image tools and try to "build an MP4" by stacking PNGs,
logo cutouts, mascot cutouts, ChatGPT/code montage, Canva slideshow, PowerPoint export,
ffmpeg Ken Burns on stills, or After-Effects-lite layering of static assets.
If your session cannot natively generate continuous video frames: STOP and say so —
do NOT deliver a collage MP4. A tiny low-bitrate "video" of frozen plates is REJECT.''';
  }

  /// Direção cinematográfica (evita cartaz amador / motion travado).
  /// Cinematic direction (avoids amateur poster / stuttering motion).
  static String cinematicLockEn({required int durationSec}) {
    final d = durationSec <= 0 ? 15 : durationSec;
    return '''
CINEMATIC PRODUCTION (NON-NEGOTIABLE — ${d}s premium social spot):
This must look like a finished brand commercial shot on a real CGI volume, NOT a
flat logo+mascot sticker on a bokeh wallpaper.
- World: build a RICH environment around the hero (tech stage, volumetric light shafts,
  grounded reflections, floating particles, depth fog) — never an empty dark void with
  only corner logo + centered mascot + tip text.
- Depth: clear foreground / mid / background separation; soft bokeh only in the deep BG.
- Light: motivated cinematic lighting (rim + soft key + gentle speculars) — never flat fill.
- Camera: ONE continuous, STABLE cinematic move for the WHOLE ${d}s
  (slow push-in OR gentle orbit OR subtle parallax dolly). Tripod-grade — no shake.
  Motion must be VISIBLE every second — no freeze-frames, no stutter between tip beats.
- Subject life: mascot/hero continuously breathes, hovers, and micro-reacts; materials
  catch light; the plate NEVER looks paused while text swaps.
- Typography: tip lines animate with premium ease-in/out ON the living plate; stay sharp
  and centered; never replace the whole frame with a new still.
FORBIDDEN amateur looks: PNG collage; slideshow tip swaps on a frozen plate; stuttering
holds; empty void with only logo+text+mascot; fake play-button poster; shaky zoompan;
messy white boxes; PowerPoint energy.''';
  }

  /// Motion direto (sem still): cena + tipografia animada no mesmo pedido.
  /// Direct motion (no still): scene + animated typography in one request.
  static String motionDirectEn({
    required PostBrand brand,
    required String hook,
    required String support,
    required int durationSec,
    PostFormat format = PostFormat.feed,
    String sceneEn = '',
    String objectiveEn = '',
  }) {
    final h = hook.trim();
    final s = support.trim();
    final d = durationSec <= 0 ? 15 : durationSec;
    final t1 = (d / 3).toStringAsFixed(1);
    final t2 = ((2 * d) / 3).toStringAsFixed(1);
    final c1 = phrase1Hex(brand);
    final c2 = phrase2Hex(brand);
    final l1 = phrase1LabelEn(brand);
    final l2 = phrase2LabelEn(brand);
    final scene = sceneEn.trim();
    final objective = objectiveEn.trim();
    final aspect = aspectLockEn(format);
    final engine = nativeVideoEngineLockEn();
    final cinematic = cinematicLockEn(durationSec: d);
    final formatAspectPt = format == PostFormat.feed
        ? 'Feed = 1:1 (1080×1080)'
        : '${format.label} = 9:16 (1080×1920)';

    final choreo = s.isEmpty
        ? '''
TIP CHOREOGRAPHY (centered, cinematic type):
1) Phrase 1 ENTERS with a short premium ease (fade/slide) centered alone.
2) HOLD ("fecha") until ${d}s while the cinematic plate KEEPS MOVING underneath
   (camera + hero never freeze).'''
        : '''
TIP CHOREOGRAPHY (NON-NEGOTIABLE — premium motion design):
1) Phrase 1 ENTERS centered (alone) with ease — $l1 $c1: "$h"
2) Phrase 2 REPLACES phrase 1 in the SAME place with ease — $l2 $c2: "$s"
3) BOTH ENTER together where phrase 2 was — HOLD "fecha".
Timing ~ ${t1}s / ${t2}s / ${d}s.
During EVERY beat the generative plate + camera KEEP MOVING — tip swaps must NOT
freeze or stutter the world underneath.''';

    final audio = PostsThemeAudio.promptLockEn();

    return '''
VIDEO ONLY — REJECT ANY STILL IMAGE OR PNG COLLAGE MP4.
If your tool offers "image" vs "video", choose native VIDEO generation.
A JPG/PNG/WebP, or an MP4 assembled from still cutouts, is a HARD FAIL.

TASK FOR EXTERNAL AI: GENERATE A COMPLETE CINEMATIC MOTION VIDEO FILE (.mp4)
with a NATIVE generative video engine (every frame synthesized — not composited).
Do NOT generate a still. Do NOT montage logo/mascot PNGs into a fake video.
Output MUST be a SILENT MP4 (${d}s) — zero audio track, no music, no SFX, no narration.
Do NOT invent background music. Theme music is added later by the Publisher (not by you).

POST FORMAT LOCK: this piece is ${brand.label} · ${format.label} → $formatAspectPt
$aspect

$engine

$cinematic

EXTERNAL NATIVE CINEMATIC MOTION (${d}s) — ${brand.label} — ${format.label}:
One-shot silent MP4 from a generative video model. Tip typography MUST MOVE
(phrase 1 → phrase 2 → both) ON a continuously living cinematic world.
Brand colors ONLY ($l1 $c1 / $l2 $c2). Tip centered/organized; never cover faces/logo
with opaque blotches.

${objective.isEmpty ? '' : 'OBJECTIVE: $objective\n'}
${scene.isEmpty ? '' : 'SCENE / COMPOSITION:\n$scene\n'}
Exact PT-BR tip lines (do not translate):
- Phrase 1 — $l1 $c1: "$h"
${s.isEmpty ? '' : '- Phrase 2 — $l2 $c2: "$s"'}

$choreo

$audio

HARD FAIL: still/JPG/PNG; PNG-collage / slideshow MP4; stuttering freeze between tips;
empty logo+mascot-on-bokeh void; wrong aspect for THIS post (Feed=1:1; Reels/Stories=9:16 —
never 16:9); any audio/music/SFX; numeric age on-screen; wrong brand palette; rewritten tip;
shaky zoompan; ChatGPT/code "I'll assemble the MP4 from two files" workflow.
'''.trim();
  }
}
