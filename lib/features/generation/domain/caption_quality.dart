/// Regras puras de legenda (sem Firebase) — usadas na UI, serviço e testes.
/// Pure caption rules (no Firebase) — used by UI, service and tests.

import 'angels_care_caption_bank.dart';

/// Substitui a sigla "IA"/"IAs" por "Inteligência Artificial" em textos de post.
/// Replaces the "IA"/"IAs" abbreviation with "Inteligência Artificial" in post copy.
///
/// Preserva o verbo minúsculo "ia" em português (ex.: "ela ia limpar").
/// Preserves the lowercase Portuguese verb "ia" (e.g. "ela ia limpar").
String expandAiAbbreviationPt(String raw) {
  if (raw.isEmpty) return raw;
  var s = raw;
  s = s.replaceAll(
    RegExp(r'#IAs?\b', caseSensitive: false),
    '#InteligenciaArtificial',
  );
  s = s.replaceAll(
    RegExp(r'\bcomo as IAs,\s*as ferramentas\b'),
    'como a Inteligência Artificial, as ferramentas',
  );
  s = s.replaceAll(
    RegExp(r'\bferramentas\s+de\s+IAs\b'),
    'ferramentas de Inteligência Artificial',
  );
  s = s.replaceAll(
    RegExp(
      r'\b(várias|varias|duas|três|tres|muitas|outras|essas|estas)\s+IAs\b',
      caseSensitive: false,
    ),
    r'$1 soluções de Inteligência Artificial',
  );
  s = s.replaceAll(RegExp(r'\bas\s+IAs\b'), 'a Inteligência Artificial');
  s = s.replaceAll(
    RegExp(r'\bIAs\b'),
    'soluções de Inteligência Artificial',
  );
  s = s.replaceAll(
    RegExp(r'(?<!\b(?:ELE|ELA|VOCÊ|VOCE|QUEM|NÃO|NAO|JÁ|JA|AINDA)\s)\bIA\b'),
    'Inteligência Artificial',
  );
  return s;
}

/// Placeholder oficial até anexar o still (não há aprovação de still no app).
/// Official placeholder until the still is attached (no in-app still approval).
String captionPendingStillPlaceholder(String brandLabel) {
  return 'A legenda final será gerada automaticamente '
      'ao anexar o still ($brandLabel).';
}

/// Placeholder / instrução — ainda não é legenda publicável.
/// Placeholder / instruction — not a publishable caption yet.
bool isCaptionPlaceholder(String raw) {
  final c = raw.trim().toLowerCase();
  if (c.isEmpty) return true;
  if (c.contains('legenda final será gerada')) return true;
  if (c.contains('depois que o still for aprovado')) return true;
  if (c.contains('ao anexar o still')) return true;
  if (c.startsWith('revise o prompt')) return true;
  if (c.startsWith('revise o texto')) return true;
  return false;
}

/// Texto que é instrução de geração, não legenda publicável.
/// Text that is a generation instruction, not a publishable caption.
bool looksLikeCaptionInstruction(String raw) {
  final t = raw.toLowerCase();
  const markers = <String>[
    'escreva a legenda',
    'gere a legenda',
    'gerar legenda',
    'montar legenda',
    'caption:',
    'return only json',
    'imageprompt',
    'publicar uma dica',
    'afirmar a gadget',
    'tom b2b',
    'sem hype vazio',
    'objetivo:',
    'briefing:',
    'creative brief',
    'execução do prompt',
    'execução do brief',
    'non-negotiable',
    'golden rule',
  ];
  for (final m in markers) {
    if (t.contains(m)) return true;
  }
  return false;
}

/// Mistura de marca óbvia (ex.: GAT com fecho de cuidado AC).
/// Obvious brand mix (e.g. GAT with AC care closing).
bool looksLikeBrandMixedCaption(String raw, {required String brandLabel}) {
  final t = raw.toLowerCase();
  final brand = brandLabel.toLowerCase();
  if (brand.contains('gadget') && t.contains('rotina de cuidado')) {
    return true;
  }
  if (brand.contains('gadget') &&
      (t.contains('#angelscare') ||
          t.contains('#cuidadocomcarinho') ||
          t.contains('#cuidadoidoso'))) {
    return true;
  }
  if ((brand.contains('angel') || brand.contains("angel's")) &&
      t.contains('#gadgetapps') &&
      !t.contains('#angelscare')) {
    return true;
  }
  return false;
}

/// Legenda curta demais para seguir ao motion/publicar com confiança.
/// Caption too short to proceed to motion/publish with confidence.
bool isCaptionTooThin(String raw, {int minChars = 40}) {
  return raw.trim().length < minChars;
}

/// Contrato do cliente Dart ao aceitar retorno da CF caption-from-still.
/// Dart client contract when accepting CF caption-from-still response.
///
/// Espelha `_captionFromStillViaCloudFunction` em generation_service.
/// Mirrors `_captionFromStillViaCloudFunction` in generation_service.
bool isAcceptableCloudFunctionCaption(
  String raw, {
  required String brandLabel,
  int minChars = 40,
}) {
  final cap = raw.trim();
  if (cap.length < minChars) return false;
  if (cap == captionPendingStillPlaceholder(brandLabel)) return false;
  if (isCaptionPlaceholder(cap)) return false;
  if (looksLikeCaptionInstruction(cap)) return false;
  if (looksLikeBrandMixedCaption(cap, brandLabel: brandLabel)) return false;
  // AC: rejeita legenda que vende quadro/cartaz na parede.
  // AC: reject captions that sell a wall chart.
  if (brandLabel.toLowerCase().contains('angel') &&
      AngelsCareCaptionBank.pushesWallBoard(cap)) {
    return false;
  }
  return true;
}

/// Pode liberar “aprovar legenda e gerar vídeo” mesmo com rascunho fino.
/// May unlock “approve caption and generate video” even with a thin draft.
///
/// Regra de produto: o motion NÃO espera a CF da legenda para sempre.
/// Product rule: motion does NOT wait forever on the caption CF.
bool canStartMotionWithCaption(String raw) => true;

/// Preferência: legenda pronta (não placeholder e com corpo mínimo).
/// Preference: ready caption (not placeholder and with minimum body).
bool isCaptionReadyForApprove(String raw) {
  return !isCaptionPlaceholder(raw) && !isCaptionTooThin(raw);
}

/// Rótulo do CTA de motion conforme estado da legenda.
/// Motion CTA label according to caption state.
String motionCaptionCtaLabelPt({
  required bool captionPlaceholder,
  required bool isRetry,
}) {
  if (isRetry) return 'Anexar vídeo de novo (IA externa)';
  if (captionPlaceholder) return 'Anexar vídeo (IA externa)';
  return 'Anexar vídeo (IA externa)';
}

/// CTA derivado direto da legenda + status (amarrado à UI).
/// CTA derived straight from caption + status (wired to UI).
String motionCaptionCtaFromCaption({
  required String caption,
  required bool isRetry,
}) {
  return motionCaptionCtaLabelPt(
    captionPlaceholder: isCaptionPlaceholder(caption),
    isRetry: isRetry,
  );
}

/// Confere se a legenda cita o gancho/assunto do still (heurística leve).
/// Checks whether the caption cites the still hook/subject (light heuristic).
bool captionAlignsWithStillHook({
  required String caption,
  required String hookOnArt,
  String supportOnArt = '',
}) {
  final cap = caption.trim().toLowerCase();
  if (cap.isEmpty || isCaptionPlaceholder(cap)) return false;
  final tokens = <String>{
    ..._significantTokens(hookOnArt),
    ..._significantTokens(supportOnArt),
  };
  if (tokens.isEmpty) return true;
  var hits = 0;
  for (final t in tokens) {
    if (cap.contains(t)) hits++;
  }
  // Pelo menos 1 token forte do hook/support.
  // At least 1 strong token from hook/support.
  return hits >= 1;
}

Set<String> _significantTokens(String raw) {
  final out = <String>{};
  for (final part in raw.toLowerCase().split(RegExp(r'[^a-zà-ú0-9]+'))) {
    final t = part.trim();
    if (t.length < 4) continue;
    const stop = {
      'para',
      'com',
      'como',
      'isso',
      'esta',
      'este',
      'essa',
      'esse',
      'mais',
      'muito',
      'sobre',
      'quando',
      'ainda',
      'pode',
      'pelo',
      'pela',
      'dos',
      'das',
      'uma',
      'uns',
    };
    if (stop.contains(t)) continue;
    out.add(t);
  }
  return out;
}
