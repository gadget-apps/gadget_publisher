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
      hookOnArt: 'Antes de ajudar, diga o que vai fazer.',
      supportOnArt: 'Uma frase por vez — calma para quem você ama.',
      objective:
          'Orientar a FAMÍLIA a comunicar cada passo do cuidado em casa '
          '(banho, troca, alimentação), reduzindo susto e resistência — '
          'tom Angel\'s Care, sem medo.',
      narration:
          'Família: antes de ajudar no banho ou na troca, diga em voz calma '
          'o que vai fazer — uma frase por vez. Essa pausa devolve dignidade '
          'e cooperação a quem você ama.',
      captionSeedHint: 'dica para a família comunicar o próximo passo do cuidado',
    ),
    AngelsCareTipTheme(
      id: 'ac_fam_rotina',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Rotina visível acalma a casa.',
      supportOnArt: 'Horário + responsável — escrito e combinado.',
      objective:
          'Ensinar a FAMÍLIA a fixar âncoras do dia (remédio, refeição, descanso) '
          'em um quadro visível, alinhado com quem divide o cuidado.',
      narration:
          'Família: horário fixo para remédio, refeição e descanso não é rigidez — '
          'é segurança emocional. Escreva no quadro quem faz o quê.',
      captionSeedHint: 'dica para a família organizar a rotina em casa',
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
    ),

    // —— Profissional ——
    AngelsCareTipTheme(
      id: 'ac_pro_comunicar',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      hookOnArt: 'Nomeie o próximo passo no plantão.',
      supportOnArt: 'Técnica + voz calma = menos resistência.',
      objective:
          'Treinar o CUIDADOR PROFISSIONAL a anunciar cada manobra '
          '(banho, transferência, troca) em voz baixa, uma frase por vez.',
      narration:
          'Cuidador profissional: antes de molhar o cabelo ou transferir, '
          'diga o que vem. Técnica e respeito andam juntos no plantão.',
      captionSeedHint: 'dica para o cuidador profissional comunicar a manobra',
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
    ),

    // —— Ponte família + profissional ——
    AngelsCareTipTheme(
      id: 'ac_both_alinhar',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Alinhem o que já funciona em casa.',
      supportOnArt: 'Família + profissional no mesmo combinado.',
      objective:
          'Mostrar FAMÍLIA e CUIDADOR PROFISSIONAL alinhando horários, medos '
          'e preferências — um só método, sem improviso.',
      narration:
          'Família e cuidador: alinhem o que já funciona em casa — horários, '
          'preferências e o que evita irritação. O combinado precisa ser o mesmo.',
      captionSeedHint: 'dica de alinhamento família e cuidador profissional',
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
    ),
    AngelsCareTipTheme(
      id: 'ac_both_respeito',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Toque com o assistido — nunca entre vocês dois.',
      supportOnArt: 'Espaço entre família e profissional é respeito.',
      objective:
          'Lembrar FAMÍLIA e CUIDADOR que carinho é com o assistido 80+; '
          'entre familiar e profissional, espaço visível — sem contato.',
      narration:
          'Família e cuidador: o afeto é com quem tem 80+. '
          'Entre vocês dois, deixem espaço — mãos só no assistido ou no objeto.',
      captionSeedHint: 'dica de limites de toque família e profissional',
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
