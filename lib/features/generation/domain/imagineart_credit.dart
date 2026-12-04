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

/// Mensagem padrão ao cair no próximo motor.
/// Default message when falling back to the next engine.
const imagineArtNoCreditFallbackPt =
    'ImagineArt sem saldo/crédito. Seguindo com o próximo motor disponível: Cursor.';
