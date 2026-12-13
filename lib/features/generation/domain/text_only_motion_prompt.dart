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

  /// Compatível com qualquer IA free — resultado = MP4, não motor pago.
  /// Works on any free AI — result = MP4, not a paid engine name.
  static String freeAiCompatibleLockEn() {
    return '''
ANY FREE AI WELCOME (tool-agnostic):
This brief must run on ANY free AI chat/image/video tool (ChatGPT free, Gemini free,
Copilot, Claude free, Grok free, Leonardo free tier, etc.).
Do NOT require a paid named engine (Veo/Kling/Runway/Sora). Use whatever video or
motion capability THIS free session actually has.
Deliver ONE silent .mp4 that matches the locks below.
If the free tool can generate video natively, prefer that.
If it can only animate/composite, still deliver continuous motion (no freeze, no
stutter tip swaps, no empty logo+mascot wallpaper). Never stop at a JPG/PNG still.''';
  }

  /// Direção cinematográfica (evita cartaz amador / motion travado).
  /// Cinematic direction (avoids amateur poster / stuttering motion).
  static String cinematicLockEn({required int durationSec}) {
    final d = durationSec <= 0 ? 15 : durationSec;
    return '''
CINEMATIC LOOK (goal for every free AI — ${d}s social spot):
Aim for a finished brand commercial feel, not a flat sticker on empty bokeh.
- World: rich environment around the hero (stage/atmosphere, light shafts, depth) —
  never only corner logo + centered mascot/hero + tip on a blank void.
- Depth: foreground / mid / background; soft bokeh only in the deep BG.
- Light: motivated cinematic lighting (rim + soft key) — avoid flat PowerPoint fill.
- Camera: ONE continuous, STABLE move for the WHOLE ${d}s
  (slow push-in OR gentle orbit OR subtle parallax). Smooth — no shake, no freeze.
  Motion visible every second; tip swaps must not stutter the plate.
- Subject life: hero/mascot/people keep micro-motion; plate never looks paused.
- Typography: premium ease-in/out on the living plate; sharp, centered, readable.
FORBIDDEN: frozen still exported as "video"; stuttering slideshow; empty void
logo+text only; fake play-button poster; shaky zoompan; messy white boxes.''';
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
    final freeAi = freeAiCompatibleLockEn();
    final cinematic = cinematicLockEn(durationSec: d);
    final formatAspectPt = format == PostFormat.feed
        ? 'Feed = 1:1 (1080×1080)'
        : '${format.label} = 9:16 (1080×1920)';

    final choreo = s.isEmpty
        ? '''
TIP CHOREOGRAPHY (centered, cinematic type):
1) Phrase 1 ENTERS with a short premium ease (fade/slide) centered alone.
2) HOLD ("fecha") until ${d}s while the plate KEEPS MOVING underneath
   (camera + hero never freeze).'''
        : '''
TIP CHOREOGRAPHY (NON-NEGOTIABLE — premium motion design):
1) Phrase 1 ENTERS centered (alone) with ease — $l1 $c1: "$h"
2) Phrase 2 REPLACES phrase 1 in the SAME place with ease — $l2 $c2: "$s"
3) BOTH ENTER together where phrase 2 was — HOLD "fecha".
Timing ~ ${t1}s / ${t2}s / ${d}s.
During EVERY beat the plate + camera KEEP MOVING — tip swaps must NOT
freeze or stutter the world underneath.''';

    final audio = PostsThemeAudio.promptLockEn();

    return '''
UNIVERSAL FREE-AI BRIEF — output ONE silent .mp4 (not a still).
Works on any free AI. Prefer video tools when the free session has them;
otherwise animate continuously to the same quality bar.
Do NOT stop at JPG/PNG/WebP.

TASK: GENERATE A COMPLETE MOTION VIDEO FILE (.mp4) for ${brand.label}.
Output MUST be a SILENT MP4 (${d}s) — zero audio track, no music, no SFX, no narration.
Do NOT invent background music. Theme music is added later by the Publisher (not by you).

POST FORMAT LOCK: this piece is ${brand.label} · ${format.label} → $formatAspectPt
$aspect

$freeAi

$cinematic

EXTERNAL MOTION (${d}s) — ${brand.label} — ${format.label} — brand kit colors only:
Tip typography MUST MOVE over time (phrase 1 → phrase 2 → both) on a living plate.
Brand colors ONLY ($l1 $c1 / $l2 $c2). Tip centered/organized; never cover faces/logo
with opaque blotches. Keep THIS brand identity (do not borrow another brand palette/mascot).

${objective.isEmpty ? '' : 'OBJECTIVE: $objective\n'}
${scene.isEmpty ? '' : 'SCENE / COMPOSITION:\n$scene\n'}
Exact PT-BR tip lines (do not translate):
- Phrase 1 — $l1 $c1: "$h"
${s.isEmpty ? '' : '- Phrase 2 — $l2 $c2: "$s"'}

$choreo

$audio

HARD FAIL: still/JPG/PNG only; wrong aspect for THIS post (Feed=1:1; Reels/Stories=9:16 —
never 16:9); stuttering freeze between tips; empty logo+hero void; any audio/music/SFX;
numeric age on-screen; wrong brand palette/mascot; rewritten tip; shaky zoompan.
'''.trim();
  }
}
