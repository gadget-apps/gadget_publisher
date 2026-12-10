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
      hookOnArt: 'Avise com carinho o que vem a seguir.',
      supportOnArt: 'Em casa, uma frase calma muda o dia.',
      objective:
          'Orientar a FAMÍLIA (filho, neto, contratante) a avisar com calma '
          'cada gesto de cuidado em casa — sem tom de plantão profissional.',
      narration:
          'Família: em casa, antes do banho ou da troca, diga com carinho '
          'o que vem a seguir. Essa frase simples devolve segurança a quem você ama.',
      captionSeedHint: 'dica para a família avisar com carinho o próximo gesto em casa',
      sceneContextEn:
          'Family member kneeling/near 80+ before a care step, mouth clearly '
          'speaking a calm heads-up; Lino (if ON) mirrors the same gentle cue gesture — '
          'not a random group smile.',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_rotina',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Rotina visível acalma a casa.',
      supportOnArt: 'Horário e responsável, escrito e combinado.',
      objective:
          'Ensinar a FAMÍLIA a fixar âncoras do dia (remédio, refeição, descanso) '
          'em um quadro visível, alinhado com quem divide o cuidado.',
      narration:
          'Família: horário fixo para remédio, refeição e descanso não é rigidez — '
          'é segurança emocional. Escreva no quadro quem faz o quê.',
      captionSeedHint: 'dica para a família organizar a rotina em casa',
      sceneContextEn:
          'Visible wall routine board with time slots; family pointing/writing '
          'who does what; Lino (if ON) points at the board — board is the hero prop.',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_queda',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Caminho livre até o banheiro à noite.',
      supportOnArt: 'Luz suave, chinelo firme, sem tapete solto.',
      objective:
          'Alertar a FAMÍLIA (sem alarmismo) a preparar o trajeto noturno em casa '
          'para reduzir risco de queda do assistido 80+.',
      narration:
          'Família: uma volta de dois minutos no quarto e no corredor — '
          'luz, chinelo antiderrapante e nenhum tapete solto — evita susto na madrugada.',
      captionSeedHint: 'dica para a família prevenir queda em casa',
      sceneContextEn:
          'Night hallway path cleared: soft night light, firm slippers by bed, '
          'loose rug removed; family checking the path; Lino (if ON) helps clear the way.',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_escuta',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Quando repetir a história, escute de novo.',
      supportOnArt: 'Validar o sentimento vale mais que corrigir o detalhe.',
      objective:
          'Orientar a FAMÍLIA a escutar com paciência quando a pessoa 80+ '
          'repete a mesma história — vínculo antes de correção.',
      narration:
          'Família: corrigir cada detalhe vira briga. Escutar de novo, '
          'com calma, protege o vínculo que o remédio não reconstrói.',
      captionSeedHint: 'dica para a família praticar escuta ativa',
      sceneContextEn:
          '80+ speaking; family member listening with open posture (no correcting finger); '
          'Lino (if ON) sits quietly listening — empathy beat, not lecture pose.',
    ),

    // —— Profissional ——
    AngelsCareTipTheme(
      id: 'ac_pro_comunicar',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      hookOnArt: 'Nomeie o próximo passo no plantão.',
      supportOnArt: 'Técnica e voz calma: menos resistência.',
      objective:
          'Treinar o CUIDADOR PROFISSIONAL a anunciar cada manobra '
          '(banho, transferência, troca) em voz baixa, uma frase por vez.',
      narration:
          'Cuidador profissional: antes de molhar o cabelo ou transferir, '
          'diga o que vem. Técnica e respeito andam juntos no plantão.',
      captionSeedHint: 'dica para o cuidador profissional comunicar a manobra',
      sceneContextEn:
          'Caregiver in scrub announcing the next care step to 80+ before acting; '
          'Lino (if ON) cues the same “say it first” gesture — action mid-explanation.',
    ),
    AngelsCareTipTheme(
      id: 'ac_pro_registro',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      hookOnArt: 'O que funcionou, anote e passe.',
      supportOnArt: 'Plantão alinhado = família confiante.',
      objective:
          'Orientar o CUIDADOR PROFISSIONAL a registrar o que funcionou '
          '(hidratação, humor, recusa) e entregar à família / próximo plantão.',
      narration:
          'Cuidador profissional: anote o que deu certo no turno e compartilhe. '
          'Informação clara é continuidade do cuidado — não burocracia vazia.',
      captionSeedHint: 'dica para o cuidador registrar e passar o plantão',
      sceneContextEn:
          'Caregiver writing a clear handoff note after the shift; '
          'Lino (if ON) holds a blank closed notebook as helper — focus is the handover.',
    ),
    AngelsCareTipTheme(
      id: 'ac_pro_uniforme',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      hookOnArt: 'Uniforme fixo gera confiança.',
      supportOnArt: 'Mesmo scrub/polo — presença profissional.',
      objective:
          'Reforçar para o CUIDADOR PROFISSIONAL que o uniforme estável '
          '(scrub/polo claro) sinaliza método e segurança para a família e o assistido.',
      narration:
          'Cuidador profissional: o mesmo uniforme de trabalho em todo plantão '
          'ajuda a pessoa 80+ a reconhecer quem cuida — e a família a confiar.',
      captionSeedHint: 'dica para o cuidador sobre presença e uniforme',
      sceneContextEn:
          'Caregiver in consistent light scrub/polo supporting 80+; uniform is the '
          'visual proof of method; Lino (if ON) stands beside them affirming presence — '
          'not a casual home outfit.',
    ),
    AngelsCareTipTheme(
      id: 'ac_pro_hidratacao',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      hookOnArt: 'Ofereça água em goles — não espere pedir.',
      supportOnArt: 'Protocolo gentil no decorrer do turno.',
      objective:
          'Dar ao CUIDADOR PROFISSIONAL um protocolo simples de hidratação '
          'ao longo do plantão (intervalos, postura, registro).',
      narration:
          'Cuidador profissional: muita gente 80+ sente menos sede. '
          'Ofereça goles pequenos em intervalos — ao acordar, após remédio, à tarde.',
      captionSeedHint: 'dica técnica de hidratação para o cuidador',
      sceneContextEn:
          'Caregiver offering a small glass of water to 80+ (sip, not a huge bottle); '
          'Lino (if ON) brings/offers water too — hydration action is the beat.',
    ),

    // —— Ponte família + profissional ——
    AngelsCareTipTheme(
      id: 'ac_both_alinhar',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Alinhem o que já funciona em casa.',
      supportOnArt: 'Família e profissional no mesmo combinado.',
      objective:
          'Mostrar FAMÍLIA e CUIDADOR PROFISSIONAL alinhando horários, medos '
          'e preferências — um só método, sem improviso.',
      narration:
          'Família e cuidador: alinhem o que já funciona em casa — horários, '
          'preferências e o que evita irritação. O combinado precisa ser o mesmo.',
      captionSeedHint: 'dica de alinhamento família e cuidador profissional',
      sceneContextEn:
          'Family and caregiver reviewing the SAME routine list together '
          '(visible distance, no touch between them); 80+ nearby; '
          'Lino (if ON) points at the shared list — alignment meeting, not a portrait.',
    ),
    AngelsCareTipTheme(
      id: 'ac_both_quadro',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Um quadro. Duas assinaturas.',
      supportOnArt: 'Rotina compartilhada, cuidado contínuo.',
      objective:
          'Propor que FAMÍLIA e PROFISSIONAL atualizem juntos um quadro de rotina '
          'visível — responsabilidade clara para cada um.',
      narration:
          'Família e profissional: escrevam a rotina no mesmo quadro — '
          'horário, o quê e quem é responsável. Atualizem juntos.',
      captionSeedHint: 'dica de rotina compartilhada família e profissional',
      sceneContextEn:
          'Shared wall board being updated by family AND caregiver (two hands/pens, '
          'space between adults); Lino (if ON) points at two name slots on the board.',
    ),
    // Passagem de plantão: 2 CUIDADORES (quem sai → quem entra). Não é cena família+cuidador.
    // Shift handoff: 2 CAREGIVERS (outgoing → incoming). Not a family+caregiver scene.
    AngelsCareTipTheme(
      id: 'ac_both_respeito',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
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
          'TWO professional caregivers in the SAME light scrub/polo uniform look, '
          'standing face-to-face in a short shift handoff: outgoing caregiver speaks/'
          'points to a small notebook (blank page), incoming caregiver listens and nods; '
          '80+ elder seated nearby in armchair but NOT the talking pair; '
          'FORBIDDEN: family member in the handoff pair; family hugging the elder as hero beat; '
          'FORBIDDEN: only one caregiver posing with family. '
          'Lino (if ON) points between the two caregivers as the handoff cue. '
          'Visible gap — caregivers do not hug each other.',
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
    final lens = forceLens ?? lensForSlot(slotIndex: i, weekSalt: weekSalt);
    var pool = themes.where((t) => t.lens == lens).toList();
    if (excludeId != null && pool.length > 1) {
      final filtered = pool.where((t) => t.id != excludeId).toList();
      if (filtered.isNotEmpty) pool = filtered;
    }
    if (pool.isEmpty) return themes.first;
    final pickSeed = seed ?? (weekSalt * 31 + i);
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
}
