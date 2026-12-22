import 'creative_brief.dart';

/// Lente editorial da dica AC: para quem a mensagem fala primeiro.
/// AC tip editorial lens: who the message addresses first.
enum AngelsCareTipLens {
  /// Família / contratante — como acompanhar, alinhar e cuidar em casa.
  /// Family / contractor — how to follow, align and care at home.
  family,

  /// Cuidador profissional — método, comunicação e técnica no plantão.
  /// Professional caregiver — method, communication and technique on duty.
  caregiver,

  /// Os dois juntos — ponte família ↔ profissional.
  /// Both together — family ↔ professional bridge.
  both,
}

/// Tema de dica AC (gancho na arte + objetivo + narração).
/// AC tip theme (on-art hook + objective + narration).
class AngelsCareTipTheme {
  const AngelsCareTipTheme({
    required this.id,
    required this.lens,
    required this.audience,
    required this.hookOnArt,
    required this.supportOnArt,
    required this.objective,
    required this.narration,
    required this.captionSeedHint,
    required this.sceneContextEn,
    this.conceptCluster = '',
    this.fixedCaption,
  });

  final String id;
  final AngelsCareTipLens lens;
  final PieceAudience audience;
  final String hookOnArt;
  final String supportOnArt;
  final String objective;
  final String narration;

  /// Dica para o banco/Gemini escolher ângulo na legenda.
  /// Hint so the bank/Gemini picks the caption angle.
  final String captionSeedHint;

  /// Ação visual obrigatória da cena (EN) — ilustra a dica, não pose genérica.
  /// Mandatory scene visual beat (EN) — illustrates the tip, not a generic pose.
  final String sceneContextEn;

  /// Cluster visual/semântico (evita repetir o mesmo assunto em lentes vizinhas).
  /// Visual/semantic cluster (avoids repeating the same topic across adjacent lenses).
  final String conceptCluster;

  /// Legenda oficial pronta (posts de funcionalidade). Null = IA escreve a legenda.
  /// Ready official caption (feature posts). Null = AI writes the caption.
  final String? fixedCaption;
}

/// Estratégia AC: rotaciona dicas para família e para profissionais na semana.
/// AC strategy: rotates tips for family and for professionals across the week.
///
/// Regra da semana (3 posts Meta): 1 família · 1 profissional · 1 ponte (both).
/// Weekly rule (3 Meta posts): 1 family · 1 professional · 1 bridge (both).
abstract final class AngelsCareTipStrategy {
  static const themes = <AngelsCareTipTheme>[
    // —— Família ——
    AngelsCareTipTheme(
      id: 'ac_fam_comunicar',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      conceptCluster: 'aviso_gesto',
      hookOnArt: 'Antes de cuidar, avise.',
      supportOnArt: 'Uma frase calma muda o dia.',
      objective:
          'Orientar a FAMÍLIA (filho, neto, contratante) a avisar com calma '
          'cada gesto de cuidado em casa — sem tom de plantão profissional.',
      narration:
          'Família: em casa, antes do banho ou da troca, diga com carinho '
          'o que vem a seguir. Essa frase simples devolve segurança a quem você ama.',
      captionSeedHint: 'dica para a família avisar com carinho o próximo gesto em casa',
      sceneContextEn:
          'LOCATION: bathroom doorway / washbasin area (NOT the cream living-room armchair). '
          'Professional caregiver in scrub stands NEXT TO 80+ with a gentle care-touch '
          '(hand on arm), calm reassuring look and a soft open-palm gesture toward the washbasin '
          'before the care step (mouth CLOSED — no speech); '
          'family member if present stands ASIDE observing — NO care-touch. '
          'Lino (if ON) mirrors the cue — not a living-room group smile. '
          'HARD FAIL: family as the person holding/guiding the elderly.',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_rotina',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      conceptCluster: 'agenda_rotina',
      hookOnArt: 'Rotina no app.',
      supportOnArt: 'Casa mais calma — horário e responsável claros.',
      objective:
          'Ensinar a FAMÍLIA a colocar remédio, refeição e descanso '
          'na agenda do Angel\'s Care — o app é o quadro de rotina automatizado, '
          'não um cartaz na parede.',
      narration:
          'Família: horário fixo para remédio, refeição e descanso não é rigidez — '
          'é segurança emocional. Marque no Angel\'s Care quem faz o quê.',
      captionSeedHint:
          'dica: organizar rotina no app Angel\'s Care (substitui quadro na parede)',
      sceneContextEn:
          'LOCATION: sunlit kitchen / dining table (front-3/4 shot of the people — NO cork wall '
          'board, NO tablet on a stand). Professional caregiver in scrub beside 80+ holds a '
          'smartphone naturally in hand with ONLY THE MATTE REAR CASE / BACK COVER visible to '
          'the camera (front screen faces the caregiver only, 100% hidden from the camera lens — '
          'ZERO visible screen or UI); family if present observes aside — NO care-touch. '
          'Lino (if ON) rests a hand on the table. '
          'HARD FAIL: visible phone/tablet screen or fake app icons; wall chart; family as caregiver.',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_queda',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      conceptCluster: 'queda_seguranca',
      hookOnArt: 'Caminho livre à noite.',
      supportOnArt: 'Luz suave, chinelo firme, sem tapete solto.',
      objective:
          'Alertar a FAMÍLIA (sem alarmismo) a preparar o trajeto noturno em casa '
          'para reduzir risco de queda do assistido 80+.',
      narration:
          'Família: uma volta de dois minutos no quarto e no corredor — '
          'luz, chinelo antiderrapante e nenhum tapete solto — evita susto na madrugada.',
      captionSeedHint: 'dica para a família prevenir queda em casa',
      sceneContextEn:
          'LOCATION: bedroom→bathroom night hallway (dim night light). '
          'Firm slippers by bed, loose rug removed; professional caregiver in scrub '
          'beside 80+ checking the path (care-touch); family if present observes aside. '
          'Lino (if ON) helps clear the way — NOT a bright living-room portrait. '
          'HARD FAIL: family as the person guiding/holding the elderly.',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_escuta',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      conceptCluster: 'escuta_memoria',
      hookOnArt: 'Se repetir a história, escute de novo.',
      supportOnArt: 'Ouvir importa mais que corrigir.',
      objective:
          'Orientar a FAMÍLIA a escutar com paciência quando a pessoa 80+ '
          'repete a mesma história — vínculo antes de correção.',
      narration:
          'Família: corrigir cada detalhe vira briga. Escutar de novo, '
          'com calma, protege o vínculo que o remédio não reconstrói.',
      captionSeedHint: 'dica para a família escutar com paciência',
      sceneContextEn:
          'LOCATION: bedroom edge / bedside chairs (close two-shot). '
          '80+ sharing a memory with gentle hand gestures (mouth CLOSED — no speech); professional '
          'caregiver in scrub seated/standing NEXT TO them listening with open posture and a soft '
          'nod (care presence); family if present observes aside '
          'without care-touch (no correcting finger). '
          'Lino (if ON) sits quietly listening — NOT the living-room group template. '
          'HARD FAIL: family as the primary listener holding/caring for the elderly.',
    ),

    // —— Profissional ——
    AngelsCareTipTheme(
      id: 'ac_pro_comunicar',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      conceptCluster: 'aviso_gesto',
      hookOnArt: 'Antes de agir, diga o que vem.',
      supportOnArt: 'Uma frase calma reduz o medo no cuidado.',
      objective:
          'Treinar o CUIDADOR PROFISSIONAL a avisar cada cuidado '
          '(banho, transferência, troca) em voz baixa, uma frase por vez.',
      narration:
          'Cuidador profissional: antes de molhar o cabelo ou transferir, '
          'diga o que vem. Falar com calma ajuda a pessoa a aceitar o cuidado.',
      captionSeedHint:
          'dica simples: antes de cuidar, diga o que vai fazer',
      sceneContextEn:
          'LOCATION: beside the bed / transfer belt moment (care action, not sofa portrait). '
          'Caregiver in scrub makes calm eye contact with 80+ and a small open-palm gesture '
          'toward the next step before acting (mouth CLOSED — no speech); '
          'Lino (if ON) mirrors the calm cue — gentle pre-care beat.',
    ),
    AngelsCareTipTheme(
      id: 'ac_pro_registro',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      conceptCluster: 'agenda_rotina',
      hookOnArt: 'Cumpriu? Marque como feito.',
      supportOnArt: 'A família vê na agenda o que já foi feito.',
      objective:
          'Orientar o CUIDADOR PROFISSIONAL a marcar cada tarefa como feita na agenda '
          'do Angel\'s Care assim que cumprir — o contratante acompanha o que já foi feito. '
          'O app NÃO tem diário de ocorrências nem registro de humor/apetite.',
      narration:
          'Cuidador profissional: cumpriu a tarefa, marque como feita na agenda do app. '
          'A família vê o que já foi feito.',
      captionSeedHint:
          'dica cuidador: marcar a tarefa como feita na agenda do app Angel\'s Care',
      sceneContextEn:
          'LOCATION: small entry table / kitchen counter right after a care task (front-3/4 shot '
          'of the caregiver — NOT sofa portrait, NO paper notebook, NO tablet). '
          'ONE caregiver in scrub holds a smartphone in hand checking off the routine, with ONLY '
          'THE BACK COVER / REAR SHELL of the phone visible to the camera (front screen faces the '
          'caregiver, 100% hidden from the camera lens — ZERO visible UI/screen); '
          'Lino (if ON) beside the counter. HARD FAIL: visible phone screen; paper notebook.',
    ),
    AngelsCareTipTheme(
      id: 'ac_pro_uniforme',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      conceptCluster: 'uniforme_mobilidade',
      hookOnArt: 'O mesmo uniforme gera confiança.',
      supportOnArt: 'Quem cuida fica fácil de reconhecer.',
      objective:
          'Reforçar para o CUIDADOR PROFISSIONAL que o uniforme estável '
          '(scrub/polo claro) ajuda a pessoa 80+ e a família a reconhecer quem cuida.',
      narration:
          'Cuidador profissional: o mesmo uniforme de trabalho em todo plantão '
          'ajuda a pessoa 80+ a reconhecer quem cuida — e a família a confiar.',
      captionSeedHint: 'dica simples sobre uniforme do cuidador',
      sceneContextEn:
          'LOCATION: assisting 80+ standing near a walker in the corridor (action shot). '
          'Caregiver in consistent light scrub/polo; uniform is the proof of method; '
          'Lino (if ON) beside them — NOT a casual living-room outfit portrait.',
    ),
    AngelsCareTipTheme(
      id: 'ac_pro_hidratacao',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      conceptCluster: 'hidratacao',
      hookOnArt: 'Ofereça água em goles.',
      supportOnArt: 'Não espere a sede aparecer.',
      objective:
          'Dar ao CUIDADOR PROFISSIONAL um jeito simples de oferecer água '
          'ao longo do plantão (ao acordar, após remédio, à tarde).',
      narration:
          'Cuidador profissional: muita gente 80+ sente menos sede. '
          'Ofereça goles pequenos em intervalos — ao acordar, após remédio, à tarde.',
      captionSeedHint: 'dica simples de água para o cuidador',
      sceneContextEn:
          'LOCATION: bright sunroom / garden veranda table with morning breeze and plants '
          '(NOT bedroom bedside, NOT dark living room). '
          'Caregiver in scrub offering a small clear glass of water to 80+ (calm sip); '
          'Lino (if ON) steadies the pitcher on the table — hydration beat.',
    ),

    // —— Ponte família + profissional ——
    AngelsCareTipTheme(
      id: 'ac_both_alinhar',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      conceptCluster: 'alinhamento_preferencias',
      hookOnArt: 'Alinhem o que já funciona.',
      supportOnArt: 'Família e profissional no mesmo combinado.',
      objective:
          'Mostrar FAMÍLIA e CUIDADOR PROFISSIONAL alinhando horários, medos '
          'e preferências — um só método, sem improviso.',
      narration:
          'Família e cuidador: alinhem o que já funciona em casa — horários, '
          'preferências e o que evita irritação. O combinado precisa ser o mesmo.',
      captionSeedHint:
          'dica de alinhamento família+cuidador na agenda do app Angel\'s Care',
      sceneContextEn:
          'LOCATION: airy sunlit veranda / balcony nook on the first day of a shift '
          '(front-3/4 shot — NOT dining-table paper meeting, NOT cork wall board, NO tablet). '
          'Family member and caregiver in scrub stand with a clear respectful gap aligning '
          'daily preferences while caregiver holds a smartphone with ONLY THE BACK COVER visible '
          'to the camera (front screen 100% hidden from the camera lens); 80+ enjoys tea in a '
          'rattan chair nearby; Lino (if ON) rests a hand on the chair/railing. '
          'HARD FAIL: visible phone/tablet screen or fake app UI.',
    ),
    AngelsCareTipTheme(
      id: 'ac_both_quadro',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      conceptCluster: 'agenda_rotina',
      hookOnArt: 'Uma agenda. Dois papéis.',
      supportOnArt: 'Rotina no app — cuidado contínuo.',
      objective:
          'Propor que FAMÍLIA e PROFISSIONAL atualizem juntos a agenda do '
          'Angel\'s Care — o app é o quadro de rotina automatizado (não parede). '
          'Responsabilidade clara para cada um no mesmo lugar digital.',
      narration:
          'Família e profissional: uma agenda só no Angel\'s Care. '
          'Horário, o quê e quem é responsável ficam no app, não no quadro da parede. '
          'Atualizem juntos.',
      captionSeedHint:
          'dica: rotina compartilhada no app Angel\'s Care '
          '(app = quadro automatizado; NUNCA recomendar quadro na parede)',
      sceneContextEn:
          'LOCATION: warm sunlit dining table / kitchen counter (front-3/4 shot of the people — '
          'NO tablet propped on the table, NO cork/magnetic wall board, NO paper chart). '
          'Caregiver in scrub beside 80+ and family member across with a respectful gap each hold '
          'their own smartphone in hand with ONLY THE MATTE REAR CASE / BACK COVER visible to the '
          'camera (front screen faces each person\'s eyes, 100% HIDDEN from the camera lens — '
          'ZERO visible screen, tiles, or icons). Lino (if ON) stands beside the table. '
          'HARD FAIL: tablet on a stand facing the viewer; visible phone/tablet screen or fake UI; '
          'cork/magnetic wall board as the tip solution.',
    ),
    // Passagem de plantão: 2 CUIDADORES (quem sai → quem entra). Não é cena família+cuidador.
    // Shift handoff: 2 CAREGIVERS (outgoing → incoming). Not a family+caregiver scene.
    AngelsCareTipTheme(
      id: 'ac_both_respeito',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      conceptCluster: 'plantao',
      hookOnArt: 'Na troca de plantão, passe o que aconteceu.',
      supportOnArt: 'O próximo cuidador precisa saber.',
      objective:
          'Orientar CUIDADORES PROFISSIONAIS na passagem de plantão: quem sai '
          'conta para quem entra — refeição, sono, humor e o que precisa atenção.',
      narration:
          'Cuidador: na troca de plantão, diga ao colega o que aconteceu — '
          'refeição, sono, humor e o que precisa atenção. Sem achismo no próximo turno.',
      captionSeedHint:
          'dica de passagem de plantão entre dois cuidadores profissionais',
      sceneContextEn:
          'LOCATION: home entry foyer / front-door area at shift change '
          '(bags/keys on a side table — NOT the cream living-room armchair portrait). '
          'Camera: medium shot, slight side angle on TWO caregivers only as the handoff pair. '
          'SAME light scrub/polo uniform; outgoing gestures at a blank notebook; incoming '
          'looks and nods (both mouths CLOSED — no speech). '
          '80+ may appear FAR in soft background through a doorway — secondary, not hugged. '
          'FORBIDDEN: family in the handoff pair; family hand on elder shoulder as hero; '
          'ONLY one caregiver with family; recycling the living-room group template. '
          'Lino (if ON) between the two caregivers as handoff cue; ~1.50 m — '
          'head at caregiver SHOULDER/chin on same floor (NOT mid-chest toddler, NOT adult giant). '
          'Visible gap — no hug.',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_remedio',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      conceptCluster: 'remedio',
      hookOnArt: 'Remédio no horário.',
      supportOnArt: 'Crie o lembrete na agenda do app.',
      objective:
          'Orientar a FAMÍLIA a criar na Agenda Inteligente do Angel\'s Care uma tarefa '
          'com o horário do remédio (pode repetir todo dia) — o app avisa antes da hora. '
          'O app NÃO tem registro de "quem deu e quando" — não prometer isso.',
      narration:
          'Família: remédio no horário. Crie uma tarefa na agenda do Angel\'s Care, '
          'repita todo dia, e o app avisa antes da hora.',
      captionSeedHint:
          'dica família: lembrete do remédio na Agenda Inteligente do app, repetindo '
          'todo dia (sem registro de quem deu)',
      sceneContextEn:
          'LOCATION: kitchen counter / dining table with a closed pill box and water glass '
          '(front-3/4 shot — NO tablet on stand, NO paper wall chart). Caregiver in scrub beside '
          '80+; family member aside holds a smartphone in hand setting the daily reminder with '
          'ONLY THE MATTE REAR CASE / BACK COVER of the phone visible to the camera (front screen '
          '100% hidden from the camera lens — ZERO visible UI, icons, or text). '
          'HARD FAIL: visible phone/tablet screen; paper medicine chart on the wall.',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_presenca',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      conceptCluster: 'presenca_pausa',
      hookOnArt: 'Presença calma vale mais.',
      supportOnArt: 'Sentar perto já transmite segurança.',
      objective:
          'Lembrar a FAMÍLIA que presença calma ao lado da pessoa 80+ reduz ansiedade.',
      narration:
          'Família: presença calma vale mais. Sentar perto já transmite segurança.',
      captionSeedHint: 'dica família: presença calma ao lado',
      sceneContextEn:
          'LOCATION: sunlit garden veranda / window reading nook with potted plants '
          '(NOT bedroom bedside, NOT crowded living-room group smile). '
          'Caregiver in scrub gently beside 80+ enjoying quiet afternoon light; '
          'family member sits nearby in calm company (no care-touch).',
    ),
    AngelsCareTipTheme(
      id: 'ac_pro_toque',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      conceptCluster: 'mobilidade_apoio',
      hookOnArt: 'Toque com intenção.',
      supportOnArt: 'Avise, aproxime a mão, só então ajude.',
      objective:
          'Treinar o CUIDADOR a combinar aviso verbal + apoio firme antes de ajudar a levantar.',
      narration:
          'Cuidador: toque com intenção. Avise, aproxime a mão, só então ajude.',
      captionSeedHint: 'dica cuidador: apoio anunciado ao levantar',
      sceneContextEn:
          'LOCATION: bright garden porch / sunlit corridor handrail during a morning walk '
          '(NOT bedroom bedside). Caregiver in scrub offers steady forearm support '
          'after calm eye contact so 80+ stands safely — clear movement beat.',
    ),
    AngelsCareTipTheme(
      id: 'ac_pro_humor',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      conceptCluster: 'avisos_push',
      hookOnArt: 'Deixe o app avisar.',
      supportOnArt: 'A agenda lembra cada tarefa antes da hora.',
      objective:
          'Orientar o CUIDADOR a confiar nos avisos da agenda do Angel\'s Care: '
          'o app avisa uns minutos antes de cada tarefa e mostra em vermelho a que atrasou. '
          'O app NÃO tem registro de humor/apetite.',
      narration:
          'Cuidador: deixe o app avisar. A agenda lembra cada tarefa antes da hora '
          'e mostra o que ficou atrasado.',
      captionSeedHint: 'dica cuidador: avisos da agenda do app antes de cada tarefa',
      sceneContextEn:
          'LOCATION: bright residential hallway / sideboard with wall clock during the shift '
          '(front-3/4 shot — NO tablet, NO paper notebook); caregiver in scrub stays beside the '
          '80+ and glances calmly at a smartphone held in hand with ONLY THE REAR CASE / BACK '
          'COVER visible to the camera (front screen 100% hidden from the camera lens — ZERO '
          'visible UI or cards). HARD FAIL: visible phone screen; paper notebook as tip.',
    ),
    AngelsCareTipTheme(
      id: 'ac_both_combinado',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      conceptCluster: 'chat_conversa',
      hookOnArt: 'Mudou algo? Avise no chat.',
      supportOnArt: 'Família e cuidador alinhados na hora.',
      objective:
          'Orientar FAMÍLIA e CUIDADOR PROFISSIONAL a avisarem mudanças na hora pelo '
          'chat do app Angel\'s Care — sem deixar recado solto para o fim da semana.',
      narration:
          'Família e cuidador: mudou alguma coisa na rotina? Avise na hora pelo chat do Angel\'s Care.',
      captionSeedHint:
          'dica ponte: avisar mudanças na hora pelo chat do app Angel\'s Care (recurso Premium)',
      sceneContextEn:
          'LOCATION: bright home entrance / hallway doorway (front-3/4 shot — NOT dining-table '
          'clone, NO tablet on stand). Caregiver in scrub beside 80+ holds a smartphone sending '
          'a quick update, while family member at a respectful gap checks their own smartphone — '
          'BOTH phones seen ONLY FROM THEIR REAR CASE / BACK COVER (front screens facing the '
          'people only, 100% hidden from the camera lens — ZERO visible chat bubbles or UI). '
          'HARD FAIL: visible phone/tablet screens; paper sticky notes on fridge/wall.',
    ),
  ];

  /// Lente da semana no slot 0..2 (com sal): família → profissional → ponte.
  /// Week lens at slot 0..2 (with salt): family → professional → bridge.
  static AngelsCareTipLens lensForSlot({
    required int slotIndex,
    required int weekSalt,
  }) {
    const order = <AngelsCareTipLens>[
      AngelsCareTipLens.family,
      AngelsCareTipLens.caregiver,
      AngelsCareTipLens.both,
    ];
    return order[(slotIndex + weekSalt) % order.length];
  }

  /// Escolhe tema uniforme para o slot (grade) ou por semente (avulso).
  /// Picks a uniform theme for the slot (grid) or by seed (one-off).
  ///
  /// [excludeId]: na regeneração/reprovação, evita repetir o mesmo tema.
  /// [excludeId]: on regenerate/reject, avoids repeating the same theme.
  static AngelsCareTipTheme pick({
    int? slotIndex,
    int weekSalt = 0,
    int? seed,
    String? excludeId,
    AngelsCareTipLens? forceLens,
  }) {
    final i = slotIndex ?? 0;
    // Sem forceLens: banco inteiro — cada pedido novo pode ser outro conceito.
    // Without forceLens: full bank — each new request can be another concept.
    var pool = forceLens != null
        ? themes.where((t) => t.lens == forceLens).toList()
        : List<AngelsCareTipTheme>.from(themes);
    if (excludeId != null && pool.length > 1) {
      final filtered = pool.where((t) => t.id != excludeId).toList();
      if (filtered.isNotEmpty) pool = filtered;
    }
    if (pool.isEmpty) return themes.first;
    final pickSeed = seed ??
        (weekSalt * 31 +
            i +
            DateTime.now().microsecondsSinceEpoch);
    return pool[pickSeed.abs() % pool.length];
  }

  static String lensLabelPt(AngelsCareTipLens lens) {
    switch (lens) {
      case AngelsCareTipLens.family:
        return 'dica para a família';
      case AngelsCareTipLens.caregiver:
        return 'dica para o cuidador profissional';
      case AngelsCareTipLens.both:
        return 'dica ponte família + profissional';
    }
  }

  /// Ordem fixa semanal das lentes de dica AC: família → profissional → ponte.
  /// Weekly fixed order of AC tip lenses: family → professional → bridge.
  static const lensCycleOrder = <AngelsCareTipLens>[
    AngelsCareTipLens.family,
    AngelsCareTipLens.caregiver,
    AngelsCareTipLens.both,
  ];

  /// Busca tema de dica pelo gancho da arte (normalizado).
  /// Looks up a tip theme by on-art hook (normalized).
  static AngelsCareTipTheme? byHook(String hookOnArt) {
    final norm = hookOnArt
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[.!?…\s]+$'), '')
        .trim();
    if (norm.isEmpty) return null;
    for (final t in themes) {
      final h = t.hookOnArt
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll(RegExp(r'[.!?…\s]+$'), '')
          .trim();
      if (h == norm) return t;
    }
    return null;
  }
}
