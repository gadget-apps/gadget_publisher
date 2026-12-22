import '../../generation/domain/hook_rotation.dart';
import 'angels_care_tip_strategy.dart';
import 'creative_brief.dart';

/// Posts que explicam uma função do app (13 temas) ou do site (10 temas) Angel's Care,
/// com legenda oficial fixa.
/// Posts that explain one Angel's Care app (13 themes) or site (10 themes) feature,
/// with a fixed official caption.
///
/// Só cita função que existe no app/site (ver regra `angels-care-funcionalidades-reais`).
/// Only cites features that exist in the app/site (see `angels-care-funcionalidades-reais`).
abstract final class AngelsCareFeaturePosts {
  /// Quantos posts recentes da marca olhar: 1 de funcionalidade a cada 3 posts.
  /// How many recent brand posts to look at: 1 feature post out of every 3.
  static const cycleLength = 3;

  /// Linha fixa de Premium, repetida na legenda quando a função é paga.
  /// Fixed Premium line, repeated in the caption when the feature is paid.
  static const premiumFamilyLine = 'Disponível para famílias com Premium.';

  /// Trava de aparelho nos posts de funcionalidade do APP (celular visto só por trás, tela oculta).
  /// Device lock for APP feature posts (phone seen from the back only, screen hidden).
  static const appScreenExceptionEn =
      'APP DEVICE LOCK (APP-FEATURE POST — PHONE BACK COVER ONLY, ZERO VISIBLE SCREEN): '
      'the smartphone in hand is the hero prop in natural use, shot from the FRONT / 3/4-FRONT '
      'of the person so the camera sees ONLY THE MATTE REAR CASE / BACK COVER of the phone — '
      'the front screen faces strictly toward the person\'s eyes and is 100% HIDDEN from the '
      'camera lens (NEVER turned toward the camera lens, NEVER shot from behind the shoulder, NEVER a '
      'tablet propped on a stand). '
      'FORBIDDEN: any visible phone/tablet screen, UI mockups, icons, tiles, cards, sliders, '
      'maps or chat bubbles facing the viewer. '
      'The tip is overlay type — never written on objects.';

  /// Temas sobre o app (celular).
  /// App (phone) themes.
  static List<AngelsCareTipTheme> get appThemes => [
    for (final t in themes)
      if (!t.id.startsWith('ac_site_')) t,
  ];

  /// Temas sobre o site (computador).
  /// Site (computer) themes.
  static List<AngelsCareTipTheme> get siteThemes => [
    for (final t in themes)
      if (t.id.startsWith('ac_site_')) t,
  ];

  /// Linha fixa das legendas de posts do site.
  /// Fixed line of site-post captions.
  static const siteCtaLine = "Acesse também pelo site do Angel's Care.";

  /// Trava de aparelho nos posts de funcionalidade do SITE (notebook visto pela tampa traseira, tela oculta).
  /// Device lock for SITE feature posts (laptop seen by its outer rear lid, screen hidden).
  static const siteScreenExceptionEn =
      'SITE DEVICE LOCK (SITE-FEATURE POST — LAPTOP REAR LID ONLY, ZERO VISIBLE SCREEN): '
      'an open LAPTOP on a home desk/table is the hero prop in natural use, shot from ACROSS '
      'THE DESK (front / 3/4-front of the person) so the camera sees ONLY THE OUTER BACK LID '
      'of the open laptop while the person looks at it and uses the trackpad/keyboard — '
      'the laptop screen is 100% HIDDEN from the camera lens (NEVER turned toward the camera '
      'lens, NEVER shot from behind the shoulder, NEVER smartphone as the hero). '
      'FORBIDDEN: any visible screen, fake website UI, icons, cards, tables, maps or chat '
      'bubbles facing the viewer. The tip is overlay type — never written on objects.';

  /// É um post sobre o SITE (computador) e não sobre o app (celular)?
  /// Is it a post about the SITE (computer) rather than the app (phone)?
  static bool isSiteHook(String hookOnArt) =>
      byHook(hookOnArt)?.id.startsWith('ac_site_') ?? false;

  /// Exceção de tela certa para o gancho (app/celular ou site/computador).
  /// Right screen exception for the hook (app/phone or site/computer).
  static String screenExceptionFor(String hookOnArt) =>
      isSiteHook(hookOnArt) ? siteScreenExceptionEn : appScreenExceptionEn;

  /// Gancho exato de um post de funcionalidade?
  /// Is this the exact hook of a feature post?
  static bool isFeatureHook(String hookOnArt) => byHook(hookOnArt) != null;

  static const themes = <AngelsCareTipTheme>[
    AngelsCareTipTheme(
      id: 'ac_app_match',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Ache quem combina com a sua família.',
      supportOnArt: 'Perfil, filtros e convite no app.',
      objective:
          'Mostrar à FAMÍLIA que no Angel\'s Care ela encontra cuidadores perto de casa, '
          'vê o perfil e filtra por turnos, dias, valor, nota e distância.',
      narration:
          'Cada família tem uma necessidade diferente. No Angel\'s Care, você vê cuidadores '
          'perto de casa, abre o perfil e filtra por turnos, dias, valor, nota e distância.',
      captionSeedHint: 'função do app: buscar e filtrar cuidadores (match)',
      sceneContextEn:
          'LOCATION: sunlit living room table (front-3/4 shot of the people — NO tablet on a '
          'stand). Adult family member holds a PHONE in hand browsing caregivers, with ONLY THE '
          'MATTE REAR CASE / BACK COVER of the phone visible to the camera (front screen faces '
          'the person, 100% hidden from the camera lens — ZERO visible UI or cards). 80+ relative '
          'sits comfortably nearby; no care-touch by the family. '
          'HARD FAIL: visible phone/tablet screen, wall board, paper list.',
      fixedCaption:
          "Cada família tem uma necessidade diferente. No Angel's Care, você vê cuidadores "
          "perto de casa, com as habilidades que o seu familiar precisa.\n\n"
          "Veja o perfil, assista ao vídeo de apresentação quando houver e use os filtros: "
          "turnos, dias, valor, nota e distância.\n\n"
          "Quando gostar de alguém, envie o convite e converse pelo app.\n\n"
          "Baixe o Angel's Care e encontre quem cuida com carinho.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_chat',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Converse antes de decidir.',
      supportOnArt: 'O chat abre quando o convite é aceito.',
      objective:
          'Mostrar que, com o convite aceito, o chat do app abre e família e profissional '
          'conversam com calma antes de fechar o combinado.',
      narration:
          'Quando o convite é aceito, o chat abre. Pergunte, combine e conheça a pessoa '
          'com calma, dentro do app.',
      captionSeedHint: 'função do app: chat depois do convite aceito',
      sceneContextEn:
          'LOCATION: sunlit sofa or dining table (front-3/4 shot — NO tablet on stand). Family '
          'member and professional caregiver in scrub each hold their own PHONE in hand with ONLY '
          'THE MATTE REAR CASE / BACK COVER visible to the camera (front screens face each person, '
          '100% hidden from the camera lens — ZERO visible chat bubbles or UI). Clear gap between '
          'them, no touch; 80+ relative nearby. HARD FAIL: visible phone screens, phone calls.',
      fixedCaption:
          "Quando o convite é aceito, o chat abre. Pergunte, combine e conheça a pessoa "
          "com calma, dentro do app.\n\n"
          "Tudo fica na conversa, em um só lugar, para a família e para o profissional.\n\n"
          "Escolher bem começa com uma boa conversa.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_proposta',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Combinado claro, sem confusão.',
      supportOnArt: 'Valor, dias e turnos no app.',
      objective:
          'Mostrar que a proposta e o contrato no app deixam valor, dias, horários e turnos '
          '(inclusive plantão de 24 horas) combinados desde o início.',
      narration:
          'A família faz a proposta pelo app: valor da diária ou do mês, dias, horários e '
          'turnos, inclusive plantão de 24 horas. O profissional vê tudo antes de aceitar.',
      captionSeedHint: 'função do app: proposta e contrato com turnos',
      sceneContextEn:
          'LOCATION: warm dining table (front-3/4 shot — NO tablet on a stand, NO paper contract). '
          'Family member and professional caregiver in scrub sit with a respectful gap, each '
          'holding a PHONE in hand with ONLY THE MATTE REAR CASE / BACK COVER visible to the '
          'camera (front screen 100% hidden from the camera lens — ZERO visible UI); 80+ relative '
          'nearby. HARD FAIL: tablet propped on table, visible phone screen, paper contract signing.',
      fixedCaption:
          "A família faz a proposta pelo app: valor da diária ou do mês, dias, horários e "
          "turnos (inclusive plantão de 24 horas).\n\n"
          "O profissional vê tudo antes de aceitar. Depois, o contrato fica salvo e você gera "
          "o PDF quando precisar.\n\n"
          "Quando todos sabem o que foi combinado, o cuidado começa melhor.\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_agenda',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'A rotina de cuidado no celular.',
      supportOnArt: 'Verde feita, amarelo perto, vermelho atrasada.',
      objective:
          'Mostrar a Agenda Inteligente: criar a tarefa, escolher horário e responsável, '
          'repetir todo dia ou toda semana, e acompanhar pelas cores.',
      narration:
          'Remédio, banho, consulta, caminhada. Crie a tarefa na agenda do Angel\'s Care, '
          'escolha o horário e defina quem faz. Verde é feita, amarelo está chegando, '
          'vermelho é atrasada.',
      captionSeedHint: 'função do app: Agenda Inteligente com cores',
      sceneContextEn:
          'LOCATION: bright kitchen / dining table (front-3/4 shot — NO tablet on stand, NO wall '
          'board). Professional caregiver in scrub beside 80+ holds a PHONE in hand marking a '
          'routine task done, with ONLY THE MATTE REAR CASE / BACK COVER visible to the camera '
          '(front screen 100% hidden from the camera lens — ZERO visible UI/icons); family if '
          'present observes aside. HARD FAIL: visible phone/tablet screen, wall board, paper list.',
      fixedCaption:
          "Remédio, banho, consulta, caminhada. Crie a tarefa na agenda do Angel's Care, "
          "escolha o horário e defina quem faz.\n\n"
          "Você pode repetir todos os dias ou toda semana. O cuidador marca como feita, e a "
          "família vê o que já foi cumprido.\n\n"
          "Verde: feita. Amarelo: está chegando. Vermelho: atrasada.\n\n"
          "Menos recado solto e mais tranquilidade.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #AgendaDeCuidados #CuidadoDeIdosos #Cuidador",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_remedio',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Remédio na hora certa.',
      supportOnArt: 'Aviso perto da hora e se atrasar.',
      objective:
          'Mostrar que o lembrete de remédio é uma tarefa na agenda, repetida todo dia, '
          'com aviso perto da hora e outro se atrasar.',
      narration:
          'Crie uma tarefa na agenda com o nome do remédio e o horário. Marque para repetir '
          'todo dia. O app avisa perto da hora e de novo se a tarefa ficar atrasada.',
      captionSeedHint:
          'função do app: lembrete de remédio como tarefa na agenda',
      sceneContextEn:
          'LOCATION: bedside table / kitchen counter with a closed pill organizer and water glass '
          '(front-3/4 shot — NO tablet). Professional caregiver in scrub beside 80+ (care-touch '
          'OK) while checking a PHONE held in hand with ONLY THE MATTE REAR CASE / BACK COVER '
          'visible to the camera (front screen 100% hidden from the camera lens — ZERO visible '
          'UI); family if present observes aside. HARD FAIL: visible phone screen, paper chart.',
      fixedCaption:
          "Crie uma tarefa na agenda com o nome do remédio e o horário. Marque para repetir "
          "todo dia.\n\n"
          "O app manda um aviso perto da hora, e outro se a tarefa ficar atrasada. Assim ninguém "
          "precisa decorar o horário.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #LembreteDeRemedio #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_avisos',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Receba o aviso no momento certo.',
      supportOnArt: 'Tarefa, atraso, entrada e saída.',
      objective:
          'Mostrar que a família recebe avisos no celular (tarefa nova, concluída, atraso, '
          'entrada e saída do cuidador) e que eles ficam na caixa de avisos do app.',
      narration:
          'Tarefa nova, tarefa concluída, atraso, entrada e saída do cuidador. Tudo chega '
          'como aviso no celular e fica guardado na caixa de avisos do app.',
      captionSeedHint: 'função do app: avisos e caixa de avisos',
      sceneContextEn:
          'LOCATION: sunlit living room (front-3/4 shot — NO tablet). Family member smiles '
          'calmly while checking a PHONE held in hand with ONLY THE MATTE REAR CASE / BACK COVER '
          'visible to the camera (front screen 100% hidden from the camera lens — ZERO visible '
          'notifications or UI). Professional caregiver in scrub with 80+ in the background '
          '(care-touch OK). HARD FAIL: visible phone screen or invented alert UI.',
      fixedCaption:
          "Tarefa nova, tarefa concluída, atraso, entrada e saída do cuidador. Tudo chega como "
          "aviso no celular e fica guardado na caixa de avisos do app.\n\n"
          "Toque no aviso e o Angel's Care abre direto na tela certa.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_ponto',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Hora combinada, hora registrada.',
      supportOnArt: 'Entrada e saída no celular, folha em PDF.',
      objective:
          'Mostrar o ponto: o profissional registra entrada e saída no celular, a família '
          'é avisada, aprova ou recusa atrasos e ausências, e recebe a folha em PDF.',
      narration:
          'O profissional registra a entrada e a saída pelo celular. A família é avisada na '
          'hora e, no fim do mês, a folha de ponto sai em PDF, com horas extras e banco de horas.',
      captionSeedHint: 'função do app: ponto digital com PDF',
      sceneContextEn:
          'LOCATION: home entrance / hallway at shift arrival (front-3/4 shot — NO time-clock '
          'hardware, NO paper sheet). Professional caregiver in scrub holds a PHONE in hand '
          'clocking in, while family member at a respectful gap checks their own PHONE — BOTH '
          'phones seen ONLY FROM THEIR MATTE REAR CASE / BACK COVER (front screens 100% hidden '
          'from the camera lens — ZERO visible UI); 80+ relative nearby. '
          'HARD FAIL: visible phone screen, time clock hardware, paper sheets.',
      fixedCaption:
          "O profissional registra a entrada e a saída pelo celular, com a localização, se "
          "estiver ativada. O app lembra o horário e a família é avisada na hora.\n\n"
          "Se houver atraso, ausência ou atestado, a família vê o motivo e aprova ou recusa.\n\n"
          "No fim do mês, a folha de ponto sai em PDF, com horas extras e banco de horas.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #PontoDigital #Cuidador #CuidadoDeIdosos",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_sos',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Se precisar, é só segurar.',
      supportOnArt: 'Foi sem querer? Toque em Estou bem.',
      objective:
          'Mostrar o botão de emergência do Modo Assistido: segurar, contagem de segurança, '
          '"Estou bem" para cancelar, áudio de 10 segundos e aviso à família e aos cuidadores.',
      narration:
          'No Modo Assistido, o celular tem um botão grande de emergência. Ao segurar, o app '
          'faz uma contagem. Foi sem querer? Toque em Estou bem. Se não cancelar, grava o som '
          'do ambiente por 10 segundos e avisa a família e os cuidadores.',
      captionSeedHint: 'função do app: botão SOS do Modo Assistido',
      sceneContextEn:
          'LOCATION: warm living room armchair (front-3/4 shot — no fear tone, no hospital). '
          '80+ person holds a PHONE comfortably in both hands with ONLY THE MATTE REAR CASE / '
          'BACK COVER visible to the camera (front screen faces the 80+ person, 100% hidden from '
          'the camera lens — ZERO visible buttons or UI). Professional caregiver in scrub beside '
          'them (care-touch OK). HARD FAIL: visible phone screen, wearable devices.',
      fixedCaption:
          "No Modo Assistido, o celular do idoso tem um botão grande de emergência. Ao segurar, "
          "o app faz uma contagem de segurança. Foi sem querer? É só tocar em \"Estou bem\".\n\n"
          "Se não cancelar, o app grava o som do ambiente por 10 segundos e avisa a família e os "
          "cuidadores.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #BotaoDePanico #CuidadoDeIdosos #Seguranca",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_queda',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Caiu? O app avisa.',
      supportOnArt: 'Você escolhe a sensibilidade.',
      objective:
          'Mostrar o sensor de quedas: o celular percebe a queda, faz a contagem e, sem '
          'cancelamento, avisa família e cuidadores; a sensibilidade é ajustável.',
      narration:
          'O sensor do celular percebe uma queda. O aparelho faz a contagem e, sem '
          'cancelamento, avisa a família e os cuidadores. Você escolhe a sensibilidade, '
          'de muito baixa a muito alta.',
      captionSeedHint:
          'função do app: sensor de quedas com sensibilidade ajustável',
      sceneContextEn:
          'LOCATION: sunlit home hallway (front-3/4 shot — no fall shown, no fear tone). '
          'A PHONE rests visibly in the 80+ person\'s cardigan pocket while a family member '
          'aside adjusts settings on a PHONE held in hand with ONLY THE MATTE REAR CASE / BACK '
          'COVER visible to the camera (front screen 100% hidden from the camera lens — ZERO '
          'visible sliders or UI). Professional caregiver in scrub nearby. '
          'HARD FAIL: visible phone screen, wearables.',
      fixedCaption:
          "O sensor do celular percebe uma queda. O aparelho faz a contagem e, sem "
          "cancelamento, avisa a família e os cuidadores.\n\n"
          "Você escolhe a sensibilidade, de muito baixa a muito alta, conforme a rotina do seu "
          "familiar.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #SensorDeQuedas #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_zona',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Saiba se ele saiu de casa.',
      supportOnArt: 'Zona Segura e aviso ao sair e ao voltar.',
      objective:
          'Mostrar a localização no mapa e a Zona Segura ao redor de casa, com aviso à '
          'família quando o assistido sai do limite e quando volta.',
      narration:
          'Veja no mapa onde o assistido está. Defina uma Zona Segura ao redor de casa. Se ele '
          'sair do limite, a família recebe um aviso. Quando volta, o app avisa de novo.',
      captionSeedHint: 'função do app: localização e Zona Segura',
      sceneContextEn:
          'LOCATION: bright kitchen counter near a window (front-3/4 shot — NO wearables). '
          'Family member checks a PHONE held in hand with ONLY THE MATTE REAR CASE / BACK COVER '
          'visible to the camera (front screen 100% hidden from the camera lens — ZERO visible '
          'map or UI). Professional caregiver in scrub with 80+ in the background (care-touch OK). '
          'HARD FAIL: visible phone screen, GPS trackers, wearables.',
      fixedCaption:
          "Veja no mapa, em tempo real, onde o assistido está. Defina uma Zona Segura ao redor "
          "de casa.\n\n"
          "Se ele sair do limite, a família recebe um aviso. Quando volta, o app avisa de novo.\n\n"
          "Mais liberdade para ele e mais calma para você.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #ZonaSegura #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_reembolso',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Comprou? Registra e envia.',
      supportOnArt: 'Foto do cupom e resposta da família.',
      objective:
          'Mostrar o reembolso: o cuidador lança o gasto com foto do cupom, a família aprova '
          'ou recusa com motivo e, depois de pagar, marca como pago e guarda o recibo.',
      narration:
          'O cuidador lança o gasto no app e anexa a foto do cupom. A família vê o valor e '
          'aprova ou recusa, com o motivo. Depois de pagar, marque como pago e guarde o recibo.',
      captionSeedHint: 'função do app: reembolso de despesas com comprovante',
      sceneContextEn:
          'LOCATION: kitchen table with a pharmacy/grocery bag and a blank store receipt slip '
          '(front-3/4 shot — NO tablet). Professional caregiver in scrub holds a PHONE above the '
          'receipt to photograph it, while family member across with a respectful gap checks their '
          'own PHONE — BOTH phones seen ONLY FROM THEIR MATTE REAR CASE / BACK COVER (front '
          'screens 100% hidden from the camera lens — ZERO visible UI). '
          'HARD FAIL: visible phone screen, cash handover as the hero.',
      fixedCaption:
          "O cuidador lança o gasto no app e anexa a foto do cupom. A família vê o valor e "
          "aprova ou recusa, com o motivo.\n\n"
          "Depois de pagar, marque como pago e guarde o recibo. O pagamento acontece fora do "
          "app, mas tudo fica registrado.\n\n"
          "$premiumFamilyLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_avaliacao',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Quem cuidou, a família avalia.',
      supportOnArt: 'Estrelas e comentário de quem usou.',
      objective:
          'Mostrar que, depois de um contrato, família e profissional se avaliam com estrelas '
          'e comentário, e que ver as avaliações é recurso Premium.',
      narration:
          'Depois de um contrato, família e profissional podem se avaliar com estrelas e um '
          'comentário. Assim, quem procura um cuidador conhece a experiência de outras famílias.',
      captionSeedHint: 'função do app: avaliações com estrelas e comentário',
      sceneContextEn:
          'LOCATION: warm living room (front-3/4 shot — NO tablet). Family member holds a PHONE '
          'in hand with ONLY THE MATTE REAR CASE / BACK COVER visible to the camera (front screen '
          '100% hidden from the camera lens — ZERO visible stars or UI). Professional caregiver '
          'in scrub smiles nearby with a respectful gap, no touch; 80+ relative in background. '
          'HARD FAIL: visible phone screen, invented review UI.',
      fixedCaption:
          "Depois de um contrato, família e profissional podem se avaliar com estrelas e um "
          "comentário.\n\n"
          "Assim, quem procura um cuidador conhece a experiência de outras famílias. E o bom "
          "profissional é reconhecido.\n\n"
          "Para ver as avaliações é preciso ter Premium.\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_app_profissional',
      lens: AngelsCareTipLens.caregiver,
      audience: PieceAudience.caregiver,
      hookOnArt: 'Mostre o seu cuidado.',
      supportOnArt: 'Perfil com habilidades, valores e vídeo.',
      objective:
          'Mostrar ao CUIDADOR que no app ele monta o perfil (habilidades, valores, horários, '
          'vídeo de apresentação), vê oportunidades perto de casa e a média de valores da região.',
      narration:
          'Cuidador, monte seu perfil no Angel\'s Care: habilidades, valores, horários e um '
          'vídeo de apresentação. Veja as oportunidades perto de você e a média de valores da sua região.',
      captionSeedHint: 'função do app: perfil do profissional e oportunidades',
      sceneContextEn:
          'LOCATION: bright home table (front-3/4 shot — NO family member in the scene, NO '
          'tablet). Professional caregiver in scrub sits using a PHONE held in hand with ONLY THE '
          'MATTE REAR CASE / BACK COVER visible to the camera (front screen faces the caregiver, '
          '100% hidden from the camera lens — ZERO visible profile cards or UI). '
          'HARD FAIL: visible phone screen, job boards of other brands.',
      fixedCaption:
          "Cuidador, monte seu perfil no Angel's Care: habilidades, valores, horários e um "
          "vídeo de apresentação.\n\n"
          "Veja as oportunidades perto de você e descubra a média de valores da sua região.\n\n"
          "O seu trabalho merece ser encontrado.\n\n"
          "O vídeo de apresentação e a média de valores são recursos Premium.\n\n"
          "#AngelsCare #Cuidador #CuidadorDeIdosos #Oportunidade",
    ),
    // —— Funcionalidades do SITE (tela grande, no computador) ——
    // —— SITE features (big screen, on the computer) ——
    AngelsCareTipTheme(
      id: 'ac_site_busca',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Procure com calma, na tela grande.',
      supportOnArt: 'Busca e filtros no site.',
      objective:
          'Mostrar à FAMÍLIA que, no site do Angel\'s Care, ela busca profissionais em tela '
          'grande, aplica filtros, abre o perfil e salva os favoritos para decidir com calma.',
      narration:
          'Escolher quem vai cuidar pede calma. No site do Angel\'s Care, você busca '
          'profissionais na tela grande, usa os filtros, abre o perfil e salva os favoritos.',
      captionSeedHint: 'função do site: buscar e salvar profissionais',
      sceneContextEn:
          'LOCATION: home office desk / dining table (shot from across the desk — front-3/4 of '
          'the person). Adult family member sits at an open LAPTOP seen ONLY FROM ITS OUTER BACK '
          'LID (laptop screen faces the user, 100% hidden from the camera lens — ZERO visible '
          'website UI or cards), typing/using the trackpad calmly. No other people in the scene. '
          'HARD FAIL: visible laptop/phone screen, phone as the hero.',
      fixedCaption:
          "Escolher quem vai cuidar pede calma. No site do Angel's Care, você busca "
          "profissionais na tela grande do computador.\n\n"
          "Use os filtros, abra o perfil e salve os favoritos para comparar depois.\n\n"
          "Para enviar o convite é preciso ter Premium.\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_agenda',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'A agenda em tela grande.',
      supportOnArt: 'Crie e acompanhe as tarefas no site.',
      objective:
          'Mostrar a Agenda Inteligente no site: calendário em tela grande para criar tarefas, '
          'ver o que já foi feito e o que está atrasado.',
      narration:
          'No site do Angel\'s Care, a agenda aparece em tela grande. Crie a tarefa, escolha '
          'o horário e acompanhe: verde é feita, amarelo está chegando, vermelho é atrasada.',
      captionSeedHint: 'função do site: Agenda Inteligente em tela grande',
      sceneContextEn:
          'LOCATION: living room desk (shot from across the desk — front-3/4 of the person). '
          'Adult family member sits at an open LAPTOP seen ONLY FROM ITS OUTER BACK LID (laptop '
          'screen faces the person, 100% hidden from the camera lens — ZERO visible calendar UI). '
          'Professional caregiver in scrub stands beside 80+ in the background (care-touch OK). '
          'HARD FAIL: visible screen, wall board, paper schedule.',
      fixedCaption:
          "No site do Angel's Care, a agenda aparece em tela grande. Crie a tarefa, escolha o "
          "horário e defina quem faz.\n\n"
          "Verde: feita. Amarelo: está chegando. Vermelho: atrasada.\n\n"
          "É a mesma agenda do app, então tudo fica igual no celular e no computador.\n\n"
          "$premiumFamilyLine\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #AgendaDeCuidados #CuidadoDeIdosos #Cuidador",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_chat',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Converse pelo computador.',
      supportOnArt: 'Convites e mensagens no site.',
      objective:
          'Mostrar que convites e conversas com o profissional também funcionam no site, '
          'no computador, com a mesma conversa do app.',
      narration:
          'Convites e mensagens também estão no site do Angel\'s Care. Responda no computador '
          'e continue a mesma conversa depois no celular.',
      captionSeedHint: 'função do site: convites e chat',
      sceneContextEn:
          'LOCATION: dining table (shot from across the table — front-3/4 of the person). '
          'Family member types comfortably at an open LAPTOP seen ONLY FROM ITS OUTER BACK LID '
          '(laptop screen faces the person, 100% hidden from the camera lens — ZERO visible chat '
          'bubbles or UI). Professional caregiver in scrub in the background beside 80+ '
          '(care-touch OK); no touch between family and caregiver. '
          'HARD FAIL: visible screen, phone calls, invented UI.',
      fixedCaption:
          "Convites e mensagens também estão no site do Angel's Care. Responda no computador, "
          "com mais conforto para escrever.\n\n"
          "A conversa é a mesma do app. Você começa em um e continua no outro.\n\n"
          "$premiumFamilyLine\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_contrato',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'O combinado, claro na tela.',
      supportOnArt: 'Proposta e contrato em PDF, no site.',
      objective:
          'Mostrar que no site a família vê a proposta, acompanha os contratos e gera o PDF '
          'do contrato, tudo em tela grande.',
      narration:
          'No site do Angel\'s Care, você vê a proposta com valor, dias e turnos, acompanha '
          'seus contratos e gera o PDF quando precisar.',
      captionSeedHint: 'função do site: proposta e contrato em PDF',
      sceneContextEn:
          'LOCATION: dining table (shot from across the table — front-3/4 of the people). '
          'Family member sits at an open LAPTOP seen ONLY FROM ITS OUTER BACK LID (laptop screen '
          '100% hidden from the camera lens — ZERO visible UI). Professional caregiver in scrub '
          'sits across with a clear gap, no touch; 80+ relative in the background. '
          'HARD FAIL: visible screen, paper contract signing.',
      fixedCaption:
          "No site do Angel's Care, você vê a proposta com valor, dias e turnos, e acompanha "
          "seus contratos em tela grande.\n\n"
          "Precisa guardar ou conferir depois? Gere o PDF do contrato.\n\n"
          "Quando todos sabem o que foi combinado, o cuidado começa melhor.\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_ponto',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Confira a jornada do mês.',
      supportOnArt: 'Folha de ponto e banco de horas no site.',
      objective:
          'Mostrar que no site a família acompanha a folha de ponto do mês, as horas extras e o '
          'banco de horas, aprova pendências e baixa o PDF.',
      narration:
          'No site do Angel\'s Care, a família confere a folha de ponto do mês, as horas '
          'extras e o banco de horas, aprova as pendências e baixa o PDF. O profissional vê a '
          'própria folha.',
      captionSeedHint:
          'função do site: folha de ponto, horas extras e banco de horas',
      sceneContextEn:
          'LOCATION: sunlit home office desk (shot from across the desk — front-3/4 of the '
          'person). Family member sits with a coffee mug at an open LAPTOP seen ONLY FROM ITS '
          'OUTER BACK LID (laptop screen faces the person, 100% hidden from the camera lens — '
          'ZERO visible tables or UI). No other people in the scene. '
          'HARD FAIL: visible screen, time clock hardware, paper sheets.',
      fixedCaption:
          "No site do Angel's Care, a família confere a folha de ponto do mês, as horas extras "
          "e o banco de horas.\n\n"
          "Também aprova as pendências, como atraso ou ausência, e baixa o PDF. O profissional "
          "vê a própria folha.\n\n"
          "$premiumFamilyLine\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #PontoDigital #Cuidador #CuidadoDeIdosos",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_reembolso',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Gasto lançado, resposta rápida.',
      supportOnArt: 'Cupom e aprovação no site.',
      objective:
          'Mostrar o reembolso no site: o cuidador lança o gasto com a foto do cupom e a '
          'família aprova ou recusa, marca como pago e guarda o recibo.',
      narration:
          'No site do Angel\'s Care, o cuidador lança o gasto e envia a foto do cupom. A '
          'família vê o valor, aprova ou recusa com o motivo e, depois de pagar, marca como pago.',
      captionSeedHint: 'função do site: reembolso com cupom e aprovação',
      sceneContextEn:
          'LOCATION: kitchen table with a grocery bag and a blank receipt slip (shot from across '
          'the table — front-3/4 of the person). Family member sits at an open LAPTOP seen ONLY '
          'FROM ITS OUTER BACK LID (laptop screen 100% hidden from the camera lens — ZERO visible '
          'UI). No other people in the scene. HARD FAIL: visible screen, cash handover as hero.',
      fixedCaption:
          "No site do Angel's Care, o cuidador lança o gasto e envia a foto do cupom. A família "
          "vê o valor e aprova ou recusa, com o motivo.\n\n"
          "Depois de pagar, marque como pago e guarde o recibo. O pagamento acontece fora do "
          "app e do site, mas tudo fica registrado.\n\n"
          "$premiumFamilyLine\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_mapa',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Veja onde ele está, no mapa grande.',
      supportOnArt: 'Localização do assistido no site.',
      objective:
          'Mostrar à FAMÍLIA o mapa ao vivo do assistido no site do Angel\'s Care, em tela '
          'grande, com a localização atual dele.',
      narration:
          'No site do Angel\'s Care, o mapa mostra onde o assistido está, em tela grande. '
          'Você acompanha a localização e fica mais tranquilo durante o dia.',
      captionSeedHint: 'função do site: mapa de localização do assistido',
      sceneContextEn:
          'LOCATION: sunlit home desk (shot from across the desk — front-3/4 of the person). '
          'Family member looks calmly at an open LAPTOP seen ONLY FROM ITS OUTER BACK LID (laptop '
          'screen faces the user, 100% hidden from the camera lens — ZERO visible map or UI). '
          'No other people in the scene. HARD FAIL: visible screen, GPS trackers, wearables.',
      fixedCaption:
          "No site do Angel's Care, o mapa mostra onde o assistido está, em tela grande.\n\n"
          "Você acompanha a localização pelo computador e fica mais tranquilo durante o dia.\n\n"
          "$premiumFamilyLine\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #Localizacao #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_seguranca',
      lens: AngelsCareTipLens.family,
      audience: PieceAudience.family,
      hookOnArt: 'Ajuste a segurança pelo computador.',
      supportOnArt: 'Zona Segura e sensor de quedas no site.',
      objective:
          'Mostrar que no site a família ajusta a Zona Segura no mapa e a sensibilidade do '
          'sensor de quedas, e depois vê o histórico dos sensores.',
      narration:
          'No site do Angel\'s Care, você desenha a Zona Segura no mapa e escolhe a '
          'sensibilidade do sensor de quedas. Depois, veja o histórico dos sensores. Os avisos '
          'chegam pelo app.',
      captionSeedHint:
          'função do site: configurar Zona Segura e sensor de quedas',
      sceneContextEn:
          'LOCATION: home office desk (shot from across the desk — front-3/4 of the person). '
          'Family member sits calmly at an open LAPTOP seen ONLY FROM ITS OUTER BACK LID (laptop '
          'screen 100% hidden from the camera lens — ZERO visible sliders/maps or UI). '
          'No other people in the scene. HARD FAIL: visible screen, wearables, fear tone.',
      fixedCaption:
          "No site do Angel's Care, você ajusta a Zona Segura direto no mapa e escolhe a "
          "sensibilidade do sensor de quedas, de muito baixa a muito alta.\n\n"
          "Também vê o histórico dos sensores e das atividades do Modo Assistido.\n\n"
          "Os avisos continuam chegando pelo app, no celular.\n\n"
          "$premiumFamilyLine\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #ZonaSegura #SensorDeQuedas #CuidadoDeIdosos",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_cadastro',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Cadastre no seu ritmo.',
      supportOnArt: 'Perfil e necessidades, no site.',
      objective:
          'Mostrar que o cadastro e o perfil (contratante, assistido, necessidades, profissional) '
          'podem ser feitos e editados no site, com calma, em tela grande.',
      narration:
          'Cadastre e edite o perfil no site do Angel\'s Care, no seu ritmo. A família '
          'conta as necessidades do assistido. O profissional mostra habilidades e valores.',
      captionSeedHint: 'função do site: cadastro e perfil',
      sceneContextEn:
          'LOCATION: sunlit living room desk (shot from across the desk — front-3/4 of the '
          'person). Adult person types calmly at an open LAPTOP seen ONLY FROM ITS OUTER BACK LID '
          '(laptop screen 100% hidden from the camera lens — ZERO visible forms or UI). '
          'No other people in the scene. HARD FAIL: visible screen, paper forms.',
      fixedCaption:
          "Cadastre e edite o perfil no site do Angel's Care, no seu ritmo, em tela grande.\n\n"
          "A família conta as necessidades do assistido. O profissional mostra habilidades e "
          "valores.\n\n"
          "Perfil completo ajuda a encontrar a pessoa certa.\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
    AngelsCareTipTheme(
      id: 'ac_site_ajuda',
      lens: AngelsCareTipLens.both,
      audience: PieceAudience.mixedCare,
      hookOnArt: 'Ficou com dúvida? Pergunte.',
      supportOnArt: 'Angel Guide e suporte no site.',
      objective:
          'Mostrar a ajuda dentro do site: o Angel Guide responde dúvidas, e há suporte humano, '
          'perguntas frequentes e tutoriais.',
      narration:
          'Ficou com dúvida? No site do Angel\'s Care, pergunte ao Angel Guide. Se precisar, '
          'chame o suporte humano. Há também perguntas frequentes e tutoriais.',
      captionSeedHint: 'função do site: Angel Guide, suporte e tutoriais',
      sceneContextEn:
          'LOCATION: warm living room desk (shot from across the desk — front-3/4 of the person). '
          'Adult person uses an open LAPTOP seen ONLY FROM ITS OUTER BACK LID (laptop screen '
          'faces the user, 100% hidden from the camera lens — ZERO visible chat UI). '
          'No other people in the scene. HARD FAIL: visible screen, other chatbots or brands.',
      fixedCaption:
          "Ficou com dúvida? No site do Angel's Care, pergunte ao Angel Guide.\n\n"
          "Se precisar de uma pessoa, chame o suporte humano. Há também perguntas frequentes "
          "e tutoriais para você aprender no seu tempo.\n\n"
          "$siteCtaLine\n\n"
          "#AngelsCare #Cuidador #CuidadoDeIdosos #Familia",
    ),
  ];

  /// Nome curto de cada função, para o rótulo na tela.
  /// Short feature name, for the on-screen label.
  static const _shortNames = <String, String>{
    'ac_app_match': 'Match',
    'ac_app_chat': 'Chat e convite',
    'ac_app_proposta': 'Proposta e contrato',
    'ac_app_agenda': 'Agenda Inteligente',
    'ac_app_remedio': 'Lembrete de remédio',
    'ac_app_avisos': 'Avisos',
    'ac_app_ponto': 'Ponto',
    'ac_app_sos': 'Botão SOS',
    'ac_app_queda': 'Sensor de quedas',
    'ac_app_zona': 'Localização e Zona Segura',
    'ac_app_reembolso': 'Reembolso',
    'ac_app_avaliacao': 'Avaliações',
    'ac_app_profissional': 'Para o profissional',
    'ac_site_busca': 'Busca',
    'ac_site_agenda': 'Agenda',
    'ac_site_chat': 'Chat e convite',
    'ac_site_contrato': 'Proposta e contrato',
    'ac_site_ponto': 'Folha de ponto',
    'ac_site_reembolso': 'Reembolso',
    'ac_site_mapa': 'Localização',
    'ac_site_seguranca': 'Zona Segura e quedas',
    'ac_site_cadastro': 'Cadastro e perfil',
    'ac_site_ajuda': 'Angel Guide e suporte',
  };

  /// Tipo do post AC para a tela: "FUNCIONALIDADE DO APP · Match" ou "DICA".
  /// AC post type for the screen: "FUNCIONALIDADE DO APP · Match" or "DICA".
  static String kindLabelPt(String hookOnArt) {
    final t = byHook(hookOnArt);
    if (t == null) return 'DICA';
    final name = _shortNames[t.id];
    final kind = t.id.startsWith('ac_site_')
        ? 'FUNCIONALIDADE DO SITE'
        : 'FUNCIONALIDADE DO APP';
    return name == null ? kind : '$kind · $name';
  }

  /// Ganchos de todos os temas (app + site), para o rodízio sem repetição.
  /// Hooks of all themes (app + site), for the no-repeat rotation.
  static List<String> get hooks => [for (final t in themes) t.hookOnArt];

  /// Tema pelo gancho exato da arte (null se não for post de funcionalidade).
  /// Theme by the exact on-art hook (null if not a feature post).
  static AngelsCareTipTheme? byHook(String hookOnArt) {
    final key = HookRotation.normalize(hookOnArt);
    if (key.isEmpty) return null;
    for (final t in themes) {
      if (HookRotation.normalize(t.hookOnArt) == key) return t;
    }
    return null;
  }

  /// Legenda oficial fixa do post de funcionalidade, ou null.
  /// Fixed official caption of the feature post, or null.
  static String? captionForHook(String hookOnArt) =>
      byHook(hookOnArt)?.fixedCaption;

  /// Cluster visual/semântico de cada funcionalidade (evita colidir com dicas do mesmo tema).
  /// Visual/semantic cluster for each feature (avoids colliding with tips on the same subject).
  static const _featureClusters = <String, String>{
    'ac_app_match': 'busca_match',
    'ac_app_chat': 'chat_conversa',
    'ac_app_proposta': 'contrato_proposta',
    'ac_app_agenda': 'agenda_rotina',
    'ac_app_remedio': 'remedio',
    'ac_app_avisos': 'avisos_push',
    'ac_app_ponto': 'ponto_jornada',
    'ac_app_sos': 'sos_emergencia',
    'ac_app_queda': 'queda_seguranca',
    'ac_app_zona': 'zona_mapa',
    'ac_app_reembolso': 'reembolso_despesas',
    'ac_app_avaliacao': 'avaliacao_estrelas',
    'ac_app_profissional': 'perfil_profissional',
    'ac_site_busca': 'busca_match',
    'ac_site_agenda': 'agenda_rotina',
    'ac_site_chat': 'chat_conversa',
    'ac_site_contrato': 'contrato_proposta',
    'ac_site_ponto': 'ponto_jornada',
    'ac_site_reembolso': 'reembolso_despesas',
    'ac_site_mapa': 'zona_mapa',
    'ac_site_seguranca': 'queda_seguranca',
    'ac_site_cadastro': 'perfil_profissional',
    'ac_site_ajuda': 'ajuda_suporte',
  };

  /// Cluster visual/semântico de qualquer gancho AC (dica ou funcionalidade).
  /// Visual/semantic cluster of any AC hook (tip or feature).
  static String conceptClusterForHook(String hookOnArt) {
    final feat = byHook(hookOnArt);
    if (feat != null) return _featureClusters[feat.id] ?? feat.id;
    final tip = AngelsCareTipStrategy.byHook(hookOnArt);
    if (tip != null) {
      return tip.conceptCluster.isNotEmpty ? tip.conceptCluster : tip.id;
    }
    return '';
  }

  /// Lente editorial de qualquer gancho AC (dica ou funcionalidade).
  /// Editorial lens of any AC hook (tip or feature).
  static AngelsCareTipLens? lensForAnyHook(String hookOnArt) =>
      byHook(hookOnArt)?.lens ?? AngelsCareTipStrategy.byHook(hookOnArt)?.lens;

  /// Alterna estritamente funcionalidades do APP numa vez e do SITE na seguinte.
  /// Strictly alternates APP features on one turn and SITE features on the next.
  static List<AngelsCareTipTheme> pickFeaturePool({
    required Iterable<String> recentHooksNewestFirst,
    required int seed,
    int? weekSalt,
  }) {
    for (final h in recentHooksNewestFirst) {
      final prev = byHook(h);
      if (prev == null) continue;
      // Última funcionalidade foi do site → agora é vez do app, e vice-versa.
      // Latest feature was site → now it is app's turn, and vice versa.
      return prev.id.startsWith('ac_site_') ? appThemes : siteThemes;
    }
    if (weekSalt != null) {
      return weekSalt.isEven ? appThemes : siteThemes;
    }
    return seed.isEven ? appThemes : siteThemes;
  }

  /// É a vez de um post de funcionalidade? Sim se nenhum dos últimos
  /// [cycleLength] − 1 ganchos da marca (mais novo primeiro) é de funcionalidade.
  /// Is it a feature post's turn? Yes if none of the last [cycleLength] − 1 brand
  /// hooks (newest first) is a feature hook.
  static bool isFeatureTurn(Iterable<String> recentHooksNewestFirst) {
    var seen = 0;
    for (final h in recentHooksNewestFirst) {
      if (HookRotation.normalize(h).isEmpty) continue;
      if (byHook(h) != null) return false;
      seen++;
      if (seen >= cycleLength - 1) break;
    }
    return true;
  }
}
