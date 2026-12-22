import '../../queue/domain/angels_care_feature_posts.dart';
import '../../queue/domain/angels_care_tip_strategy.dart';
import '../../queue/domain/creative_brief.dart';

/// Entrada do banco AC com lente editorial (família / profissional / ponte).
/// AC bank entry with editorial lens (family / professional / bridge).
class AngelsCareCaptionEntry {
  const AngelsCareCaptionEntry({
    required this.id,
    required this.lens,
    required this.text,
  });

  final String id;
  final AngelsCareTipLens lens;
  final String text;
}

/// Referência histórica AC (NÃO usar para gerar legenda de post).
/// Historical AC reference (do NOT use to generate post captions).
///
/// Legenda de post = IA multimodal no still + prompt da solicitação.
/// Post caption = multimodal AI on still + request prompt.
///
/// Este arquivo só serve para: detectar filler meta e rejeitar cópia literal do banco.
/// This file only: detect meta filler and reject verbatim bank copies.
abstract final class AngelsCareCaptionBank {
  static const entries = <AngelsCareCaptionEntry>[
    // —— Família ——
    AngelsCareCaptionEntry(
      id: 'AC-F01',
      lens: AngelsCareTipLens.family,
      text: 'Família: em casa, antes do banho ou da troca, avise com carinho '
          'o que vem a seguir — uma frase calma por vez.\n\n'
          'O susto muitas vezes não vem do cuidado em si: vem da mão que '
          'chega sem aviso. Dizer “agora vou molhar o cabelo” ou '
          '“agora vamos trocar” devolve previsibilidade e dignidade a quem você ama.\n\n'
          'Fale baixo, espere um segundo, e só então ajude. Essa pausa reduz resistência '
          'e deixa o cuidado em casa mais seguro e humano.\n\n'
          'Na Angel\'s Care, apoiamos a família a cuidar com método e afeto — '
          'clareza no dia a dia, sem improviso.\n\n'
          'Angel\'s Care — cuidado com presença.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #FamiliaQueCuida',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-F02',
      lens: AngelsCareTipLens.family,
      text: 'Família: horário fixo para remédio, refeição e descanso não é rigidez — é '
          'segurança emocional em casa.\n\n'
          'Quando o dia tem horários certos, a pessoa cuidada se orienta melhor no tempo. '
          'Quem divide o cuidado erra menos, esquece menos e discute menos “já tomou?” '
          'no meio da pressa.\n\n'
          'Não dependa de quadro na parede: o Angel\'s Care é essa rotina visível, '
          'só que automatizada — agenda compartilhada no app, com horário, o que fazer '
          'e quem é responsável. Família e quem ajuda atualizam o mesmo lugar digital. '
          'A agenda compartilhada é recurso Premium.\n\n'
          'Organização não tira carinho: ela protege o carinho de virar caos.\n\n'
          'Na Angel\'s Care, família e cuidador alinham a rotina no app, para o cuidado '
          'ser contínuo, previsível e humano.\n\n'
          'Angel\'s Care — cuidado com presença e organização.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #RotinaDeCuidado',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-F03',
      lens: AngelsCareTipLens.family,
      text: 'Família: caminho livre até o banheiro à noite — luz suave, chinelo antiderrapante '
          'e nenhum tapete solto no trajeto.\n\n'
          'A maioria das quedas em casa começa num obstáculo “inofensivo” que ninguém '
          'tirou do caminho — fio, banquinho, tapete, escuridão. Uma volta de 2 minutos '
          'no quarto e no corredor, no fim do dia, evita susto na madrugada.\n\n'
          'Deixe o interruptor fácil de achar, o telefone perto e o caminho óbvio. '
          'Se usar andador ou bengala, o percurso precisa caber o equipamento sem desvio.\n\n'
          'Segurança em casa não é paranoia: é respeito pelo corpo que já não equilibra '
          'como antes — e pelo sono de quem cuida.\n\n'
          'Na Angel\'s Care, família e cuidador profissional cuidam juntos do ambiente '
          'e da rotina, com método e carinho.\n\n'
          'Angel\'s Care — segurança com carinho.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #PrevencaoDeQuedas',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-F04',
      lens: AngelsCareTipLens.family,
      text: 'Família: quando a pessoa repetir a mesma história, escute de novo — sem corrigir '
          'o tempo todo.\n\n'
          'Corrigir cada detalhe vira briga. Escutar, mesmo que seja a terceira vez, '
          'acostuma o sistema nervoso a calma. A presença paciente acalma mais do que '
          'a explicação “certa”.\n\n'
          'Mostre que entendeu (“isso deve ter sido importante para você”) e, se precisar '
          'redirecionar, faça com suavidade depois — nunca no meio da frase com irritação.\n\n'
          'Cuidar da memória também é cuidar do vínculo. Pressa destrói o que o remédio '
          'não reconstrói.\n\n'
          'Na Angel\'s Care, o cuidado organizado deixa espaço para o afeto real: '
          'família e cuidador no mesmo ritmo de respeito.\n\n'
          'Angel\'s Care — cuidado com presença.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #EscutaAtiva',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-F05',
      lens: AngelsCareTipLens.family,
      text: 'Família: quem cuida também precisa de pausa real — mesmo que sejam 20 minutos '
          'com alguém de confiança no lugar.\n\n'
          'Cuidado contínuo sem alívio vira sobrecarga: irritação, erro de medicação, '
          'culpa e isolamento. Organizar o revezamento não é luxo — é parte do cuidado.\n\n'
          'Combine com parentes, vizinho de confiança ou cuidador profissional um '
          'intervalo fixo na semana. Coloque na agenda do app (Premium) o que precisa ser feito nesse período. '
          'Pause de verdade: saia do cômodo, beba água, respire.\n\n'
          'Cuidar de quem cuida sustenta o vínculo. Casa sem pausa vira emergência '
          'anunciada.\n\n'
          'A Angel\'s Care ajuda a estruturar o cuidado com presença humana e '
          'organização — para ninguém carregar tudo sozinho.\n\n'
          'Angel\'s Care — cuidar de quem cuida.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #QuemCuidaTambemPrecisa',
    ),

    // —— Profissional ——
    AngelsCareCaptionEntry(
      id: 'AC-P01',
      lens: AngelsCareTipLens.caregiver,
      text: 'Cuidador profissional: antes de molhar o cabelo, levantar ou trocar, '
          'diga o que vai fazer em voz baixa — uma frase por vez.\n\n'
          'Mexer sem avisar vira susto. Dizer “agora vou apoiar suas costas” ou '
          '“agora vou molhar o cabelo” diminui a resistência e respeita '
          'quem é cuidado.\n\n'
          'Espere um segundo depois da frase. Só então faça o movimento. '
          'Essa pausa é respeito — e não atrasa o cuidado.\n\n'
          'Na Angel\'s Care, o profissional chega com técnica e a família chega com a história. '
          'Falar claro no plantão une os dois.\n\n'
          'Angel\'s Care — técnica com respeito.\n\n'
          '#AngelsCare #CuidadorProfissional #CuidadoIdoso #PlantaoComMetodo',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-P02',
      lens: AngelsCareTipLens.caregiver,
      text: 'Cuidador profissional: no fim do turno, conte ao colega o que funcionou — '
          'se bebeu água, se recusou algo, o que acalmou.\n\n'
          'Plantão sem conversa vira achismo no próximo turno. Duas frases claras '
          'dão continuidade ao cuidado.\n\n'
          'Fale com quem chega antes de sair. O que tem horário, como remédio ou consulta, '
          'fica como tarefa na agenda do app Angel\'s Care (Premium) — e quem cumpre marca como feita.\n\n'
          'Família confiante começa com profissional que conversa.\n\n'
          'Na Angel\'s Care, família e cuidador ficam alinhados para o cuidado ser contínuo '
          'e humano — turno após turno.\n\n'
          'Angel\'s Care — continuidade com clareza.\n\n'
          '#AngelsCare #CuidadorProfissional #CuidadoIdoso #PassagemDePlantao',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-P03',
      lens: AngelsCareTipLens.caregiver,
      text: 'Cuidador profissional: ofereça água em goles pequenos ao longo do plantão — '
          'não espere a pessoa pedir.\n\n'
          'Muita gente sente menos sede do que precisa. Ofereça com carinho: ao acordar, após remédio, '
          'no meio da tarde. Copo à vista, postura sentada, tronco ereto.\n\n'
          'Se engolir for difícil, ajuste o ritmo. Conte o que funcionou para a família '
          'e para o próximo cuidador.\n\n'
          'Pequeno gesto técnico, grande diferença no conforto do dia.\n\n'
          'Na Angel\'s Care, o cuidado bem combinado vira presença prática — não só intenção.\n\n'
          'Angel\'s Care — pequenos gestos, grande diferença.\n\n'
          '#AngelsCare #CuidadorProfissional #CuidadoIdoso #Hidratacao',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-P04',
      lens: AngelsCareTipLens.caregiver,
      text: 'Cuidador profissional: ao ajudar a levantar, peça para empurrar o apoio com '
          'os pés e conte junto — “um, dois, três”.\n\n'
          'Puxar pelos braços assusta e machuca. Movimento combinado — mesma contagem, '
          'mesmo ritmo — evita puxão, dor no ombro e medo de cair de novo.\n\n'
          'Explique antes (“vamos subir juntos”), posicione o apoio, e só então inicie. '
          'Se doer, pare. Dor é informação, não frescura.\n\n'
          'Técnica com afeto protege quem é cuidado e quem trabalha no plantão.\n\n'
          'Na Angel\'s Care, o cuidado profissional encontra o carinho da família '
          'com método — para o corpo ser tratado com respeito.\n\n'
          'Angel\'s Care — técnica com afeto.\n\n'
          '#AngelsCare #CuidadorProfissional #CuidadoIdoso #Mobilidade',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-P05',
      lens: AngelsCareTipLens.caregiver,
      text: 'Cuidador profissional: uniforme estável (scrub ou polo claro) em todo plantão '
          'sinaliza método e segurança.\n\n'
          'Quem é cuidado reconhece melhor quem ajuda quando a presença visual é a mesma. '
          'A família também confia mais em quem chega com postura profissional clara.\n\n'
          'Evite jeans ou roupa de casa no turno. O uniforme não é formalidade vazia — '
          'ajuda quem é cuidado a reconhecer você.\n\n'
          'Quem chega com a mesma roupa todo dia passa segurança, e o carinho vem junto.\n\n'
          'Na Angel\'s Care, família e cuidador trabalham no mesmo time, com clareza '
          'e respeito mútuo.\n\n'
          'Angel\'s Care — presença que transmite confiança.\n\n'
          '#AngelsCare #CuidadorProfissional #CuidadoIdoso #Uniforme',
    ),

    // —— Ponte família + profissional ——
    AngelsCareCaptionEntry(
      id: 'AC-B01',
      lens: AngelsCareTipLens.both,
      text: 'Família e cuidador: alinhem o que já funciona em casa — horários, preferências, '
          'medos e o que evita irritação.\n\n'
          'O profissional chega com técnica. A família chega com história. Sem ponte '
          'entre os dois, o cuidado vira atrito — e quem sofre no meio é a pessoa cuidada.\n\n'
          'Faça um combinado simples no primeiro dia (e atualize): rotina, o que não '
          'negociar, contatos de emergência, e como avisar mudança. O que tem horário vira '
          'tarefa na agenda do app Angel\'s Care (Premium). Não confie só na memória cansada.\n\n'
          'Time alinhado reduz retrabalho, reduz culpa e aumenta confiança. Cuidado sério '
          'é cuidado combinado.\n\n'
          'A Angel\'s Care existe para organizar esse encontro: família e cuidador '
          'profissional no mesmo time, com clareza e afeto.\n\n'
          'Angel\'s Care — família e cuidador no mesmo time.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #CuidadorProfissional',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-B02',
      lens: AngelsCareTipLens.both,
      text: 'Família e profissional: uma agenda. Dois papéis. Rotina compartilhada no app.\n\n'
          'O Angel\'s Care substitui o quadro na parede: horário, o quê e quem é '
          'responsável ficam na mesma agenda automatizada. Os dois atualizam o '
          'mesmo lugar — sem cartaz esquecido na cozinha. A agenda compartilhada é recurso Premium.\n\n'
          'Quando só a família sabe ou só o profissional improvisa, quem é cuidado '
          'paga a conta da bagunça. Organização no app protege o carinho.\n\n'
          'Revisem a agenda na troca de plantão ou no fim de semana. Poucas linhas, '
          'muito alinhamento — com método digital, não improvisado.\n\n'
          'Na Angel\'s Care, família e cuidador alinham a rotina no app para o cuidado '
          'ser contínuo, previsível e humano.\n\n'
          'Angel\'s Care — rotina compartilhada.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #RotinaDeCuidado',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-B04',
      lens: AngelsCareTipLens.both,
      text: 'Família e cuidador: mudou alguma coisa? Avise na hora, não no fim da semana.\n\n'
          'Remédio novo, consulta marcada, a pessoa recusou o almoço: quanto antes '
          'o outro lado souber, melhor fica o cuidado do dia seguinte.\n\n'
          'No Angel\'s Care, família e cuidador conversam pelo chat do app. Se a '
          'mudança tem horário, vira tarefa na agenda, com aviso antes da hora. '
          'O chat e a agenda compartilhada são recursos Premium.\n\n'
          'Avisar cedo evita esquecimento e evita discussão.\n\n'
          'Na Angel\'s Care, família e cuidador ficam no mesmo time, com conversa '
          'clara e cuidado contínuo.\n\n'
          'Angel\'s Care — cuidado combinado.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #CuidadorProfissional',
    ),
    AngelsCareCaptionEntry(
      id: 'AC-B03',
      lens: AngelsCareTipLens.caregiver,
      text: 'Na troca de plantão, passe o que aconteceu.\n\n'
          'Quem sai conta para quem entra: o que comeu, como dormiu, o humor e o que '
          'precisa atenção. Duas frases claras evitam achismo no próximo turno.\n\n'
          'Fale com o colega antes de sair. Cuidado contínuo começa nessa passagem.\n\n'
          'Na Angel\'s Care, o plantão tem método e carinho — informação que acompanha o cuidado.\n\n'
          'Angel\'s Care — plantão alinhado.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #CuidadorProfissional',
    ),
  ];

  /// Compat: lista plana de textos (testes / callers legados).
  /// Compat: flat text list (tests / legacy callers).
  static List<String> get captions =>
      entries.map((e) => e.text).toList(growable: false);

  /// Lente a partir do público da peça.
  /// Lens from piece audience.
  static AngelsCareTipLens lensFromAudience(PieceAudience audience) {
    switch (audience) {
      case PieceAudience.family:
        return AngelsCareTipLens.family;
      case PieceAudience.caregiver:
        return AngelsCareTipLens.caregiver;
      case PieceAudience.mixedCare:
        return AngelsCareTipLens.both;
      default:
        return AngelsCareTipLens.both;
    }
  }

  /// Mapa tema de dica → id da legenda oficial (mesmo assunto).
  /// Tip theme → official caption id (same subject).
  static const tipIdToCaptionId = <String, String>{
    'ac_fam_comunicar': 'AC-F01',
    'ac_fam_rotina': 'AC-F02',
    'ac_fam_queda': 'AC-F03',
    'ac_fam_escuta': 'AC-F04',
    'ac_fam_presenca': 'AC-F05',
    'ac_pro_comunicar': 'AC-P01',
    'ac_pro_hidratacao': 'AC-P03',
    'ac_pro_toque': 'AC-P04',
    'ac_pro_uniforme': 'AC-P05',
    'ac_both_alinhar': 'AC-B01',
    'ac_both_quadro': 'AC-B02',
    'ac_both_respeito': 'AC-B03',
    'ac_both_combinado': 'AC-B04',
  };

  /// Tenta travar a legenda no tip do brief — null se não houver match.
  /// Tries to lock caption to the brief tip — null if no match.
  ///
  /// Não usa imagePrompt no match: CaptionLock podia gravar legenda antiga
  /// no prompt e travar o tip errado para sempre.
  /// Does not use imagePrompt for matching: CaptionLock could write an old
  /// caption into the prompt and lock the wrong tip forever.
  static String? tryMatchLocked({
    required CreativeBrief brief,
    String? imagePrompt,
    String? briefing,
    String? excludeText,
  }) {
    // Só brief deste post (gancho/suporte/objetivo) — não o prompt envenenado.
    // Only this post's brief (hook/support/objective) — not a poisoned prompt.
    final hay = [
      brief.hookOnArt,
      brief.supportOnArt,
      brief.objective,
      briefing ?? '',
    ].join('\n');
    final entry = _entryForHaystack(hay);
    if (entry == null) return null;
    final exclude = (excludeText ?? '').trim();
    // Regen: se já é exatamente essa, devolve null para o caller variar.
    // Regen: if it is already exactly this, return null so the caller can vary.
    if (exclude.isNotEmpty && entry.text.trim() == exclude.trim()) {
      return null;
    }
    return entry.text;
  }

  /// Legenda alinhada ao brief — NUNCA sorteia outro assunto da lente.
  /// Caption aligned to the brief — NEVER rolls another tip in the lens.
  static String pickAligned({
    required CreativeBrief brief,
    DateTime? now,
    int? seed,
    String? excludeText,
    String? imagePrompt,
    String? briefing,
  }) {
    // Post de funcionalidade: legenda oficial fixa, sem variação.
    // Feature post: fixed official caption, no variation.
    final feature = AngelsCareFeaturePosts.captionForHook(brief.hookOnArt);
    if (feature != null) return feature;
    final locked = tryMatchLocked(
      brief: brief,
      imagePrompt: imagePrompt,
      briefing: briefing,
      excludeText: excludeText,
    );
    if (locked != null) return locked;
    final byScore = _bestScoredEntry(
      lens: lensFromAudience(brief.audience),
      hook: brief.hookOnArt,
      support: brief.supportOnArt,
      objective: brief.objective,
      excludeText: excludeText,
    );
    if (byScore != null) return byScore.text;
    // Sem match: ainda assim NÃO sorteia tip aleatório — usa score frouxo no pool.
    // No match: still do NOT roll a random tip — use loose score on the pool.
    final loose = _bestScoredEntry(
      lens: lensFromAudience(brief.audience),
      hook: brief.hookOnArt,
      support: brief.supportOnArt,
      objective: brief.objective,
      excludeText: excludeText,
      minScore: 1,
    );
    if (loose != null) return loose.text;
    return pick(
      now: now,
      seed: seed,
      audience: brief.audience,
      excludeText: excludeText,
    );
  }

  static AngelsCareCaptionEntry? _entryForHaystack(String hayRaw) {
    final hay = hayRaw.trim().toLowerCase();
    if (hay.isEmpty) return null;
    AngelsCareCaptionEntry? fromTipId(String tipId) {
      final capId = tipIdToCaptionId[tipId];
      if (capId == null) return null;
      for (final e in entries) {
        if (e.id == capId) return e;
      }
      return null;
    }

    for (final theme in AngelsCareTipStrategy.themes) {
      final hook = theme.hookOnArt.trim().toLowerCase();
      final support = theme.supportOnArt.trim().toLowerCase();
      if (hook.length >= 10 && hay.contains(hook)) {
        return fromTipId(theme.id);
      }
      if (support.length >= 10 && hay.contains(support)) {
        return fromTipId(theme.id);
      }
    }
    // Tokens fortes por tip (ex.: uniforme/scrub → AC-P05).
    // Strong tokens per tip (e.g. uniforme/scrub → AC-P05).
    const strong = <String, String>{
      'uniforme': 'ac_pro_uniforme',
      'scrub': 'ac_pro_uniforme',
      'polo': 'ac_pro_uniforme',
      'presença profissional': 'ac_pro_uniforme',
      'passagem de plantão': 'ac_both_respeito',
      'anote e passe': 'ac_both_respeito',
      'hidratação': 'ac_pro_hidratacao',
      'goles': 'ac_pro_hidratacao',
      'avise': 'ac_fam_comunicar',
      'o que vem a seguir': 'ac_fam_comunicar',
      'quadro': 'ac_fam_rotina',
      'tapete solto': 'ac_fam_queda',
      'escute de novo': 'ac_fam_escuta',
    };
    for (final e in strong.entries) {
      if (hay.contains(e.key)) return fromTipId(e.value);
    }
    return null;
  }

  static AngelsCareCaptionEntry? _bestScoredEntry({
    required AngelsCareTipLens lens,
    required String hook,
    required String support,
    required String objective,
    String? excludeText,
    int minScore = 3,
  }) {
    final query = '$hook $support $objective'.toLowerCase();
    final tokens = query
        .split(RegExp(r'[^a-zà-ü0-9]+'))
        .where((t) => t.length >= 4)
        .toSet();
    if (tokens.isEmpty) return null;
    final exclude = (excludeText ?? '').trim();
    AngelsCareCaptionEntry? best;
    var bestScore = 0;
    for (final e in entries.where((e) => e.lens == lens)) {
      if (exclude.isNotEmpty && e.text.trim() == exclude) continue;
      final hay = e.text.toLowerCase();
      var score = 0;
      for (final t in tokens) {
        if (hay.contains(t)) score++;
      }
      if (score > bestScore) {
        bestScore = score;
        best = e;
      }
    }
    if (bestScore < minScore) return null;
    return best;
  }

  /// Escolhe legenda do banco pela lente (rotação estável por semente).
  /// Picks a bank caption by lens (stable rotation by seed).
  ///
  /// [excludeText]: na regeneração, evita devolver a mesma legenda.
  /// [excludeText]: on regenerate, avoids returning the same caption.
  static String pick({
    DateTime? now,
    int? seed,
    AngelsCareTipLens? lens,
    PieceAudience? audience,
    String? excludeText,
  }) {
    final resolved = lens ??
        (audience != null ? lensFromAudience(audience) : null);
    var pool = resolved == null
        ? List<AngelsCareCaptionEntry>.from(entries)
        : entries.where((e) => e.lens == resolved).toList();
    final exclude = (excludeText ?? '').trim();
    if (exclude.isNotEmpty && pool.length > 1) {
      final filtered = pool.where((e) => e.text.trim() != exclude).toList();
      if (filtered.isNotEmpty) pool = filtered;
    }
    final use = pool.isEmpty ? entries : pool;
    final s = seed ??
        (now ?? DateTime.now()).millisecondsSinceEpoch ~/
            Duration.millisecondsPerHour;
    return use[s.abs() % use.length].text;
  }

  /// True se a legenda cita idade numérica / faixa etária (proibido no post).
  /// True if the caption cites numeric age / age band (forbidden in posts).
  static bool mentionsAge(String raw) {
    final t = raw.toLowerCase();
    if (RegExp(r'\b\d{1,3}\s*\+\b').hasMatch(t)) return true; // 80+
    if (RegExp(r'\b\d{1,3}\s*anos\b').hasMatch(t)) return true;
    if (RegExp(r'mais de\s*\d{1,3}').hasMatch(t)) return true;
    if (t.contains('oitenta')) return true;
    if (RegExp(r'quem tem\s+\d').hasMatch(t)) return true;
    if (RegExp(r'gente\s+\d{1,3}\s*\+').hasMatch(t)) return true;
    if (RegExp(r'assistido\s+\d').hasMatch(t)) return true;
    return false;
  }

  /// True se a legenda vende quadro físico na parede (contra o app).
  /// True if the caption sells a physical wall board (against the app).
  /// Metáfora OK quando o app claramente substitui o cartaz.
  /// Metaphor OK when the app clearly replaces the chart.
  static bool pushesWallBoard(String raw) {
    final t = raw.toLowerCase();
    final appReplaces = (t.contains('app') || t.contains('angel')) &&
        (t.contains('substitui') ||
            t.contains('automatiz') ||
            t.contains('não no quadro') ||
            t.contains('nao no quadro') ||
            t.contains('não dependa') ||
            t.contains('nao dependa'));
    if (RegExp(
      r'(usar|instalar|pendurar|fixar|coloque|colocar|monte|montar) (um )?quadro.{0,80}parede',
    ).hasMatch(t)) {
      return true;
    }
    if (RegExp(r'quadro.{0,40}(visível|bem visível).{0,20}parede')
        .hasMatch(t)) {
      return true;
    }
    if (RegExp(r'quadro de rotina.{0,40}parede').hasMatch(t)) return true;
    if (t.contains('visível na parede') && !appReplaces) return true;
    if (RegExp(r'escrev(a|am).{0,40}no (mesmo )?quadro').hasMatch(t)) {
      return true;
    }
    if (RegExp(
          r'duas colunas.{0,60}(família|familia).{0,40}(profissional|cuidador)',
        ).hasMatch(t) &&
        t.contains('quadro') &&
        !appReplaces) {
      return true;
    }
    if (t.contains('quadro de rotina') &&
        !t.contains('app') &&
        !t.contains('angel')) {
      return true;
    }
    if (t.contains('quadro na parede') && !appReplaces) return true;
    // Anotar remédio/ocorrência no papel = falha (existe o app).
    // Note meds/occurrences on paper = fail (the app exists).
    final mentionsApp = t.contains('app') || t.contains('angel');
    final noteMeds = RegExp(
          r'anotar.{0,50}(hor[aá]rios?|rem[eé]dios?|medicamentos?|ocorr|apetite|humor|descanso)',
        ).hasMatch(t) ||
        RegExp(
          r'anote.{0,50}(hor[aá]rios?|rem[eé]dios?|medicamentos?|ocorr)',
        ).hasMatch(t);
    if (noteMeds && !mentionsApp) return true;
    if (RegExp(
      r'escrev(a|am|er).{0,40}(no |em )?(papel|caderno|bloco|agenda de papel)',
    ).hasMatch(t)) {
      return true;
    }
    if (RegExp(
          r'(anotar|anote|registre|escreva).{0,80}(rem[eé]dios?|medicamentos?|ocorr[eê]ncia|apetite|humor|plant[aã]o|hor[aá]rios?)',
        ).hasMatch(t) &&
        !mentionsApp) {
      return true;
    }
    return false;
  }

  /// Detecta o filler meta que NÃO é dica (só anuncia que “existe uma dica”).
  /// Detects meta filler that is NOT a tip (only announces that “a tip exists”).
  static bool isMetaFiller(String raw) {
    final t = raw.toLowerCase().trim();
    if (t.isEmpty) return true;
    const markers = <String>[
      'uma dica simples pode tornar',
      'uma dica de cuidado',
      'pode tornar o cuidado mais leve',
      'pequenos gestos organizam o dia a dia',
    ];
    for (final m in markers) {
      if (t.contains(m) && t.length < 220) return true;
    }
    if (t.startsWith('uma dica') && !t.contains('\n') && t.length < 120) {
      return true;
    }
    // Curta demais para ser legenda completa AC.
    // Too short to be a full AC caption.
    if (t.length < 280) return true;
    return false;
  }

  /// True se a legenda copia abertura/corpo de uma entrada do banco (proibido).
  /// True if caption copies a bank entry opening/body (forbidden).
  static bool looksLikeBankCaption(String raw) {
    final t = raw.trim();
    if (t.length < 40) return false;
    final low = t.toLowerCase();
    for (final e in entries) {
      final parts = e.text.split('\n\n');
      final open = parts.first.trim();
      if (open.length >= 40 && t.contains(open)) return true;
      // Trecho marcante do 2º parágrafo (ex.: “Plantão sem registro…”).
      // Distinctive 2nd-paragraph chunk (e.g. “Plantão sem registro…”).
      if (parts.length > 1) {
        final second = parts[1].trim();
        final chunk = second.length > 48 ? second.substring(0, 48) : second;
        if (chunk.length >= 24 && low.contains(chunk.toLowerCase())) {
          return true;
        }
      }
    }
    return false;
  }

  /// Não substitui por banco — geração de legenda é só still+prompt.
  /// Does not swap in bank text — caption generation is still+prompt only.
  static String ensureConcrete({
    required String candidate,
    DateTime? now,
    int? seed,
    AngelsCareTipLens? lens,
    PieceAudience? audience,
  }) {
    final c = candidate.trim();
    if (c.length >= 280 &&
        !isMetaFiller(c) &&
        !looksLikeBankCaption(c) &&
        !pushesWallBoard(c) &&
        !mentionsAge(c)) {
      return c;
    }
    throw StateError(
      'Legenda inválida/banco — gere de novo pelo still + prompt (sem banco).',
    );
  }

  static const styleGuidePt =
      'Legendas AC oficiais (completas): 1) dica CONCRETA na abertura (o quê + como) '
      'falando DIRETO ao público da peça (família OU cuidador profissional OU os dois); '
      '2) 2–3 parágrafos de contexto, como fazer e benefício; '
      '3) ponte com Angel\'s Care; '
      '4) fecho + hashtags. '
      'PROIBIDO meta “uma dica simples pode…”; legendas curtas de 2 linhas; '
      'e citar idade (80+, “mais de 80 anos”, faixa etária numérica).';
}
