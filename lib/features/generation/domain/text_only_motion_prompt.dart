import '../../queue/domain/angels_care_feature_posts.dart';
import '../../queue/domain/social_post.dart';
import 'caption_quality.dart';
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
        return '#0077C8'; // azul profundo DS / DS deep blue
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
        return '#0A2E5C'; // azul noite DS / DS night blue
    }
  }

  static String phrase1LabelEn(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return 'orange';
      case PostBrand.gadgetApps:
        return 'GAT primary orange';
      case PostBrand.diariaSegura:
        return 'DiáriaSegura bright deep blue';
    }
  }

  static String phrase2LabelEn(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return 'brown';
      case PostBrand.gadgetApps:
        return 'GAT copper-brown';
      case PostBrand.diariaSegura:
        return 'DiáriaSegura night blue';
    }
  }

  /// Transição gradual obrigatória entre a cena e o rodapé onde entra o texto na arte.
  /// Mandatory gradual transition between the scene and the lower typography footer.
  static String footerTransitionLockEn(PostBrand brand) {
    final tint = switch (brand) {
      PostBrand.gadgetApps => 'warm cream / soft off-white',
      PostBrand.angelsCare => 'warm cream / soft peach-ivory',
      PostBrand.diariaSegura => 'soft ice-white / pale sky-mist',
    };
    return '''
FOOTER GRADIENT TRANSITION LOCK (NON-NEGOTIABLE — NEVER A HARD HORIZONTAL CUT):
Render the scene FULL-BLEED to the bottom edge (100% height — NEVER stop the image above a solid rectangle).
Over the lower ~28–32% of the frame, blend the scene into a $tint lower footer via a LONG, SMOOTH,
FEATHERED VERTICAL ALPHA GRADIENT (0% opacity at y ≈ 66% → soft mist at y ≈ 76% → clean base at y ≈ 88–100%).
HARD FAIL: straight horizontal razor-cut line between scene and footer; solid rectangular strip slicing props/legs; boxed banner.''';
  }

  /// Versão PT para handoffs coláveis na IA externa.
  /// PT version for pasteable external-AI handoffs.
  static const footerTransitionLockPt =
      'TRANSIÇÃO GRADUAL DO RODAPÉ (OBRIGATÓRIA — PROIBIDO CORTE RETO SECO): '
      'a imagem/cena vai até a base do quadro (full-bleed) e se funde suavemente ao '
      'rodapé inferior onde entram as frases/legendas por meio de um DEGRADÊ VERTICAL '
      'ESFUMADO E CONTÍNUO (100% transparente sobre a cena → névoa suave → base clara '
      'limpa na parte inferior). FALHA GRAVE: linha reta horizontal seca dividindo cena '
      'e rodapé ou retângulo chapado cortando objetos/pernas ao meio.';

  /// Proibição absoluta de mostrar tela frontal de celular/tablet/notebook para a câmera.
  /// Absolute ban on showing the front screen of a phone/tablet/laptop to the camera.
  static const deviceScreenBanLockEn = '''
DEVICE SCREEN BAN LOCK (NON-NEGOTIABLE — HARD FAIL / INSTANT REJECT):
NEVER show the front glass screen or UI of any smartphone, tablet, or laptop to the camera!
- Smartphone in hand: shoot from FRONT / 3/4-FRONT of the people so the camera sees ONLY THE MATTE REAR CASE / BACK COVER — front screen faces the person's eyes, 100% HIDDEN from the camera lens (ZERO visible screen pixels).
- Laptop on desk: shoot from across the desk showing ONLY THE OUTER BACK LID of the open laptop (screen 100% hidden from the camera lens).
- FORBIDDEN: tablet/iPad propped upright on a table stand; screen facing or angled toward the viewer; camera behind a shoulder looking at a display; ANY visible app UI, icons, colorful tiles, grids, cards, sliders, maps, or chat bubbles!''';

  /// Versão PT da proibição de mostrar tela de celular/tablet para a câmera.
  /// PT version of the phone/tablet screen ban.
  static const deviceScreenBanLockPt =
      'PROIBIDO MOSTRAR A TELA DO CELULAR / TABLET (FALHA GRAVE — REJEIÇÃO IMEDIATA): '
      'NUNCA mostre o vidro frontal nem a interface de celular ou tablet para a câmera. '
      'Quando houver celular em uso, enquadre as pessoas de frente ou 3/4 de frente mostrando '
      'APENAS A PARTE DE TRÁS (capinha/traseira lisa) do aparelho na mão — a tela fica virada '
      '100% para o rosto da pessoa e 100% OCULTA da lente. PROIBIDO: tablet/iPad apoiado em pé '
      'na mesa, câmera por cima do ombro mostrando tela, ícones/blocos coloridos/interface inventada.';

  /// Tamanho + cor das frases — SÓ nomes de cor (nunca hex no prompt).
  /// Phrase size + color — color NAMES only (never hex in the prompt).
  /// Padrão visual GAT (rodapé com transição gradual + P1 >> P2).
  /// GAT visual standard (gradual-fade footer + P1 >> P2).
  static String tipStyleLockEn({
    required PostBrand brand,
    required String hook,
    required String support,
  }) {
    final h = hook.trim();
    final s = support.trim();
    final l1 = phrase1LabelEn(brand);
    final l2 = phrase2LabelEn(brand);
    final footerGrad = footerTransitionLockEn(brand);
    // Hex NÃO entra no prompt: a IA free copia #E67E22 como tipografia.
    // Hex stays OUT of the prompt: free AI paints #E67E22 as tip text.
    if (brand == PostBrand.gadgetApps) {
      final p2 = s.isEmpty
          ? ''
          : '''
- Phrase 2 SIZE LOCK: copper-brown, bold, ~52–55% of phrase-1 letter height
  (subordinate but phone-readable — never tiny; never near phrase-1 size). Exact: "$s"
  Never same hue as phrase 1. Never black/gray/white fill for phrase 2.''';
      return '''
TIP TYPE LOCK (NON-NEGOTIABLE — Gadget Apps):
$footerGrad
SIZE LOCK (phone hero — non-negotiable):
- Phrase 1 letter height ≈ 8–9% of FULL frame height (large hero in the lower ~22–25% footer).
- Phrase 2 letter height ≈ 52–55% of phrase 1 (clearly smaller, still readable).
STACK: centered in the softly faded lower footer; phrase 1 on top; phrase 2 under on final hold.
Phrase 1 COLORS: two-tone like the approved models — first word(s) navy/ink,
last key word GAT primary orange. Exact: "$h"
$p2
PORTUGUESE COPY RULE: NEVER write the abbreviation "IA" or "IAs" — always write "Inteligência Artificial" in full.
VISIBLE WORDS ONLY — quoted PT-BR. No hex/#/RGB/color-name glyphs.
HARD FAIL: sharp horizontal cut line above the footer; solid rectangular cream block slicing props;
tiny tip; P1≈P2 size; same color both lines; outline-only floating type over busy scene; codes on screen.''';
    }
    // Padrão único de tamanho (igual ao da GAT) para todas as marcas:
    // frase 1 ≈ 8–9% da altura do quadro, frase 2 ≈ 52–55% da 1.
    // Single size standard (same as GAT) for every brand:
    // phrase 1 ≈ 8–9% of frame height, phrase 2 ≈ 52–55% of it.
    final p2 = s.isEmpty
        ? ''
        : '''
- Phrase 2 fill = $l2 only — BOLD, letter height ≈ 52–55% of phrase 1
  (clearly smaller, still readable on a phone). Exact visible phrase 2: "$s"
  Never the same hue as phrase 1. Never black/gray/white fill.
  Never write color codes, #RGB, or the color name as letters on screen.''';
    // DS: marcador amarelo canário atrás das palavras-chave da frase 1.
    // DS: canary-yellow marker behind the key words of phrase 1.
    final dsMarker = brand == PostBrand.diariaSegura
        ? '''
- CANARY MARKER: a bright canary-yellow rounded highlight bar sits BEHIND the key
  word(s) of phrase 1 (letters stay deep blue / night blue on top of it). Canary is
  never used as letter fill on a light band (unreadable).
'''
        : '';
    const sizeGuard = '''
SIZE GUARD (HARD FAIL if broken): the whole tip stack (both phrases) stays inside the
LOWER ~22–25% of the frame, ≥8% clear margin left/right. Each phrase on at most 2 lines;
if a line is long, keep the letter size and let it wrap — NEVER enlarge to fill the frame.
Type never covers the main subject, faces or the logo.
''';
    return '''
TIP TYPE LOCK (NON-NEGOTIABLE — ${brand.label}):
$footerGrad
Centered stack in the softly faded LOWER footer (safe margins). Phone-readable hero type.
$sizeGuard
PORTUGUESE COPY RULE: NEVER write the abbreviation "IA" or "IAs" — always write "Inteligência Artificial" in full.
VISIBLE WORDS ONLY — the quoted PT-BR lines below. NOTHING else readable on screen.
FILL HUE (describe the color — NEVER typeset codes):
- Phrase 1 fill = $l1 — hero type, letter height ≈ 8–9% of FULL frame height.
$p2
$dsMarker
Phrase 1 and phrase 2 must look like two different brand hues.
HARD FAIL if any of these appear as readable glyphs: #, hex digits, RGB, "Phrase",
px, timing labels, prompt words, or a color name painted as text.
Exact visible phrase 1: "$h"''';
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
    final style = tipStyleLockEn(brand: brand, hook: h, support: s);
    return '''
TEXT-ONLY TIP LOCK (STILL — FINAL HOLD "fecha" — NON-NEGOTIABLE — ${brand.label}):
$style
$deviceScreenBanLockEn
FOOTER BLEND: smooth, gradual vertical gradient melting the full-bleed scene into the lower
footer where the PT-BR typography sits — NEVER a sharp straight horizontal cut line, NEVER a
pasted solid rectangular strip, NEVER an opaque box or floating sticker pill.
This still is the FINAL HOLD: both phrases visible together when support exists,
centered as one tidy block — end state of motion ("as duas no lugar da 2").
Props never carry the tip text — tip is overlay type, never handwriting on objects.
'''
        .trim();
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
    final l1 = phrase1LabelEn(brand);

    final ctx = baseScenePrompt.trim();
    final ctxClip = ctx.isEmpty
        ? ''
        : '\nSTILL CONTEXT (identity only — do not re-stage):\n'
              '${ctx.length > 900 ? ctx.substring(0, 900) : ctx}';

    final audio = PostsThemeAudio.promptLockEn(brand: brand);

    if (s.isEmpty) {
      return '''
TEXT-ONLY MOTION FROM APPROVED STILL (${d}s) — EXTERNAL AI I2V/Veo — ${brand.label}:
Locked keyframe = approved still. People, props, logo, lighting, camera FROZEN.
Animate ONLY centered tip typography. No Ken Burns / pan / zoom / scene motion.
Phrase 1 fill = $l1 (hue only — never paint codes on screen).

Visible text only: "$h"

CHOREOGRAPHY (centered, organized):
1) 0→~${t1}s: phrase 1 ENTERS centered.
2) ~${t1}s→${d}s HOLD ("fecha"): phrase 1 stays centered.

$audio
$ctxClip
'''
          .trim();
    }

    final tipStyle = tipStyleLockEn(brand: brand, hook: h, support: s);
    return '''
TEXT-ONLY MOTION FROM APPROVED STILL (${d}s) — EXTERNAL AI I2V/Veo — ${brand.label}:
Locked keyframe = approved still. People, props, logo, lighting, camera FROZEN.
Animate ONLY the tip typography. No Ken Burns, no pan/zoom, no body/face motion, no stickers.
Always CENTERED and organized (one tidy vertical stack in the lower text band).
$tipStyle

CHOREOGRAPHY (NON-NEGOTIABLE — 1 entra → 2 substitui → as duas fecham):
On-screen words are ONLY the quoted PT-BR lines — no codes between them.
1) ENTER alone, large, phrase-1 fill: "$h"
2) REPLACE it in the same place, slightly smaller, phrase-2 fill: "$s"
3) BOTH together where phrase 2 was (phrase 1 on top, phrase 2 under) — HOLD "fecha".
Rough timing: beat1 0→~${t1}s | beat2 ~${t1}s→~${t2}s | beat3+hold ~${t2}s→${d}s.

$audio

HARD FAIL: corner drift; tiny tip; same color on both lines; rewritten tip;
any #… / hex / RGB glyphs painted on screen; moving people/scene;
inventing music inside the AI clip (silent output only).
$ctxClip
'''
        .trim();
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
FORBIDDEN: 16:9 landscape, 1:1 square (Feed), letterbox/pillarbox bars,
or cropping a landscape/square render into vertical after the fact.
Compose the FULL scene inside the 9:16 frame from frame 1 to the last frame.
STORIES UI SAFE ZONE (HARD FAIL): IG Stories UI covers top ≈14% and bottom ≈20%.
Keep tip text, logo and faces in the middle band (y ≈ 15%–78% of height).
Do NOT reuse a tight Reels framing — leave extra vertical margin vs Reels.''';
    }
  }

  /// Mascote em contato físico com o cenário (não pose na frente).
  /// Mascot in physical contact with the set (not a pose in front of it).
  static String mascotEnvironmentLockEn() {
    return '''
MASCOT × ENVIRONMENT (when a mascot is in frame — NON-NEGOTIABLE):
The mascot WORKS inside the set for the whole clip. Hands, body or tray touch a real prop.
Examples: hand on the desk or table edge, steadying a mug or pitcher, cloth on the counter,
papers shifting under the tray. Any phone in the scene shows ONLY its rear back cover (never its screen).
Contact shadow on the floor or furniture. Continuous small interaction, not a frozen point.
FORBIDDEN: mascot floating in empty air; arms hanging; pointing at nothing; sticker pasted
over the room; hero standing still while the set only moves behind.''';
  }

  /// Boca fechada: movimento ok, nunca fala / lip-sync.
  /// Closed mouth: motion ok, never speech / lip-sync.
  static String mouthLockEn() {
    return '''
MOUTH LOCK (NON-NEGOTIABLE — CHARACTERS NEVER SPEAK, THEY ONLY MOVE):
People, caregivers, mascots and any face MAY move (blink, breathe, glance, nod, gesture).
Mouths stay CLOSED for the WHOLE clip: NO speech, NO dialogue, NO lip-sync, NO mouth shapes
for words, NO lips moving, NO Avatar Studio / talking-head. A soft closed-mouth smile is OK.
Any voice is added later as an off-camera narrator — NEVER from a face in the video.''';
  }

  /// Aviso curto no topo do pedido: modelos de vídeo dão mais peso ao início.
  /// Short note at the top of the request: video models weigh the beginning most.
  static const livingPeopleNoteEn = '''
READ FIRST — LIVING PEOPLE: this is real VIDEO, not a photo with camera parallax. The people
and the mascot behave like people POSING FOR A PHOTOGRAPH: they hold a relaxed posed stance, but
a live person never freezes — they MOVE NATURALLY IN EVERY SECOND with small spontaneous posing
motion (blink, breathe, small weight shift, a slight head tilt, a soft closed-mouth smile, a quick
glance). Everything must look AS NATURAL AS POSSIBLE — like real, relaxed people, never robotic,
looped or exaggerated. Mouths ALWAYS CLOSED — nobody speaks, no lip-sync.
Details in PERFORMANCE LOCK below.''';

  /// Atuação de modelo: ficam no lugar, mas visivelmente vivos o clipe todo.
  /// Model-style acting: they stay in place, but are visibly alive the whole clip.
  static const performanceLockEn = '''
PERFORMANCE LOCK (NON-NEGOTIABLE — LIVE-ACTION PEOPLE, NEVER A FROZEN PHOTO):
This is real VIDEO: the PEOPLE and the mascot THEMSELVES must move in EVERY second of the clip.
A still image where only the camera or background moves (parallax / zoom) is a HARD FAIL.
Direct them like people POSING FOR A PHOTOGRAPH: a relaxed posed stance, in place (no walking),
fitting the action they are doing in the SCENE. Like anyone holding a pose in front of a camera,
they are never rigid — they must be visibly ALIVE the whole time with SUBTLE, SPONTANEOUS motion
that fits what they are doing (no scripted choreography). Motion must look AS NATURAL AS POSSIBLE:
organic timing (irregular blinks, uneven breathing, imperfect small shifts), like real people,
never mechanical, looped or synchronized between the people:
- Eyes/head: natural blink every 2–4 s; slow glance to the other person or to the prop;
  gentle head turn or tilt.
- Body: visible breathing (chest/shoulders rise and fall); small weight shift; slight lean
  toward the other person; shoulders relax.
- Hands: fingers adjust or settle on the object they already hold or touch; a slow hand
  re-position (a phone always stays rear-facing to the camera).
- Face: a calm closed-mouth smile that appears and relaxes; brows ease. The mouth NEVER opens.
- Mascot: same — breathes, blinks, shifts feet, hand adjusts on the prop.
Amplitude is SMALL but CLEARLY VISIBLE on a phone screen: the viewer sees life in the first
2 seconds and until the last frame. Rhythm over the clip: first third settle + glance; middle
third small reaction to each other or the prop; last third calm closing look with a soft smile.
Tip typography and footer stay stable while the people move.
FORBIDDEN: frozen statue poses; people motionless while only the camera or background moves;
abrupt or exaggerated gestures; walking out of frame; morphing hands/fingers/faces;
any speaking or lip movement.''';

  /// Versão PT da atuação (pedido colável).
  /// PT version of the acting lock (pasteable request).
  static const performanceLockPt =
      'ATUAÇÃO: personagens NÃO FALAM — só se movimentam, como pessoas POSANDO PARA UMA FOTO. '
      'Boca FECHADA o vídeo todo (sem fala, sem lip-sync, sem lábios mexendo). '
      'Tudo o mais NATURAL possível (tempo orgânico, nada robótico, em loop ou exagerado). '
      'Ficam em pose relaxada, no lugar, mas nunca rígidas: movimentos sutis e espontâneos, '
      'condizentes com a ação da cena (piscar, respirar, trocar o peso do corpo, inclinar a '
      'cabeça, olhar de relance, sorriso de boca fechada). PROIBIDO foto parada só com a câmera '
      'mexendo, estátua congelada, gesto brusco e mão/rosto deformando.';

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
  static String brandMotionWorldEn(
    PostBrand brand, {
    bool appFeature = false,
    bool siteFeature = false,
  }) {
    // Post de funcionalidade do SITE AC: o site no notebook é o herói, a casa é só fundo.
    // AC site-feature post: the website on the laptop is the hero, the home is only the backdrop.
    if (siteFeature && brand == PostBrand.angelsCare) {
      return '''
AGC WORLD (SITE-FEATURE POST — REQUIRED):
The HERO action is an adult using the Angel's Care WEBSITE on an open LAPTOP at a home desk/table,
shot from ACROSS THE DESK (front / 3/4-front of the person) so the camera sees ONLY THE OUTER BACK LID
of the open laptop while the person looks at the laptop and uses the trackpad/keyboard (the screen
itself is 100% HIDDEN from the camera lens — NEVER turned toward the camera lens, NEVER shot over the
shoulder, ZERO fake website UI visible). Warm Brazilian home (window daylight, cream/orange palette)
around them. Cast and action are exactly the ones in the SCENE block below. If Lino is ON he stays
anchored on the floor/furniture; if OFF keep the stylized 3D CGI home world.
${digitalLogoLockEn(PostBrand.angelsCare)}
''';
    }
    // Post de funcionalidade do app AC: o celular em uso (visto só por trás) é o herói.
    // AC app-feature post: the smartphone in use (seen only from the back) is the hero.
    if (appFeature && brand == PostBrand.angelsCare) {
      return '''
AGC WORLD (APP-FEATURE POST — REQUIRED):
The HERO action is using the Angel's Care app on a SMARTPHONE in hand, shot from the FRONT / 3/4-FRONT
of the person so the camera sees ONLY THE MATTE REAR CASE / BACK COVER of the phone while the person
looks at it and taps naturally (the front screen is 100% HIDDEN from the camera lens — NEVER turned
toward the camera lens, NEVER shot over the shoulder, NEVER a tablet propped on a stand, ZERO visible
UI/icons/tiles). Warm Brazilian home (window daylight, cream/orange palette) in context.
Cast and action are exactly the ones in the SCENE block below. If Lino is ON he stays anchored on the
floor/furniture; if OFF keep the stylized 3D CGI home world.
${digitalLogoLockEn(PostBrand.angelsCare)}
''';
    }
    switch (brand) {
      case PostBrand.gadgetApps:
        return '''
GAT WORLD (REQUIRED — fill the frame):
UNIQUE LOCATION for THIS post — shoot the brief's CENA ELABORADA exactly.
Distinct room type, camera angle, lighting, and hero-prop layout vs other GAT posts
(boardroom ≠ NOC ≠ discovery roundtable ≠ architecture desk ≠ kanban corridor).
HARD FAIL: recycling the same glass desk + dual monitors + sticky-notes war-room clone.
Hero (mascot OR rocket prop) lives INSIDE that world and TOUCHES it (hand on desk,
monitor, wall, or prop — not a pose in front of the set). Mascot hover tray stays
UNDER the torso (seat/base) — never held in hands. Show METHOD as visual story
through environment and motion, not only as on-screen words.
${digitalLogoLockEn(PostBrand.gadgetApps)}
''';
      case PostBrand.angelsCare:
        return '''
AGC WORLD (REQUIRED — fill the frame):
Warm Brazilian residential care scene in the EXACT room, lighting and time of day
specified in SCENE / COMPOSITION below (bathroom doorway ≠ night hallway ≠ entry foyer ≠
sunlit veranda ≠ corridor with walker ≠ kitchen counter ≠ bedroom — NEVER default every clip
to the same living-room armchair). Real caregiving moment with cast matching the tip — people
and space fill the frame; tip overlays the living scene.
If Lino is ON he handles the tip prop with both the cast and the furniture
(hand on table/counter/rail, feet on floor); if OFF keep stylized 3D CGI home world.
${digitalLogoLockEn(PostBrand.angelsCare)}
''';
      case PostBrand.diariaSegura:
        return '''
DS WORLD (REQUIRED — fill the frame):
UNIQUE domestic location for THIS post — shoot the brief's CENA ELABORADA exactly
(high shelf ≠ dining sideboard ≠ bathroom ≠ sunlit laundry ≠ apartment hallway ≠ home entryway ≠
varanda glass door — HARD FAIL: recycling the same kitchen counter in every DS clip).
DiáriaSegura bright sky-blue + canary-yellow illustration world with real props and action.
If the DS mascot is ON, they interact physically with the tool/surface alongside the diarista —
not a mascot sticker on empty blue void.
${digitalLogoLockEn(PostBrand.diariaSegura)}
''';
    }
  }

  /// Logo oficial = overlay digital (prop na mesa NÃO conta).
  /// Official logo = digital overlay (desk prop does NOT count).
  static String digitalLogoLockEn(PostBrand brand) {
    final mark = switch (brand) {
      PostBrand.gadgetApps =>
        'official Gadget Apps wordmark + rocket mark (kit logo_sem_fundo)',
      PostBrand.angelsCare =>
        'official Angel\'s Care wing+heart mark (kit logo)',
      PostBrand.diariaSegura =>
        'official DiáriaSegura split wordmark (kit logo_sem_fundo)',
    };
    return '''
DIGITAL LOGO LOCK (NON-NEGOTIABLE — ${brand.label}):
Composite the $mark as a FLAT transparent UI overlay — top-left, ≥6% margin.
It must stay sharp and readable for the WHOLE clip (every frame).
A 3D rocket/figurine/mascot on the desk is a PROP — it does NOT replace the logo overlay.
HARD FAIL: no digital wordmark; logo only as a toy on the table; reinvented mark;
logo covering tip text or faces.''';
  }

  /// Cena concreta padrão se o brief não trouxe scene (anti-vazio).
  /// Concrete default scene when the brief has no scene (anti-void).
  static String defaultSceneEn(PostBrand brand) {
    switch (brand) {
      case PostBrand.gadgetApps:
        // Fallback only — briefs must carry CENA ELABORADA from the caption bank.
        // Fallback only — briefs must carry CENA ELABORADA from the caption bank.
        return '''
UNIQUE GAT delivery room for THIS post (do NOT default to a generic war-room clone):
pick a distinct Brazilian B2B location (glass client boardroom OR production NOC OR
discovery roundtable OR architecture TV + roadmap notebook OR kanban corridor) with
warm practical light and dense props. Official GAT mascot v3 (~45–55% height) rests
ON his hover tray (tray under torso — never held in hands) with one hand touching a
real prop. Small digital rocket wordmark top-left. Smooth gradual vertical gradient into the
warm cream lower footer (~22–25%, never a hard horizontal cut).
Camera slow push-in. HARD FAIL: recycling the same desk/war-room as another GAT post.''';
      case PostBrand.angelsCare:
        return '''
Warm Brazilian living room, late afternoon window light, cream walls, soft sofa,
plant, wood side table. Caregiver in the brand scrub/polo beside an 80+ care recipient
in an armchair, holding a smartphone naturally with ONLY the matte rear case / back cover
visible to the camera (front screen facing the caregiver's eyes, 100% hidden from the camera
lens — NO tablet on a stand, NO visible screen/UI, NOT a paper wall chart). Stylized 3D CGI
world if Lino is off; if Lino is on he stands on the floor at adult-shoulder height with one
hand resting on the table. Smooth gradual vertical gradient into the lower cream footer.
Small Angel's Care wing+heart mark top-safe. Slow gentle camera push.''';
      case PostBrand.diariaSegura:
        return '''
Bright Brazilian apartment kitchen/living threshold in sky-blue + canary-yellow illustration world:
diarista in practical clothes wiping a counter, bucket and cloth visible, soft
neighborhood houses through the window. If the DS mascot is in frame, they share
the cloth or steady the bucket on the floor — contact with the counter, not a pose.
Useful cleaning action is the hero of the frame. Small DiáriaSegura wordmark with
safe margin. Slow parallax dolly. Tip lower third only.''';
    }
  }

  /// Direção cinematográfica (anti-cartaz infantil / motion travado).
  /// Cinematic direction (anti kids-poster / stuttering motion).
  static String cinematicLockEn({required int durationSec}) {
    final d = durationSec <= 0 ? 15 : durationSec;
    return '''
CINEMATIC BAR (${d}s — adult brand commercial, not a child craft project):
- Frame: dense ENVIRONMENT + action; tip stack sits in the LOWER band at the exact SIZE
  given in the TIP TYPE LOCK (readable on a phone — never micro captions, never oversized).
- Depth: clear FG / mid / BG; volumetric light; grounded shadows/reflections.
- Camera: ONE continuous stable move for the WHOLE ${d}s (slow push-in OR gentle
  orbit OR parallax dolly). Motion visible every second — never freeze the world
  while tip text changes.
- Subject life: subtle signs of life on every actor (see PERFORMANCE LOCK) + light play.
- Type hierarchy: Phrase 1 primary hue; Phrase 2 clearly smaller brown/copper/navy;
  premium ease-in/out; sharp; centered; never cover faces.
FORBIDDEN: empty void; corner-logo+hero sticker; shaky zoompan; messy white boxes;
fake play-button poster; tiny unreadable tip; same color on both tip lines.''';
  }

  /// Limpa instruções antigas de cena gravadas no banco (tela visível, corte reto, sigla IA).
  /// Cleans legacy stored scene instructions (visible screen, hard footer cut, IA acronym).
  static String sanitizeLegacySceneLocks(String raw) {
    if (raw.isEmpty) return raw;
    var s = expandAiAbbreviationPt(raw);
    s = s.replaceAll(
      RegExp(r'faixa creme(?: inferior)?(?:\s*~22[–-]25%)?', caseSensitive: false),
      'rodapé creme inferior com degradê vertical suave (sem corte reto horizontal)',
    );
    s = s.replaceAll(
      RegExp(r'solid cream/off-white LOWER tip BAND', caseSensitive: false),
      'gradually faded cream/off-white lower footer (smooth vertical gradient, never a hard cut)',
    );
    s = s.replaceAll(
      RegExp(r'POR CIMA DO OMBRO|over[- ]the[- ]shoulder', caseSensitive: false),
      'front-3/4 angle with device screen 100% hidden from camera',
    );
    s = s.replaceAll(
      RegExp(
        r'(?:a\s+)?(?:PHONE\s+or\s+tablet|tablet|PHONE)\s+show(?:ing|s)\b[^.;]*',
        caseSensitive: false,
      ),
      'a smartphone held in hand seen ONLY from its matte rear back cover (front screen 100% hidden from camera, NO tablet, ZERO visible UI)',
    );
    s = s.replaceAll(
      RegExp(r'points at the screen', caseSensitive: false),
      'stands naturally beside the table (phone screen hidden from camera)',
    );
    s = s.replaceAll(
      'phone_or_tablet_app_ui',
      'smartphone_rear_case_only_screen_hidden',
    );
    return s;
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
    final scene = sceneEn.trim();
    final objective = objectiveEn.trim();
    final aspect = aspectLockEn(format);
    final freeAi = freeAiCompatibleLockEn();
    final kidBan = kidPosterBanEn();
    final appFeature =
        brand == PostBrand.angelsCare &&
        AngelsCareFeaturePosts.isFeatureHook(h);
    final world = brandMotionWorldEn(
      brand,
      appFeature: appFeature,
      siteFeature: appFeature && AngelsCareFeaturePosts.isSiteHook(h),
    );
    final cinematic = cinematicLockEn(durationSec: d);
    final formatAspectPt = format == PostFormat.feed
        ? 'Feed = 1:1 (1080×1080)'
        : '${format.label} = 9:16 (1080×1920)';

    final tipStyle = tipStyleLockEn(brand: brand, hook: h, support: s);
    // Fecha ''' em linha própria — evita `.'''` quebrar o ternário no web build.
    // Close ''' on its own line — avoids `.'''` breaking the ternary in web build.
    final choreo = s.isEmpty
        ? '''
TIP CHOREOGRAPHY (1 entra → fecha):
Show ONLY this text, large, phrase-1 fill: "$h"
1) That line ENTERS centered alone.
2) HOLD ("fecha") until ${d}s while the plate KEEPS MOVING underneath.
Never invent extra lines between phrase 1 and phrase 2.
'''
        : '''
TIP CHOREOGRAPHY (NON-NEGOTIABLE — 1 entra → 2 substitui → as duas fecham):
On-screen words are ONLY the two quoted PT-BR lines. No codes between them.
1) ENTER alone, large, phrase-1 fill: "$h"
2) REPLACE it in the same place, slightly smaller, phrase-2 fill: "$s"
3) BOTH together where phrase 2 was — HOLD "fecha"
   (phrase 1 on top, large; phrase 2 under, smaller).
Timing ~ ${t1}s / ${t2}s / ${d}s.
Plate + camera KEEP MOVING on every beat — tip swaps must not stutter.
HARD FAIL: any third line (codes, #…, color names) between or beside the tips.
''';

    final audio = PostsThemeAudio.promptLockEn(brand: brand);
    final sceneResolved = sanitizeLegacySceneLocks(
      scene.isEmpty ? defaultSceneEn(brand) : scene,
    );
    final hClean = expandAiAbbreviationPt(h);
    final sClean = expandAiAbbreviationPt(s);
    final objectiveClean = sanitizeLegacySceneLocks(objective);
    // Strip #hex from scene notes so free AI cannot paint them as tip text.
    // Remove #hex from scene notes so free AI cannot paint them as tip text.
    final sceneClean = sceneResolved
        .replaceAll(RegExp(r'#[0-9A-Fa-f]{3,8}\b'), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    final sceneBlock =
        '''
SCENE / COMPOSITION (NON-NEGOTIABLE — shoot THIS):
Palette cues are visual only — NEVER paint color codes or #… as readable text.
$sceneClean
${appFeature ? AngelsCareFeaturePosts.screenExceptionFor(h) : ''}
${digitalLogoLockEn(brand)}
''';

    return '''
UNIVERSAL FREE-AI BRIEF — ONE silent cinematic .mp4 for ${brand.label}.
Adult brand commercial. NOT a kids sticker poster. NOT a still.
$livingPeopleNoteEn

DELIVERABLE LOCK: output file MUST be .mp4 video.
JPG / JPEG / PNG / WebP / HEIC / single-frame “image” = HARD FAIL.
If this free AI cannot generate video, STOP and say so — do not export a still.

TASK: GENERATE A COMPLETE MOTION VIDEO FILE (.mp4).
Output MUST be a SILENT MP4 (${d}s) — zero audio track, no music, no SFX, no narration.
Do NOT invent background music. Theme music is added later by the Publisher (not by you).

POST FORMAT LOCK: ${brand.label} · ${format.label} → $formatAspectPt
$aspect

$freeAi

$kidBan

$world

${mascotEnvironmentLockEn()}

$cinematic

${mouthLockEn()}

$performanceLockEn

$deviceScreenBanLockEn

$tipStyle

EXTERNAL MOTION (${d}s) — ${brand.label} — ${format.label}:
Tip typography MUST MOVE (1 entra → 2 substitui → as duas fecham) over a DENSE world.
Keep THIS brand only (no cross-brand palette/mascot). Never cover faces/logo with blotches.

${objectiveClean.isEmpty ? '' : 'OBJECTIVE: $objectiveClean\n'}
$sceneBlock
VISIBLE TEXT ONLY (do not translate; do not add codes):
"$hClean"
${sClean.isEmpty ? '' : '"$sClean"'}

$choreo

$audio

HARD FAIL: kids-poster; still/JPG/PNG only; wrong aspect (Feed=1:1; Reels/Stories=9:16 —
never 16:9); stuttering tip swaps; any audio/music/SFX; numeric age on-screen;
wrong brand palette/mascot; rewritten tip; abbreviating "Inteligência Artificial" as "IA";
visible phone/tablet/laptop screen or fake app UI tiles/icons facing the camera; tablet propped
on a table stand; shaky zoompan; tiny unreadable tip; phrase-1 and phrase-2 same size; sharp straight
horizontal cut line between scene and footer (must be a gradual feathered gradient);
cloned war-room scene; same color for phrase 1 and 2; empty bokeh wallpaper; talking mouth /
lip-sync / talking avatar / any character speaking; frozen statue actors or a still photo with
only camera parallax (people must visibly move); any #… / hex / RGB / color-name glyphs painted on screen;
missing digital logo overlay (desk prop alone is not enough); mascot holding tray.
'''
        .trim();
  }
}
