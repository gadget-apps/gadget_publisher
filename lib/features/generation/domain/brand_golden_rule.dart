import '../../queue/domain/social_post.dart';

/// Regra de ouro do Gadget Publisher (não negociável).
/// Gadget Publisher golden rule (non-negotiable).
///
/// Identidade visual + contexto de cada marca em TODOS os posts e TODAS as gerações.
/// Visual identity + context of each brand in EVERY post and EVERY generation.
abstract final class BrandGoldenRule {
  static const statementPt =
      'Regra de ouro: seguir a identidade visual e o contexto de cada aplicação '
      'em absolutamente todos os posts e em todas as gerações — sem misturar marcas. '
      'Posts da mesma marca devem parecer da mesma família visual (roupa, escala, logo).';

  static const statementEn =
      'GOLDEN RULE (NON-NEGOTIABLE): Follow the visual identity and contextual '
      'voice of the selected brand in absolutely every post and every generation. '
      'Never mix Angel\'s Care, Gadget Apps, and DiáriaSegura assets, colors, '
      'mascots, tone, or messaging in the same piece. '
      'Posts of the same brand must look like one continuous visual series.';

  /// Consistência entre posts da mesma marca (série / feed).
  /// Cross-post consistency for the same brand (series / feed).
  static const crossPostConsistencyLockEn =
      'CROSS-POST CONSISTENCY LOCK (NON-NEGOTIABLE — HARD FAIL IF BROKEN): '
      'Every new piece of this brand MUST match prior posts of the same brand as one series. '
      'Keep IDENTICAL across posts: mascot wardrobe and proportions, human role wardrobes, '
      'casting ages, logo treatment (transparent cutout, no plate), palette, and relative '
      'scale of mascot vs humans. '
      'FORBIDDEN between posts: reinventing outfits, recoloring the mascot, changing mascot '
      'height/scale, swapping caregiver uniform style, aging the care recipient younger, '
      'or inventing a new logo backing. '
      'If a still/reference from this brand series exists, treat it as the style lock '
      'for IDENTITY only — NOT as a license to clone the same room/pose/composition. '
      'SCENE VARIETY (HARD FAIL IF CLONED): each tip MUST change room/zone, camera angle, '
      'and hero prop. FORBIDDEN default loop: always the same cream living-room armchair '
      'group portrait with mascot pointing. Same wardrobe ≠ same living-room template.';

  static const crossPostConsistencyLockPt =
      'LOCK DE CONSISTÊNCIA ENTRE POSTS (FALHA GRAVE): cada peça nova da marca deve '
      'combinar com os posts anteriores da mesma marca como uma série. '
      'Mantenha idênticos: roupa/proporção do mascote, uniforme dos profissionais, '
      'idade do cast, tratamento do logo e escala relativa. '
      'Proibido reinventar look, altura do mascote ou uniforme de um post para o outro. '
      'VARIAR CENA: cada dica muda cômodo/ângulo/prop. Proibido repetir sempre a mesma '
      'sala creme com poltrona e pose de retrato.';

  /// Still: linguagem simples — sem jargão técnico na arte nem inventado na cena.
  /// Still: plain language — no technical jargon on art or invented in the scene.
  static const plainLanguageStillLockEn =
      'PLAIN LANGUAGE STILL LOCK (NON-NEGOTIABLE — HARD FAIL): '
      'On-image copy and visible scene language MUST be everyday Brazilian Portuguese '
      'anyone can understand in one glance. '
      'FORBIDDEN on the still (text, labels, UI mockups, props, screens, watermarks): '
      'technical jargon, product/engineering terms, API/pipeline names, English acronyms '
      '(e.g. I2V, Veo, ffmpeg, SaaS, B2B as on-art text, MVP, CTA, CDN, LLM, prompt, '
      'kit, Style Reference, ImagineArt, Cursor, Publisher), dashboards with code/metrics, '
      '“how the tool works” explanations, ambiguous clever lines '
      '(e.g. “nunca entre vocês dois”), or muddling family+caregiver in one unclear phrase. '
      'If both roles appear, name them plainly (Família / cuidador / idoso). '
      'If the brief needs a benefit, say it in plain human words — never as tech vocabulary. '
      'Pipeline/engine instructions in this prompt are for the renderer only — '
      'NEVER print them into the image.';

  static const plainLanguageStillLockPt =
      'LOCK LINGUAGEM SIMPLES NO STILL (FALHA GRAVE): '
      'texto na arte e linguagem visível da cena = português do dia a dia, '
      'entendível de relance. '
      'Proibido no still: jargão técnico, termos de produto/engenharia, siglas em inglês, '
      'nomes de pipeline/API, telas com código/métricas ou “como a ferramenta funciona”; '
      'frases ambíguas (“nunca entre vocês dois”) ou misturar família e cuidador '
      'numa frase sem nomear cada um. '
      'Benefício em palavras humanas — nunca vocabulário técnico.';

  /// Travamento de pessoas: casting BR comercial claro/médio — sem etnia “diversidade default” da IA.
  /// People lock: light/medium BR commercial casting — no AI “diversity default” ethnicity.
  static const castingLockEn =
      'CASTING LOCK (NON-NEGOTIABLE): Any human people in the scene MUST read as '
      'light-to-medium skin Brazilian commercial casting '
      '(Southern European / Latin features common in mainstream Brazilian advertising; '
      'straight or soft-wavy hair). '
      'FORBIDDEN unless the briefing explicitly asks: Black / Afro-Brazilian / African-featured people, '
      'dark-skin “diversity casting”, Indigenous phenotype as default, '
      'Korean, K-pop, East-Asian default faces, anime-idol look, '
      'Chinese/Japanese stock beauty defaults, or any ethnicity/phenotype the brief did not request. '
      'Do NOT invent diversity casting, minority ethnicity extras, nationality, or “pretty default” faces — '
      'match the locked light/medium BR series look. '
      'Mascot Anjelino/Lino stays the official character design (not a Korean child substitute).';

  /// Altura alvo do Anjelino vs adultos (~1,50 m — HARD FAIL se violar).
  /// Anjelino target height vs adults (~1.50 m — HARD FAIL if broken).
  static const linoSizeLockEn =
      'LINO SIZE LOCK (HARD FAIL — PREMISE): Anjelino/Lino is approximately 1.50 meters tall '
      '(target 145–155 cm) — short teen / small adult, NOT a toddler and NOT a giant. '
      'SCALE CHECK (same ground plane, similar distance to camera as the humans): '
      'top of Lino\'s head MUST align with adult SHOULDER / lower chin '
      '(clavicle–collar band on a ~1.65–1.70 m caregiver). '
      'Physics: 1.50 m next to 1.70 m reaches the shoulder/chin — NEVER mid-chest. '
      'If his head only reaches adult mid-chest, waist, hip, or knee → TOO SMALL (fail). '
      'If his head reaches adult eyes / crown or he looks full adult-sized → TOO BIG (fail). '
      'Rough visual: Lino ≈ 88–90% of a 1.65–1.70 m caregiver\'s height. '
      'This EXACT scale must hold in EVERY Angel\'s Care post — never grow or shrink Lino. '
      'FORBIDDEN: toddler/dwarf Lino; chest-high / waist-high Lino; giant Lino; '
      'adult-sized Lino; forced-perspective foreground inflate/shrink; '
      'Lino closer/farther than humans just to fake scale.';

  static const linoSizeLockPt =
      'PREMISSA ALTURA LINO (FALHA GRAVE): Anjelino mede cerca de 1,50 m '
      '(alvo 145–155 cm) — adolescente baixo / adulto baixo, NÃO bebê e NÃO gigante. '
      'CHECAGEM (mesmo plano de chão, distância de câmera parecida com os humanos): '
      'topo da cabeça do Lino NA ALTURA DO OMBRO / QUEIXO do adulto '
      '(faixa clavícula–gola de um cuidador ~1,65–1,70 m). '
      'Física: 1,50 m ao lado de 1,70 m chega no ombro/queixo — NUNCA no meio do peito. '
      'Se a cabeça só chega no peito/cintura/joelho → PEQUENO DEMAIS (falha). '
      'Se chega nos olhos / topo da cabeça do adulto ou parece adulto → GRANDE DEMAIS (falha). '
      'A MESMA escala em TODOS os posts AC. '
      'Proibido Lino anãozinho (peito/cintura), Lino gigante ou perspectiva forçada.';

  /// Roupa fixa do Anjelino (mesmo look em todos os posts).
  /// Fixed Anjelino wardrobe (same look in every post).
  static const linoWardrobeLockEn =
      'LINO WARDROBE LOCK (NON-NEGOTIABLE — SAME IN EVERY POST): Anjelino ALWAYS wears '
      'orange hoodie with AC logo, light denim jeans, white sneakers; small glowing golden wings; '
      'amber eyes; chestnut wavy hair. Style Reference only — never recolor, never swap outfit, '
      'never add jackets/hats/extra accessories, never remove wings. '
      'NO extra halo/auréola above the head — only official wings.';

  static const linoWardrobeLockPt =
      'LOCK ROUPA LINO (NÃO NEGOCIÁVEL — IGUAL EM TODO POST): sempre moletom laranja com '
      'logo AC, jeans claro, tênis branco; asas douradas pequenas; olhos âmbar; cabelo castanho '
      'ondulado. Só Style Reference — sem trocar roupa, cor ou acessórios. Sem auréola extra.';

  /// Mascote GAT v3 oficial (matrizes aprovadas — espelho Angelino).
  /// Official GAT mascot v3 (approved matrices — Angelino mirror).
  static const gatMascotLockEn =
      'GAT MASCOT LOCK (NON-NEGOTIABLE — v3 APPROVED): When the official Gadget Apps '
      'mascot is ON, use ONLY Style Reference to the approved kit matrices '
      '(mascote_oficial / mascote_gat_transparent / ambiente bokeh / logo / 9x16). '
      'Look: simple white rounded body; black visor with two horizontal orange eye bars; '
      'orange joint rings; official GAT rocket mark on chest; thin white hover tray with '
      'orange rim; no legs. Full body always visible (head + tray) with safe margin — '
      'never crop. SAME proportions every GAT post (~45–55% height on 1:1 when hero). '
      'FORBIDDEN: redesign; old modular multi-part robot; Angelino; cropping head/tray; '
      'extra head halo; inventing a new mascot.';

  static const gatMascotLockPt =
      'LOCK MASCOTE GAT (NÃO NEGOCIÁVEL — v3 APROVADO): com mascote ligado, usar só '
      'Style Reference das matrizes oficiais (alpha / bokeh / logo / 9x16). '
      'Look: corpo branco simples; viseira preta com dois olhos laranja; foguete oficial '
      'GAT no peito; bandeja hover com aro laranja. Corpo inteiro (cabeça + bandeja) '
      'com margem — sem cortar. Mesmas proporções em todos os posts. '
      'Proibido redesenhar, robô modular antigo, Angelino ou cortar a figura.';

  /// Em fundo laranja, a logomarca GAT do canto deve ser branca.
  /// On orange backgrounds, the corner GAT wordmark must be white.
  static const gatLogoOnOrangeLockEn =
      'GAT LOGO ON ORANGE LOCK: If the frame keeps the Gadget Apps wordmark/rocket mark '
      'as a corner brand logo on an orange / cream→orange ambient matrix, that logo MUST '
      'be WHITE (not orange-on-orange). The rocket printed on the mascot chest stays the '
      'official orange mark on the white body.';

  static const gatLogoOnOrangeLockPt =
      'LOCK LOGO GAT EM LARANJA: se a matriz ambientar a logomarca no canto sobre fundo '
      'laranja / creme→laranja, a logo do canto deve ser BRANCA (não laranja no laranja). '
      'O foguete no peito do mascote permanece laranja oficial no corpo branco.';

  /// Uniforme fixo do cuidador profissional AC.
  /// Fixed professional caregiver uniform for AC.
  static const caregiverUniformLockEn =
      'CAREGIVER UNIFORM LOOK LOCK (NON-NEGOTIABLE — SAME IN EVERY POST): '
      'the professional caregiver ALWAYS wears the same identifiable caregiver work uniform: '
      'solid light-blue or white scrub top (or branded caregiver polo) + matching scrub pants '
      'or dark tailored work trousers; closed sneakers or work shoes; optional name badge. '
      'FORBIDDEN: jeans, home clothes, fashion styling, hospital white coat as hero look, '
      'scrubs of random unrelated colors that change every post, party clothes. '
      'Keep this uniform consistent across the Angel\'s Care series.';

  static const caregiverUniformLockPt =
      'LOCK UNIFORME DO CUIDADOR (NÃO NEGOCIÁVEL — IGUAL EM TODO POST): '
      'sempre scrub/polo claro de cuidador + calça de trabalho; tênis fechado. '
      'Proibido jeans, roupa de casa, jaleco hospitalar de herói, look fashion ou '
      'cores aleatórias que mudam de post para post.';

  /// Idade do assistido (80+).
  /// Care recipient age (80+).
  static const assistidoAgeLockEn =
      'AGE LOCK (NON-NEGOTIABLE — HARD FAIL): the care recipient (assistido) MUST appear '
      '80+ years old in EVERY Angel\'s Care post — gray/white hair, clearly aged facial skin, '
      'senior posture. FORBIDDEN: middle-aged, “young elderly”, 50–75 look, or aging them '
      'younger than prior posts. Never invent a younger assistido between posts.';

  static const assistidoAgeLockPt =
      'LOCK IDADE ASSISTIDO (FALHA GRAVE): aparência 80+ em TODO post AC '
      '(cabelo grisalho/branco, pele envelhecida, postura sênior). '
      'Proibido aspecto de 50–75 ou rejuvenescimento entre posts.';

  /// A IA executa; não decide. Tudo fora do brief/kit é proibido inventar.
  /// AI executes; does not decide. Anything outside brief/kit must not be invented.
  static const noAutonomousDecisionsEn =
      'EXECUTION-ONLY MODE (NON-NEGOTIABLE): You are a renderer, not a creative director. '
      'Do NOT invent or “improve” decisions that the Publisher already fixed. '
      'LOCKED by Publisher (obey exactly): brand, palette, logo/mascot, editorial line, '
      'on-image PT-BR quotes, audience, scene/composition notes, casting, wardrobes, '
      'mascot scale, format/aspect, and ImagineArt pipeline steps. '
      'IF SOMETHING IS NOT SPECIFIED: leave it simple/neutral — do NOT invent '
      'ethnicity, diversity casting, Black/Afro extras, country vibes, celebrity lookalikes, '
      'extra products, extra logos, '
      'extra UI screens, medical claims, prices, URLs, QR codes, watermarks, '
      'English slogans, unrelated props, or a second story. '
      'When unsure, prefer emptiness/negative space over guessing.';

  /// Logo transparente com margem mínima.
  /// Transparent logo with minimum margin.
  static const logoHardLockEn =
      'LOGO HARD LOCK (NON-NEGOTIABLE): official transparent cutout only — never on a '
      'white card, pill, badge plate, or solid backing. Default zone top-left with ≥6% '
      'frame margin from edges. Never cover faces, mascot head, or on-image text. '
      'Never recolor, distort, or reinvent the mark between posts.';

  /// Prefácio curto no topo — locks longos ficam 1× no BRAND IDENTITY.
  /// Short top preamble — long locks live once in BRAND IDENTITY.
  static String promptPreambleEn(PostBrand brand) {
    return '''
$statementEn

$noAutonomousDecisionsEn

$castingLockEn

$plainLanguageStillLockEn

THIS PIECE IS ONLY FOR: ${brand.label}.
Do not use colors, logos, mascots, wardrobe, or tone from any other brand.
Obey BRAND IDENTITY + SCENE DIRECTION below (stated once) — do not reinvent identity.
'''.trim();
  }

  /// Negativos compactos só da marca ativa (sem misturar AC/GAT/DS).
  /// Compact negatives for the active brand only (no AC/GAT/DS mix).
  static String negativesEn({
    required PostBrand brand,
    required bool mascotOn,
  }) {
    final common = <String>[
      'One composition, one focus; safe margin for the official logo.',
      'Colors strictly from the BRAND IDENTITY palette above.',
      'No elements from another ecosystem brand.',
      'Do not invent mascot, logo, or typography outside the kit.',
      'Follow the listed ImagineArt pipeline strictly.',
      'Match prior posts of this brand (series): wardrobe, mascot scale, logo, casting ages.',
      'Text never covers faces or the main interaction; logo never covers text or mascot face.',
      'If the frame is tight: remove props first, never compress people.',
      'PLAIN LANGUAGE: no technical jargon, English acronyms, or pipeline/tool names on the still; NEVER write the abbreviation "IA" or "IAs" — always write "Inteligência Artificial" in full.',
      'FOOTER GRADIENT LOCK (HARD FAIL): full-bleed scene melting into the lower typography footer via a smooth, gradual vertical alpha gradient — NEVER a sharp straight horizontal razor-cut line or solid rectangular banner slicing props/people.',
      'DEVICE SCREEN BAN (HARD FAIL): NEVER show the front screen or UI of any phone, tablet, or laptop to the camera — show ONLY the matte rear case / back cover of a smartphone in hand (or outer back lid of an open laptop), screen 100% hidden from viewer; NEVER prop a tablet/iPad on a table stand; ZERO fake app icons/tiles/cards.',
    ];
    switch (brand) {
      case PostBrand.angelsCare:
        common.addAll([
          'Cast by audience: family tip = family+elderly (no scrub); '
              'caregiver tip = pro+elderly (no family); bridge = trio with no family↔pro touch.',
          'When caregiver is in cast: fixed scrub/polo uniform every post.',
          'Care recipient: clearly 80+ every post.',
          'Cast ceiling: at most 3 humans + Lino; never invent extras outside the audience cast.',
          'Bridge TOUCH: ZERO contact family↔professional; affection only with the 80+ recipient.',
          // App = quadro automatizado — still/cena não vendem cartaz na parede.
          // App = automated board — still/scene must not sell a wall chart.
          'APP LOCK (HARD FAIL): for rotina/agenda/papéis família+cuidador, the hero tool is '
              'the Angel\'s Care app on a smartphone held in hand (seen ONLY from its rear back '
              'cover — screen 100% hidden from the camera, NEVER a tablet on a stand, NEVER '
              'visible screen/icons). FORBIDDEN as the tip solution: '
              'cork/magnetic wall board, fridge paper chart, printed two-column chore list sold '
              'as “install on the wall”. Physical board may appear only as metaphor that the '
              'APP replaces — never as the instruction to hang a chart.',
          if (mascotOn)
            'Lino ON: ~1.50 m (head at adult SHOULDER/chin — not mid-chest toddler, not adult giant), '
                'fixed orange-hoodie wardrobe, grounded gesture — never flying.',
          if (!mascotOn) 'Lino/Anjelino OFF — do not insert the mascot.',
        ]);
      case PostBrand.gadgetApps:
        common.addAll([
          'B2B professionals only when humans appear (blazer/polo — no AC scrubs, no DS apron).',
          if (mascotOn)
            'GAT mascot v3 ON: approved matrices only; full body+tray visible; '
                'corner logo WHITE on orange ambient.',
          if (!mascotOn) 'Official GAT mascot OFF — do not invent a robot hero.',
          'FORBIDDEN: Anjelino/Lino or Angel\'s Care caregiving scenes.',
        ]);
      case PostBrand.diariaSegura:
        common.addAll([
          'Sky-blue + canary-yellow illustrated home/neighborhood only.',
          'Diarista wardrobe family consistent across posts (apron/solid practical top).',
          'House-shield + split wordmark (Diária navy / Segura sky) as transparent cutout.',
          if (mascotOn)
            'DS mascot ON: Style Reference from official kit only; same scale/look '
                'across posts; grounded in the scene — never invent a new character.',
          if (!mascotOn) 'Official DS mascot OFF — do not invent a DS mascot hero.',
          'FORBIDDEN: Angel\'s Care orange caregiving look; GAT rocket/mascot.',
        ]);
    }
    return common.map((e) => '- $e').join('\n');
  }

  /// Texto curto para UI (fila/detalhe/solicitação).
  /// Short copy for UI (queue/detail/request).
  static const uiBannerPt =
      'Regra de ouro: identidade e contexto da marca em todo post e toda geração. '
      'Sem misturar AC / GAT / DS. Série visual consistente (roupa, escala, logo). '
      'Pessoas = casting BR comercial pele clara/média (sem etnia minoritária default). '
      'Still: linguagem simples — sem jargão técnico na arte. '
      'Lino (AC): ~1,50 m (cabeça no ombro/queixo do adulto; sem peito/anãozinho nem gigante); mesma roupa. '
      'Cuidador: uniforme fixo. Assistido: 80+. '
      'GAT mascote v3: matrizes oficiais; logo de canto branca em fundo laranja.';
}
