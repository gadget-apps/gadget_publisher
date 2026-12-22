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

  /// Exceção às travas de "tela/props em branco" só nos posts de funcionalidade.
  /// Exception to the "screen/blank props" locks, feature posts only.
  static const appScreenExceptionEn =
      'APP SCREEN EXCEPTION (APP-FEATURE POST — overrides any earlier ban on screens/UI '
      'mockups for THIS piece only): the phone/tablet in the scene MUST show the Angel\'s Care '
      'app as a SIMPLE, clean UI drawn only with shapes, icons, colored status dots, cards, '
      'a map circle or chat bubbles, exactly as described in the scene context. '
      'The device is used naturally (over-the-shoulder, 3/4 angle, person looks at the screen) — '
      'NEVER turned toward the camera lens. '
      'No readable small text, no invented screens, no other app brands, no code/metrics. '
      'The tip is still the overlay type — never written on the screen or on other props.';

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

  /// Exceção às travas de "tela/props em branco" nos posts de funcionalidade do SITE.
  /// Exception to the "screen/blank props" locks, SITE feature posts.
  static const siteScreenExceptionEn =
      'SITE SCREEN EXCEPTION (SITE-FEATURE POST — overrides any earlier ban on screens/UI '
      'mockups for THIS piece only): the LAPTOP (or desktop monitor) in the scene MUST show the '
      'Angel\'s Care WEBSITE user area as a SIMPLE, clean wide-desktop UI (side menu + content) '
      'drawn only with shapes, icons, cards, colored status dots, a calendar grid, a map circle '
      'or chat bubbles, exactly as described in the scene context. '
      'The laptop is used naturally (over-the-shoulder, 3/4 angle, person looks at the screen) — '
      'NEVER turned toward the camera lens. '
      'No readable small text, no readable web address, no invented screens, no other brands, '
      'no code/metrics. The tip is still the overlay type — never written on the screen or on other props.';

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
          'LOCATION: living room table. Adult family member uses a PHONE (screen angled 3/4, never toward the camera) showing the '
          'Angel\'s Care caregiver search: a list of caregiver cards with photo, star rating, '
          'distance and a filter button (no invented screens). 80+ relative sits nearby. '
          'Phone/app is the hero prop; no care-touch by the family. '
          'HARD FAIL: wall board, paper list, features not in the app.',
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
          'LOCATION: sofa or dining table. Family member and a professional caregiver in scrub '
          'each look at their own PHONE showing the Angel\'s Care chat (message bubbles, simple '
          'text box). Gap between them, no touch; 80+ relative nearby. '
          'Phone/app is the hero prop. HARD FAIL: phone calls, other messaging apps, '
          'invented contact-detail screens.',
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
          'LOCATION: dining table. Family member and professional caregiver review the same '
          'PHONE or tablet showing an Angel\'s Care proposal screen (value, days, shifts) and a '
          'contract summary. Gap between them, no touch; 80+ relative nearby. '
          'App screen is the hero. HARD FAIL: paper contract signing, features not in the app.',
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
          'LOCATION: kitchen / dining table. A PHONE shows the Angel\'s Care agenda: a list of '
          'tasks with times and three status colors (green done, yellow close, red late). '
          'Professional caregiver in scrub beside 80+ taps a task as done (care-touch OK); '
          'family if present observes aside. App is the hero prop. '
          'HARD FAIL: wall board, paper schedule.',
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
          'LOCATION: bedside table / kitchen with a pill organizer. A PHONE shows an Angel\'s '
          'Care push notification about a task at a given time and the agenda task named after '
          'a medicine, set to repeat daily. Professional caregiver in scrub beside 80+ '
          '(care-touch OK); family if present observes aside. '
          'HARD FAIL: showing who gave the medicine, dose, stock or leaflet screens (not in the app).',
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
          'LOCATION: living room. Family member looks at a PHONE with Angel\'s Care push '
          'notifications stacked on the lock screen and an in-app notification inbox list. '
          'Professional caregiver in scrub with 80+ in the background (care-touch OK). '
          'App/phone is the hero. HARD FAIL: invented alert types.',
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
          'LOCATION: home entrance / hallway. Professional caregiver in scrub taps a clock-in '
          'button on a PHONE showing the Angel\'s Care time-tracking screen (entry/exit). '
          'Family member on the other side reads an arrival notification on their own phone; '
          'gap between them, no touch; 80+ relative nearby. '
          'HARD FAIL: time clock hardware, paper sheets, features not in the app.',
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
          'LOCATION: living room armchair. 80+ person holds a large emergency button on a '
          'PHONE in Assisted Mode (big round button, countdown, and a clear "Estou bem" button). '
          'Professional caregiver in scrub beside them (care-touch OK). '
          'No fear tone, no hospital. HARD FAIL: wearable devices, features not in the app.',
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
          'LOCATION: hallway with a PHONE in the 80+ person\'s pocket and a second PHONE in the '
          'family member\'s hand showing the Angel\'s Care fall-sensor setting: a slider with five '
          'levels from "Muito Baixa" to "Muito Alta". Professional caregiver in scrub nearby. '
          'No fall shown, no fear tone. HARD FAIL: wearables, invented screens.',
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
          'LOCATION: family member at a kitchen counter looking at a PHONE with the Angel\'s Care '
          'map: a circle (Zona Segura) around a house icon and a pin of the assisted person. '
          'Professional caregiver in scrub with 80+ in the background (care-touch OK). '
          'HARD FAIL: GPS trackers, wearables, invented screens.',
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
          'LOCATION: kitchen table with a grocery bag and a receipt. Professional caregiver in '
          'scrub photographs the receipt with a PHONE showing the Angel\'s Care expense form '
          '(value, photo attached). Family member on the other side reads it on their own phone; '
          'gap between them, no touch. HARD FAIL: cash handover as the hero, payment inside the app.',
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
          'LOCATION: living room. Family member uses a PHONE (screen angled 3/4, never toward the camera) showing the Angel\'s Care rating '
          'screen: five stars and a comment box. Professional caregiver in scrub smiles nearby; '
          'gap between them, no touch; 80+ relative in the background. '
          'HARD FAIL: public review sites, invented screens.',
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
          'LOCATION: professional caregiver in scrub sits at a table at home using a PHONE (screen angled 3/4, never toward the camera) showing '
          'their Angel\'s Care profile: photo, skills, rates, a video thumbnail, and a list of nearby '
          'opportunities. No family member in the scene. '
          'HARD FAIL: job boards of other brands, invented screens.',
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
          'LOCATION: home office desk / dining table. Adult family member sits at a LAPTOP '
          '(screen angled 3/4, never toward the camera) showing the Angel\'s Care website '
          'search: a wide list of caregiver cards with photo and star rating, a filter panel '
          'on the side and a saved-favorites tab. No other people in the scene. '
          'HARD FAIL: other websites, phone as the hero, invented screens.',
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
          'LOCATION: living room desk. Adult family member sits at a LAPTOP (screen angled 3/4, '
          'never toward the camera) showing the Angel\'s Care website agenda: a calendar grid '
          'with task cards in three status colors (green done, yellow close, red late) and an '
          '"add task" button. Professional caregiver in scrub stands beside 80+ in the background '
          '(care-touch OK); family observes aside. Laptop is the hero prop. '
          'HARD FAIL: wall board, paper schedule, features not on the site.',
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
          'LOCATION: dining table. Family member sits at a LAPTOP (screen angled 3/4, never toward '
          'the camera) showing the Angel\'s Care website messages: a list of conversations on '
          'the left and chat bubbles on the right. Professional caregiver in scrub in the '
          'background beside 80+ (care-touch OK); no touch between family and caregiver. '
          'HARD FAIL: phone calls, other messaging apps, invented screens.',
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
          'LOCATION: dining table. Family member sits at a LAPTOP (screen angled 3/4, never toward '
          'the camera) showing the Angel\'s Care website contracts: a list of contracts with '
          'status chips and a contract summary with a "PDF" button. Professional caregiver in '
          'scrub sits at the other side of the table; gap between them, no touch; 80+ relative '
          'in the background. HARD FAIL: paper contract signing, features not on the site.',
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
          'LOCATION: home office desk. Family member sits at a LAPTOP (screen angled 3/4, never '
          'toward the camera) showing the Angel\'s Care website time sheet: a monthly table of '
          'days with entry/exit blocks, a bank-of-hours bar and a "PDF" button. '
          'No other people in the scene. HARD FAIL: time clock hardware, paper sheets, '
          'features not on the site.',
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
          'LOCATION: kitchen table with a grocery bag and a receipt. Family member sits at a '
          'LAPTOP (screen angled 3/4, never toward the camera) showing the Angel\'s Care '
          'website expenses: a list of expense cards, a receipt photo and two buttons '
          '(approve / refuse). No other people in the scene. '
          'HARD FAIL: cash handover as the hero, payment inside the site.',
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
          'LOCATION: family member at a desk looking at a LAPTOP (screen angled 3/4, never toward '
          'the camera) showing the Angel\'s Care website map: a wide map with a circle around a '
          'house icon and a pin of the assisted person. No other people in the scene. '
          'HARD FAIL: GPS trackers, wearables, invented screens.',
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
          'LOCATION: home office desk. Family member sits at a LAPTOP (screen angled 3/4, never '
          'toward the camera) showing the Angel\'s Care website settings: a map with a circle '
          '(Zona Segura) around a house icon, and a slider with five levels for the fall sensor. '
          'No other people in the scene. HARD FAIL: wearables, invented screens, alarms or fear tone.',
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
          'LOCATION: living room desk. Adult person sits at a LAPTOP (screen angled 3/4, never '
          'toward the camera) showing the Angel\'s Care website profile form: photo area, '
          'fields in simple cards and chips for needs or skills. No other people in the scene. '
          'HARD FAIL: paper forms, invented screens, fields not on the site.',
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
          'LOCATION: living room desk. Adult person sits at a LAPTOP (screen angled 3/4, never '
          'toward the camera) showing the Angel\'s Care website help: a chat panel with '
          'message bubbles and a "falar com o suporte" button. No other people in the scene. '
          'HARD FAIL: other chatbots or brands, invented screens.',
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
