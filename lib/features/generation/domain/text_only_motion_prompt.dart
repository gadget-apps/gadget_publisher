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
Centered, organized tip stack in the middle/lower text band (safe margins).
LARGE phone-readable bold sans (tiny tip = HARD FAIL). Brand colors ONLY
($l1 $c1 / $l2 $c2) — phrase 1 and 2 MUST be clearly different hues; never black/gray.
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
TYPE SIZE: LARGE phone-readable bold tip (tiny captions = HARD FAIL).
Brand colors ONLY — phrase 1 and phrase 2 MUST differ (never AC brown-on-GAT, etc.):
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
Run on ANY free AI (ChatGPT free, Gemini free, Copilot, Claude free, Grok free, etc.).
No paid engine required. Deliver ONE silent .mp4 that passes every lock below.
Quality bar is NON-NEGOTIABLE on free tools — a childish sticker-poster is REJECT.''';
  }

  /// Ban do cartaz infantil (logo canto + mascote no vazio + tip).
  /// Kids-poster ban (corner logo + mascot on void + tip).
  static String kidPosterBanEn() {
    return '''
KIDS-POSTER BAN (INSTANT REJECT — #1 failure to avoid):
FORBIDDEN = dark/empty bokeh wallpaper + corner rocket/wordmark + centered floating
mascot/hero cutout + tip text. That kindergarten collage is NEVER OK for AGC, GAT, or DS.
Also FORBIDDEN: PowerPoint energy; Canva sticker stack; slideshow tip swaps on a frozen
plate; one PNG exported as "video"; stuttering freeze between tip beats.''';
  }

  /// Mundo mínimo obrigatório por marca (motion).
  /// Minimum required world per brand (motion).
  static String brandMotionWorldEn(PostBrand brand) {
    switch (brand) {
      case PostBrand.gadgetApps:
        return '''
GAT WORLD (REQUIRED — fill the frame):
Real tech delivery scene: Brazilian B2B workspace / war-room / product desk with
monitors, sketches, cables, warm practical light — OR a rich volumetric tech stage
with architecture, reflections, light shafts, and depth fog.
Hero (mascot OR rocket mark) lives INSIDE that world (guiding / interacting), not
pasted on empty wallpaper. Show METHOD as visual story (analysis → proposal → build →
ship) through environment and motion, not only as on-screen words.
Logo: small, tidy, safe margin — never the main subject.''';
      case PostBrand.angelsCare:
        return '''
AGC WORLD (REQUIRED — fill the frame):
Warm Brazilian home care scene (living room / soft residential room, window daylight,
cream/orange palette). Real caregiving moment with cast matching the tip — people and
space fill the frame; tip overlays the living scene.
If Lino is ON he participates in the room (grounded, correct scale); if OFF keep
stylized 3D CGI home world. Logo small with safe margin — never the hero.''';
      case PostBrand.diariaSegura:
        return '''
DS WORLD (REQUIRED — fill the frame):
Brazilian home / soft neighborhood cleaning world in DiáriaSegura blue–gray.
Show a useful cleaning curiosity as a lived scene (room, tools, diarista action) —
not a mascot sticker on empty blue void. Logo small with safe margin.''';
    }
  }

  /// Cena concreta padrão se o brief não trouxe scene (anti-vazio).
  /// Concrete default scene when the brief has no scene (anti-void).
  static String defaultSceneEn(PostBrand brand) {
    switch (brand) {
      case PostBrand.gadgetApps:
        return '''
Busy São Paulo-style product war-room at dusk: wide glass desk with dual monitors
showing wireframes and a kanban, printed proposals, sticky notes, laptop open,
copper-orange accent lamp, soft city bokeh ONLY through the window (not the whole
plate). Official GAT white-orange mascot (~45% frame height) stands at the desk edge
on his hover tray, pointing at the primary monitor as if reviewing delivery.
Small official rocket wordmark top-left with safe margin. Camera slow push-in along
the desk. Environment fills ≥70% of the square; tip sits in the lower third only.''';
      case PostBrand.angelsCare:
        return '''
Warm Brazilian living room, late afternoon window light, cream walls, soft sofa,
plant, wood side table. Caregiver in the brand scrub/polo and an 80+ care recipient
in an armchair share a calm moment looking together at a tablet showing a simple
routine board (app in the scene — not a paper wall chart). Stylized 3D CGI world if
Lino is off; if Lino is on he stands grounded at adult-shoulder height beside them.
Small Angel's Care wing+heart mark top-safe. Slow gentle camera push. Tip lower third.''';
      case PostBrand.diariaSegura:
        return '''
Bright Brazilian apartment kitchen/living threshold in blue–gray illustration world:
diarista in practical clothes wiping a counter, bucket and cloth visible, soft
neighborhood houses through the window. Useful cleaning action is the hero of the
frame. Small DiáriaSegura wordmark with safe margin. Slow parallax dolly. Tip lower
third only — never a mascot sticker on empty blue void.''';
    }
  }

  /// Direção cinematográfica (anti-cartaz infantil / motion travado).
  /// Cinematic direction (anti kids-poster / stuttering motion).
  static String cinematicLockEn({required int durationSec}) {
    final d = durationSec <= 0 ? 15 : durationSec;
    return '''
CINEMATIC BAR (${d}s — adult brand commercial, not a child craft project):
- Frame density: ≥70% of the frame is ENVIRONMENT + action; tip ≤ ~25% height.
- Depth: clear FG / mid / BG; volumetric light; grounded shadows/reflections.
- Camera: ONE continuous stable move for the WHOLE ${d}s (slow push-in OR gentle
  orbit OR parallax dolly). Motion visible every second — never freeze the world
  while tip text changes.
- Subject life: continuous micro-motion (breath, hover, gesture, light play).
- Type: LARGE phone-readable tip (bold sans, ~6–8% of frame width per line height),
  premium ease-in/out, sharp, centered; phrase 1 and phrase 2 MUST use DIFFERENT
  brand colors (never same hue, never black/gray body text); never cover faces.
FORBIDDEN: empty void; corner-logo+hero sticker; shaky zoompan; messy white boxes;
fake play-button poster; tiny unreadable tip; tip that replaces the whole frame.''';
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
    final kidBan = kidPosterBanEn();
    final world = brandMotionWorldEn(brand);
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
    final sceneResolved = scene.isEmpty ? defaultSceneEn(brand) : scene;
    final sceneBlock = 'SCENE / COMPOSITION (NON-NEGOTIABLE — shoot THIS):\n$sceneResolved\n';

    return '''
UNIVERSAL FREE-AI BRIEF — ONE silent cinematic .mp4 for ${brand.label}.
Adult brand commercial. NOT a kids sticker poster. NOT a still.

TASK: GENERATE A COMPLETE MOTION VIDEO FILE (.mp4).
Output MUST be a SILENT MP4 (${d}s) — zero audio track, no music, no SFX, no narration.
Do NOT invent background music. Theme music is added later by the Publisher (not by you).

POST FORMAT LOCK: ${brand.label} · ${format.label} → $formatAspectPt
$aspect

$freeAi

$kidBan

$world

$cinematic

EXTERNAL MOTION (${d}s) — ${brand.label} — ${format.label}:
Tip typography MUST MOVE (phrase 1 → phrase 2 → both) over a DENSE living world.
TYPE SIZE LOCK: tip MUST be LARGE and phone-readable (bold; each phrase roughly
6–8% of frame width in line height; stacked lines OK). Tiny captions = HARD FAIL.
COLORS LOCK: Phrase 1 = $l1 $c1 ONLY; Phrase 2 = $l2 $c2 ONLY — clearly different
from each other (never both orange, never black/gray). Tip centered/organized in
the lower text band; never cover faces/logo with opaque blotches.
Keep THIS brand only (no cross-brand palette/mascot).

${objective.isEmpty ? '' : 'OBJECTIVE: $objective\n'}
$sceneBlock
Exact PT-BR tip lines (do not translate):
- Phrase 1 — $l1 $c1: "$h"
${s.isEmpty ? '' : '- Phrase 2 — $l2 $c2: "$s"'}

$choreo

$audio

HARD FAIL: kids-poster (void+corner logo+hero sticker+tip); still/JPG/PNG only;
wrong aspect (Feed=1:1; Reels/Stories=9:16 — never 16:9); stuttering tip swaps;
any audio/music/SFX; numeric age on-screen; wrong brand palette/mascot; rewritten tip;
shaky zoompan; tiny unreadable tip; same color for phrase 1 and 2; tip taller than
~25% of frame; empty bokeh wallpaper.
'''.trim();
  }
}
