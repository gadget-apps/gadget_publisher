import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';
import 'brand_golden_rule.dart';

/// Perfil visual por marca (kits unificados em assets/brand_kits + identidade.json).
/// Per-brand visual profile (unified assets/brand_kits + identidade.json).
///
/// Texto deste perfil vai no prompt ImagineArt em inglês.
/// Profile copy goes into the ImagineArt prompt in English.
class BrandVisualProfile {
  const BrandVisualProfile({
    required this.brand,
    required this.paletteLine,
    required this.toneLine,
    required this.subjectsLine,
    required this.doLine,
    required this.dontLine,
    required this.anjelinoRule,
    required this.ambientLockEn,
    required this.castLockEn,
  });

  final PostBrand brand;
  final String paletteLine;
  final String toneLine;
  final String subjectsLine;
  final String doLine;
  final String dontLine;
  final String anjelinoRule;

  /// Ambiente fixo — a IA não pode trocar.
  /// Fixed ambient — the AI must not swap it.
  final String ambientLockEn;

  /// Papéis humanos permitidos — o resto é proibido.
  /// Allowed human roles — everything else is forbidden.
  final String castLockEn;

  static BrandVisualProfile forBrand(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return _ac;
      case PostBrand.gadgetApps:
        return _gat;
      case PostBrand.diariaSegura:
        return _ds;
    }
  }

  /// Bloco de identidade em inglês para a API ImagineArt.
  /// English identity block for the ImagineArt API.
  String toPromptBlock({required CreativeBrief brief}) {
    // AC: com Lino → pessoas fotorealistas; sem Lino → série = mundo 3D CGI estilizado (obrigatório).
    // AC: with Lino → photoreal humans; without Lino → series = stylized 3D CGI world (mandatory).
    final String styleLock;
    final String anjelino;
    if (brand == PostBrand.angelsCare && brief.useAnjelino) {
      styleLock =
          'STYLE LOCK (Lino ON — NON-NEGOTIABLE): hybrid scene. '
          'Lino remains the official stylized 3D mascot (Style Reference only). '
          'ALL human characters MUST be photorealistic / live-action Brazilian people '
          '(cast by audience: family+elderly OR caregiver+elderly OR bridge trio; '
          'at most 3 personas + LINO) — NOT cartoon, NOT stylized-3D cartoon humans, NOT illustrated people. '
          'Lino interacts with real people in a real Brazilian home. '
          'FORBIDDEN: turning humans into drawings to “match” Lino. '
          'Mascot is OPTIONAL per piece — only when the brief turns Lino ON.';
      anjelino =
          'USE the official Anjelino mascot (nickname Lino). '
          '${BrandGoldenRule.linoSizeLockEn} '
          '${BrandGoldenRule.linoWardrobeLockEn} '
          'Official Style Reference only — do not redraw, no blob substitute. '
          'PRESENCE LOCK (NON-NEGOTIABLE): Lino must be grounded and contextualized '
          'in the environment — standing/sitting/leaning on real furniture or floor, '
          'participating in the tip with a purposeful gesture and posture (e.g. pointing '
          'to the tip, guiding a hand toward eyeglasses/water glass, showing the routine). '
          'FORBIDDEN: flying/floating unanchored in mid-air; pasted sticker look; '
          'random idle T-pose or decorative pose with no action in context. '
          'He interacts with photoreal humans — do not redraw people as cartoons.';
    } else if (brand == PostBrand.angelsCare) {
      styleLock =
          'STYLE LOCK (Lino OFF — NON-NEGOTIABLE SERIES DEFAULT): full friendly stylized 3D CGI '
          'animated-film look for the entire scene (humans + environment same CGI render) — NOT photoreal, '
          'NOT live-action photography. Warm cream/orange Brazilian home, soft cinematic light, '
          'friendly rounded forms. No Lino/Anjelino in frame. Never print third-party studio/film '
          'brand names on badges, clothes, props, or watermarks. '
          'GEMINI APPS STYLE REF (when generating inside Gemini): @angelscare '
          '(must be in Library; mention with @ in the prompt).';
      anjelino = anjelinoRule;
    } else if (brand == PostBrand.gadgetApps && brief.useAnjelino) {
      styleLock =
          'STYLE LOCK (GAT mascot ON — NON-NEGOTIABLE): hybrid B2B scene. '
          'Official Gadget Apps 3D mascot v3 via Style Reference only '
          '(simple white rounded body; black visor with two orange eye bars; '
          'official GAT rocket on chest; thin hover tray with orange rim). '
          'Humans if any MUST be photorealistic Brazilian B2B professionals — not cartoon. '
          'FORBIDDEN: Anjelino/Lino; caregiving AC scenes; redrawing the mascot; '
          'old modular multi-part robot designs.';
      anjelino =
          'USE the official Gadget Apps mascot v3 as the visual hero '
          '(~45–55% of height on 1:1); Style Reference only — do not redesign. '
          'Simple white rounded body, black visor with two horizontal orange eye bars, '
          'orange joint rings, official GAT rocket mark on chest, floating above a '
          'thin white hover tray with orange rim only (no head halo; no complex '
          'detached modular limbs). '
          'Welcoming/guiding pose toward the tip or method focus.';
    } else if (brand == PostBrand.diariaSegura && brief.useAnjelino) {
      styleLock =
          'STYLE LOCK (DS mascot ON — NON-NEGOTIABLE): DiáriaSegura sky-blue + canary-yellow world '
          'with the official DS mascot via Style Reference only when kit matrices exist. '
          'Diarista remains practical wardrobe lock; mascot participates in the cleaning tip. '
          'FORBIDDEN: Lino/Anjelino; GAT rocket robot; inventing a new mascot design.';
      anjelino =
          'USE the official DiáriaSegura mascot (Style Reference from Marcas/diaria_segura). '
          'Same look/scale across DS posts; grounded in the home scene; never flying sticker. '
          'Do not redesign; do not swap in AC or GAT mascots.';
    } else {
      styleLock = toneLine;
      anjelino = anjelinoRule;
    }
    // AC: cast segue a audiência da peça (família / cuidador / ponte).
    // AC: cast follows the piece audience (family / caregiver / bridge).
    final castLock = brand == PostBrand.angelsCare
        ? _acCastLockForAudience(brief.audience)
        : castLockEn;

    return '''
BRAND IDENTITY (${brand.label}) — MANDATORY (golden rule):
Palette: $paletteLine
Visual tone / style: $styleLock
Ambient LOCK: $ambientLockEn
Cast LOCK: $castLock
Typical subjects / scene: $subjectsLine
Do: $doLine
Don't: $dontLine
Anjelino / Lino: $anjelino
${BrandGoldenRule.crossPostConsistencyLockEn}
${BrandGoldenRule.logoHardLockEn}
Never mix Angel's Care, Gadget Apps, and DiáriaSegura identities, palettes, logos, or mascots in the same piece.
Reject any off-brand color, stock, or tone that breaks ${brand.label}.
Prior ${brand.label} posts define the series look — match wardrobe, scale, logo, and casting ages.
'''.trim();
  }

  /// Cast AC: cuidador sempre no toque; audiência só inclui/omite familiar.
  /// AC cast: caregiver always does care-touch; audience only includes/omits family.
  static String _acCastLockForAudience(PieceAudience audience) {
    final shared =
        'Lino/Anjelino ONLY when the brief turns mascot ON (not mandatory every post). '
        'CAST COUNT LOCK (NON-NEGOTIABLE): entire scene = at most 3 personas + LINO. '
        'Never a 4th human. Never invent extra people. '
        '${BrandGoldenRule.assistidoAgeLockEn} '
        '${BrandGoldenRule.caregiverUniformLockEn} '
        'CARE TOUCH LOCK (HARD FAIL — app premise): ONLY the professional caregiver '
        'stands next to and physically supports/touches the elderly (arm/shoulder/guide). '
        'Family NEVER plays the caregiver role and NEVER does care-touch on the elderly. '
        'When Lino is ON, humans must look real/photoreal (not drawings). '
        'FORBIDDEN: football players, celebrities, hospital/clinic doctor as hero, '
        'models, influencers, children as main subject unless the brief explicitly asks, military, police.';
    switch (audience) {
      case PieceAudience.family:
        return 'AUDIENCE = FAMILY tip: ESSENTIAL care heroes = professional caregiver + elderly (80+). '
            'Family may appear only as a secondary observer (no care-touch). '
            'FORBIDDEN: family as the person holding/guiding/caring for the elderly. '
            '$shared';
      case PieceAudience.mixedCare:
        return 'AUDIENCE = BRIDGE tip: ESSENTIAL humans = professional caregiver + elderly (80+) + family. '
            'TOUCH LOCK: ZERO physical contact family↔professional; '
            'ONLY caregiver does care-touch on the elderly; family stands aside. '
            '$shared';
      case PieceAudience.caregiver:
      case PieceAudience.general:
        return 'AUDIENCE = CAREGIVER tip: ESSENTIAL humans = professional caregiver + elderly (80+). '
            'FORBIDDEN: inventing a family member in this piece. '
            '$shared';
      case PieceAudience.b2b:
      case PieceAudience.diarista:
        return _ac.castLockEn;
    }
  }

  // Fonte: brand_kits/angels_care/identidade.json + logos/Lino/tom_posts.
  // Source: brand_kits/angels_care/identidade.json + logos/Lino/tone posts.
  static const _ac = BrandVisualProfile(
    brand: PostBrand.angelsCare,
    paletteLine:
        'orange #E67E22 / strong #FF5722 / logo ~#F16B22; cream #FFF8F5 / accent #FFEEE0; '
        'brown text #5D4037 / dark #424242; secondary #8D6E63; heart brown ~#7C543E; white',
    toneLine:
        'warm welcoming Angel\'s Care home; caregiving TIPS (how to care); trust not fear; '
        'testimonial rhythm when storytelling. Style splits by Lino: '
        'WITH Lino = mascot + photoreal humans; WITHOUT Lino = stylized 3D CGI series default (not photoreal)',
    ambientLockEn:
        'Brazilian home interior only — cream/warm living room or soft residential room, '
        'window daylight, cozy furniture. FORBIDDEN: stadium, hospital corridor, office tower, '
        'Korean/Asian cityscape, nightclub, unrelated public places.',
    castLockEn:
        'Cast ALWAYS has professional caregiver + elderly 80+ as care heroes. '
        'FAMILY tip may add family only as observer (no care-touch). '
        'CAREGIVER tip = caregiver + elderly (NO family). '
        'BRIDGE tip = caregiver + elderly + family; ZERO family↔professional touch; '
        'ONLY caregiver does care-touch. See audience Cast LOCK per brief. '
        '${BrandGoldenRule.assistidoAgeLockEn}',
    subjectsLine:
        'caregiver+elderly always; optional family observer on family/bridge tips; Lino optional; '
        'soft domestic interiors; Angel\'s Care wing+heart logo with safe margin',
    doLine:
        'official colors; rounded friendly sans; Lino via Style Reference ONLY when opted in; '
        'with Lino: photoreal cast; without Lino: stylized 3D CGI world mandatory (series default); '
        'ALWAYS: professional caregiver in SAME scrub/polo next to + touching elderly; '
        'care recipient looks 80+; family never plays caregiver; '
        'bridge/family-with-observer: never family↔professional touch; '
        'when Lino ON: ~1.50 m scale (head at adult shoulder/chin) + '
        'SAME wardrobe every post; grounded contextual gesture; '
        'max 3 personas + LINO; match prior AC posts (series consistency); '
        'clean hierarchy; avoid heavy white cards',
    dontLine:
        'force Lino into every post; '
        'let family do care-touch / stand as the caregiver next to the elderly; '
        'omit professional caregiver from a care scene; '
        'force family into caregiver-tip pieces; '
        'redraw Lino/Anjelino; cartoon/stylized-3D cartoon humans when Lino is in the frame; '
        'photoreal/live-action when Lino is OFF (CGI series default); '
        'third-party studio/film brand names or watermarks on badges/clothes/props; '
        'Lino flying/floating or pasted with random pose; '
        'chest/waist-high Lino; mid-chest toddler Lino; giant/adult-sized Lino; forced-perspective scale cheat; '
        'changing Lino outfit or scale between posts; '
        '4+ human personas; '
        'care recipient under 80 appearance; ANY contact family↔professional '
        '(hand on back/shoulder, hug, caress — instant reject); '
        'fear/alarm tone; mix GAT rocket or DiáriaSegura blue; '
        'distort logo / logo on plate; purple/neon generic AI look; '
        'Korean/East-Asian default humans; Black/Afro or dark-skin diversity casting; '
        'caregiver without uniform / casual clothes / random new uniform colors each post; '
        'off-cast roles (athlete, celebrity, random professions)',
    anjelinoRule:
        'NO Lino/Anjelino in this piece (mascot optional/OFF) — palette + official logo only; '
        'stylized 3D CGI world is the NON-NEGOTIABLE series default (not photoreal). '
        'Gemini Apps: @angelscare.',
  );

  // Fonte: brand_kits/gadget_apps/identidade.json + logo foguete + tom site.
  // Source: brand_kits/gadget_apps/identidade.json + rocket logo + site tone.
  static const _gat = BrandVisualProfile(
    brand: PostBrand.gadgetApps,
    paletteLine:
        'primary #E67E22 / strong #FF5722 / copper ~#AA6523; ink #2C3E50; body #212121; '
        'white #FFFFFF; black #000000; neutral #F4F4F4',
    toneLine:
        'modern technical B2B brand AFFIRMATION; metallic copper–orange rocket mark; substance over hype; '
        'end-to-end method (analysis → proposal → development → deployment). '
        'WITH official mascot = mascot hero + photoreal B2B humans if any; '
        'WITHOUT mascot = rocket/wordmark as mark hero',
    ambientLockEn:
        'Dense Brazilian B2B delivery workspace / product war-room with real props '
        '(monitors, proposals, boards, warm practical light). City bokeh only through a window. '
        'FORBIDDEN: empty dark void; full-frame abstract bokeh wallpaper; caregiving homes; '
        'blue DiáriaSegura neighborhoods; stadiums; beaches; hospitals.',
    castLockEn:
        'ONLY allowed humans (if any): Brazilian B2B professionals in a sober work context. '
        'GAT PRO WARDROBE LOCK (SAME ACROSS POSTS): dark navy/charcoal blazer or polo + '
        'neutral trousers; no casual beachwear, no AC caregiver scrubs, no DS apron. '
        'Official GAT mascot when requested — SAME proportions every post '
        '(~45–55% height on 1:1 when hero; simple white rounded body; black visor with two '
        'orange eye bars; official GAT rocket on chest; thin hover tray + orange rim only). '
        'Mascot lives INSIDE the workspace (desk edge / guiding monitor) — never floating sticker. '
        'FORBIDDEN: Lino/Anjelino, caregivers, elderly care scenes, football players, '
        'celebrities, diaristas.',
    subjectsLine:
        'dense tech war-room / delivery desk; official rocket + orbital rings wordmark (small); '
        'official mascot guiding method inside the scene when requested; '
        'consulting + AI orchestration with real delivery props',
    doLine:
        'official logo/colors; mascot via Style Reference ONLY when opted in (never redesign); '
        'structure every piece: dense world ≥70% + tip ≤25% height + small logo margin; '
        'same look/scale across GAT posts; full body + tray with margin; one focus per piece; '
        'on orange ambients corner logo MUST be white; '
        'Feed 1:1 or Reels 9:16 with breathing room; method narrative shown in the environment',
    dontLine:
        'force GAT mascot into every post; Lino/Anjelino; DiáriaSegura blue; '
        'AC cream caregiving scenes as if GAT; '
        'kids-poster (void + corner logo + mascot sticker + tip); alpha/bokeh cutout wallpaper; '
        'purple/neon; handshake stock; empty hype; recolor/redraw the rocket or mascot wrongly; '
        'changing mascot proportions between posts; cropping head/tray; '
        'orange-on-orange corner wordmark; old modular multi-part robot; '
        'extra head halo beyond the official tray rim; Korean/East-Asian default humans; '
        'Black/Afro or dark-skin diversity casting; off-cast roles',
    anjelinoRule:
        'NO GAT mascot in this piece (mascot optional/OFF) — rocket/wordmark + palette only. '
        'FORBIDDEN: Anjelino (Lino) — Angel\'s Care mascot only.',
  );

  // Fonte: brand_kits/diaria_segura/identidade.json + logos + exemplos feed/banner.
  // Source: brand_kits/diaria_segura/identidade.json + logos + feed/banner examples.
  static const _ds = BrandVisualProfile(
    brand: PostBrand.diariaSegura,
    paletteLine:
        'sky blue #22A7F0 / deep blue #0077C8 (action) / night blue #0A2E5C (text); '
        'canary yellow #FFEF00 (highlights/CTA, night-blue text on top) / soft canary #FFF9B3; '
        'mist blue background #E8F6FE; ice blue #B9DDF3; white; '
        'success green #1E9E6A; exception red #D64545 (universal semantic tones kept); '
        'wordmark Diária=navy / Segura=sky',
    toneLine:
        'bright sky blue + canary yellow; domestic cleaning CURIOSITIES content; '
        'soft neighborhood/house illustration world; useful fact first, no drama',
    ambientLockEn:
        'Dense Brazilian home cleaning scene in bright sky-blue + canary-yellow illustration world '
        '(kitchen/bath/living with real cleaning props and action). Soft neighborhood '
        'only as window/context. FORBIDDEN: empty blue void; Angel\'s Care cream/orange '
        'care rooms; GAT dark tech workspace; stadiums; hospitals.',
    castLockEn:
        'ONLY allowed humans: Brazilian domestic worker (diarista) and/or simple home context. '
        'DIARISTA WARDROBE LOCK (SAME ACROSS POSTS): practical work clothes — solid apron '
        'or plain solid top + comfortable work pants; closed shoes; no fashion runway look; '
        'keep the same practical wardrobe family across DiáriaSegura posts. '
        'Cast ACTS the cleaning tip — never idle pose on empty wallpaper. '
        'FORBIDDEN: Lino/Anjelino, elderly-care heroes, football players, celebrities, '
        'corporate GAT executives as main subject, AC caregiver scrubs as DS uniform.',
    subjectsLine:
        'lived cleaning action; organizing places, rates, schedule and money due; '
        'agenda / recebimentos / lembretes; house-shield logo + official wordmark '
        '(Diária navy / Segura sky) small with safe margin',
    doLine:
        'official blue + canary-yellow palette only (yellow as highlight, never large flood); '
        'structure: dense world ≥70% + tip ≤25% + small logo; '
        'plainspoken concrete benefit; clean readable piece; match prior DS posts',
    dontLine:
        'Lino/Anjelino; Angel\'s Care orange/cream world; GAT rocket/copper tech look; '
        'kids-poster (blue void + logo + sticker mascot + tip); hype or fear; '
        'colors outside the sky-blue/canary family (old gray-blue, orange, brown); Korean/East-Asian default humans; '
        'Black/Afro or dark-skin diversity casting; '
        'photoreal hospital; reinventing diarista outfit every post; off-cast roles',
    anjelinoRule: 'FORBIDDEN: Anjelino (Lino) — Angel\'s Care mascot only.',
  );
}
