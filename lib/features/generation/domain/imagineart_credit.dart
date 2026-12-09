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

/// Mensagem padrão ao cair no próximo motor automático (Veo/ffmpeg).
/// Default message when falling back to the next automatic engine (Veo/ffmpeg).
const imagineArtNoCreditFallbackPt =
    'ImagineArt sem saldo/crédito. Gerando motion automaticamente (Veo → ffmpeg).';

/// Legado: texto antigo de handoff Cursor (não deve mais aparecer no fluxo).
/// Legacy: old Cursor handoff copy (must no longer appear in the flow).
const veoFailedCursorFallbackPt =
    'Motion automático em andamento a partir do still.';
