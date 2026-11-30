import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';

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
    // AC: com Lino → pessoas fotorealistas; sem Lino → mundo Pixar ok.
    // AC: with Lino → photoreal humans; without Lino → Pixar world ok.
    final String styleLock;
    final String anjelino;
    if (brand == PostBrand.angelsCare && brief.useAnjelino) {
      styleLock =
          'STYLE LOCK (Lino ON — NON-NEGOTIABLE): hybrid scene. '
          'Lino remains the official stylized 3D mascot (Style Reference only). '
          'ALL human characters MUST be photorealistic / live-action Brazilian people '
          '(at most 3 personas + LINO — caregiver, family, elderly) — NOT cartoon, '
          'NOT Pixar humans, NOT illustrated people. '
          'Lino interacts with real people in a real Brazilian home. '
          'FORBIDDEN: turning humans into drawings to “match” Lino.';
      anjelino =
          'USE the official Anjelino mascot (nickname Lino) as the visual hero '
          '(~45–55% of height on 1:1); official Style Reference only — '
          'do not redraw, no blob substitute; small glowing golden wings, orange '
          'hoodie with AC logo, light denim, white sneakers. '
          'PRESENCE LOCK (NON-NEGOTIABLE): Lino must be grounded and contextualized '
          'in the environment — standing/sitting/leaning on real furniture or floor, '
          'participating in the tip with a purposeful gesture and posture (e.g. pointing '
          'to the tip, guiding a hand toward eyeglasses/water glass, showing the routine). '
          'FORBIDDEN: flying/floating unanchored in mid-air; pasted sticker look; '
          'random idle T-pose or decorative pose with no action in context. '
          'He interacts with photoreal humans — do not redraw people as cartoons. '
          'NO extra halo/auréola above the head — only official wings.';
    } else if (brand == PostBrand.angelsCare) {
      styleLock =
          'STYLE LOCK (Lino OFF): full Pixar-like 3D stylized world is preferred — '
          'warm cream/orange Brazilian home, soft cinematic light, friendly rounded forms. '
          'No Lino/Anjelino in frame.';
      anjelino = anjelinoRule;
    } else if (brand == PostBrand.gadgetApps && brief.useAnjelino) {
      styleLock =
          'STYLE LOCK (GAT mascot ON — NON-NEGOTIABLE): hybrid B2B scene. '
          'Official Gadget Apps 3D mascot via Style Reference only (floating white-silver '
          'humanoid torso, orange accent lights, rocket chest logo, hover disc base). '
          'Humans if any MUST be photorealistic Brazilian B2B professionals — not cartoon. '
          'FORBIDDEN: Anjelino/Lino; caregiving AC scenes; redrawing the mascot.';
      anjelino =
          'USE the official Gadget Apps mascot as the visual hero '
          '(~45–55% of height on 1:1); Style Reference only — do not redesign. '
          'White/silver pearlescent body, black visor with two orange eye slits, '
          'orange joint lights, rocket logo on chest, floating above a disc base '
          'with a thin orange energy ring at the base only (that ring is part of the '
          'official design — no extra halo above the head). '
          'Welcoming/guiding pose toward the tip or method focus.';
    } else {
      styleLock = toneLine;
      anjelino = anjelinoRule;
    }
    return '''
BRAND IDENTITY (${brand.label}) — MANDATORY (golden rule):
Palette: $paletteLine
Visual tone / style: $styleLock
Ambient LOCK: $ambientLockEn
Cast LOCK: $castLockEn
Typical subjects / scene: $subjectsLine
Do: $doLine
Don't: $dontLine
Anjelino / Lino: $anjelino
Never mix Angel's Care, Gadget Apps, and DiáriaSegura identities, palettes, logos, or mascots in the same piece.
Reject any off-brand color, stock, or tone that breaks ${brand.label}.
'''.trim();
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
        'WITH Lino = mascot + photoreal humans; WITHOUT Lino = Pixar-like 3D world',
    ambientLockEn:
        'Brazilian home interior only — cream/warm living room or soft residential room, '
        'window daylight, cozy furniture. FORBIDDEN: stadium, hospital corridor, office tower, '
        'Korean/Asian cityscape, nightclub, unrelated public places.',
    castLockEn:
        'ONLY allowed humans: Brazilian family member(s), professional caregiver, elderly care recipient. '
        'Lino/Anjelino when requested. CAST COUNT LOCK (NON-NEGOTIABLE): entire scene = at most '
        '3 personas + LINO. Never a 4th human. Never invent extra people. '
        'AGE LOCK (NON-NEGOTIABLE): the care recipient (assistido) MUST look 70+ years old '
        '(visible advanced age — gray/white hair, aged skin; never middle-aged or young elderly). '
        'TOUCH LOCK (CRITICAL — NEVER VIOLATE): ZERO physical contact between family member and '
        'professional caregiver. Forbidden between those two roles: hand on back/shoulder/arm/waist, '
        'hug, caress, hold hands, lean-on, cheek kiss, or any body contact. Keep a clear visible gap '
        'of empty space between family and professional at all times. '
        'Affectionate touch is allowed ONLY involving the care recipient '
        '(family↔recipient OK; caregiver↔recipient OK). '
        'If the composition would place family next to the professional, move them apart — '
        'never solve proximity with a touch. '
        'When Lino is ON, humans must look real/photoreal (not drawings). '
        'CAREGIVER UNIFORM LOCK (NON-NEGOTIABLE): every character in the professional caregiver role '
        'MUST wear a clear caregiver uniform (identifiable work attire) — never casual/home clothes '
        'for that role. FORBIDDEN: football players, celebrities, hospital/clinic doctor as hero, '
        'models, influencers, children as main subject unless the brief explicitly asks, military, police.',
    subjectsLine:
        'at most 3 personas + LINO (caregiver in uniform, family, elderly); soft domestic interiors; '
        'Angel\'s Care wing+heart logo with safe margin',
    doLine:
        'official colors; rounded friendly sans; Lino via Style Reference as hero (not a sticker); '
        'with Lino: photoreal cast; without Lino: Pixar-like world ok; '
        'caregiver always in uniform; care recipient looks 70+; '
        'touch/affection only with the care recipient (never family↔professional); '
        'Lino grounded with contextual action gesture; max 3 personas + LINO; '
        'clean hierarchy; avoid heavy white cards; "two sides, one place" framing',
    dontLine:
        'redraw Lino/Anjelino; cartoon/Pixar humans when Lino is in the frame; '
        'Lino flying/floating or pasted with random pose; 4+ human personas; '
        'care recipient under 70 appearance; ANY contact family↔professional '
        '(hand on back/shoulder, hug, caress — instant reject); '
        'fear/alarm tone; mix GAT rocket or DiáriaSegura blue; '
        'distort logo; purple/neon generic AI look; Korean/East-Asian default humans; '
        'caregiver without uniform / in casual clothes; '
        'off-cast roles (athlete, celebrity, random professions)',
    anjelinoRule:
        'NO Lino/Anjelino in this piece — palette + official logo only; Pixar-like 3D world preferred.',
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
        'Clean tech workspace OR dark/neutral abstract ground only. '
        'FORBIDDEN: caregiving home scenes, blue DiáriaSegura neighborhoods, stadiums, beaches, hospitals.',
    castLockEn:
        'ONLY allowed humans (if any): Brazilian B2B professionals in a sober work context. '
        'Official GAT mascot when requested. FORBIDDEN: Lino/Anjelino, caregivers, '
        'elderly care scenes, football players, celebrities, diaristas.',
    subjectsLine:
        'clean tech workspace or dark/neutral ground; official rocket + orbital rings wordmark; '
        'official floating humanoid mascot as guide/hero when requested; '
        'consulting + AI orchestration with real delivery',
    doLine:
        'official logo/colors; mascot via Style Reference when on; one focus per piece; '
        'Feed 1:1 or Reels 9:16 with breathing room; method narrative, not carnival',
    dontLine:
        'Lino/Anjelino; DiáriaSegura blue; AC cream caregiving scenes as if GAT; '
        'purple/neon; handshake stock; empty hype; recolor/redraw the rocket or mascot wrongly; '
        'extra head halo beyond the official base ring; Korean/East-Asian default humans; off-cast roles',
    anjelinoRule:
        'NO GAT mascot in this piece — rocket/wordmark + palette only. '
        'FORBIDDEN: Anjelino (Lino) — Angel\'s Care mascot only.',
  );

  // Fonte: brand_kits/diaria_segura/identidade.json + logos + exemplos feed/banner.
  // Source: brand_kits/diaria_segura/identidade.json + logos + feed/banner examples.
  static const _ds = BrandVisualProfile(
    brand: PostBrand.diariaSegura,
    paletteLine:
        'blue #1B6CA8 / dark #0F4F7F / soft #6FA8D0; navy #1A334C; '
        'secondary #5C6B7A; background #EEF2F6; muted #F5F7F9; white; '
        'success #2F8A72; exception #B85A5A; wordmark Diária=navy / Segura=sky',
    toneLine:
        'institutional blue–gray; domestic cleaning CURIOSITIES content; '
        'soft neighborhood/house illustration world; useful fact first, no drama',
    ambientLockEn:
        'Brazilian simple home / soft neighborhood houses in blue–gray illustration world only. '
        'FORBIDDEN: Angel\'s Care cream/orange care rooms, GAT dark tech workspace, stadiums, hospitals.',
    castLockEn:
        'ONLY allowed humans: Brazilian domestic worker (diarista) and/or simple home context. '
        'FORBIDDEN: Lino/Anjelino, elderly-care heroes, football players, celebrities, '
        'corporate GAT executives as main subject.',
    subjectsLine:
        'organizing places, rates, schedule and money due; agenda / recebimentos / lembretes; '
        'house-shield logo (worker silhouette + check + DIA/\$ badge); official wordmark',
    doLine:
        'official blue palette only; plainspoken concrete benefit; clean readable piece; '
        'optional feature pills; logo safe margin',
    dontLine:
        'Lino/Anjelino; Angel\'s Care orange/cream world; GAT rocket/copper tech look; '
        'hype or fear; colors outside the blue–gray family; Korean/East-Asian default humans; '
        'off-cast roles',
    anjelinoRule: 'FORBIDDEN: Anjelino (Lino) — Angel\'s Care mascot only.',
  );
}
