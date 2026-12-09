/// Detecta falha de saldo/crédito da ImagineArt (API ou CF).
/// Detects ImagineArt balance/credit failure (API or CF).
bool isImagineArtNoCreditError(Object error) {
  final blob = error.toString().toLowerCase();
  if (blob.contains('resource-exhausted')) return true;
  if (RegExp(r'\b402\b').hasMatch(blob)) return true;
  const needles = <String>[
    'no credit',
    'no credits',
    'out of credit',
    'out of credits',
    'insufficient credit',
    'insufficient credits',
    'insufficient balance',
    'payment required',
    'sem saldo',
    'sem crédito',
    'sem credito',
    'crédito insuficiente',
    'credito insuficiente',
    'saldo insuficiente',
    'quota exceeded',
    'credit limit',
    'credits exhausted',
    'balance exhausted',
    'imagineart_no_credits',
  ];
  return needles.any(blob.contains);
}

/// Mensagem padrão ao cair no próximo motor automático (Vertex Veo).
/// Default message when falling back to the next automatic engine (Vertex Veo).
const imagineArtNoCreditFallbackPt =
    'ImagineArt sem saldo/crédito. Gerando motion automaticamente com Vertex Veo.';

/// ImagineArt/Veo esgotados → último motor (Cursor no chat).
/// ImagineArt/Veo exhausted → last engine (Cursor in chat).
const veoFailedCursorFallbackPt =
    'Vertex Veo falhou. Último motor: anexe o MP4 via Cursor neste chat.';
