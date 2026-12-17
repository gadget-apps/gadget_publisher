/// Controla quando o calendário pode abrir numa semana específica (`/?day=`).
/// Controls when the calendar may open on a specific week (`/?day=`).
///
/// Só vale quando o app pede (fim do fluxo de um post). Num F5 / link colado
/// a memória zera e o calendário abre sempre na semana de hoje.
/// Only applies when the app asks for it (end of a post flow). On F5 / pasted
/// link the memory resets and the calendar always opens on today's week.
class CalendarFocus {
  CalendarFocus._();

  static bool _requested = false;
  static String? _flowDay;

  /// Marca o início de um fluxo de post para o dia [at] (só nesta sessão).
  /// Marks the start of a post flow for day [at] (this session only).
  static void beginFlow(DateTime at) {
    _flowDay = '${at.year.toString().padLeft(4, '0')}-'
        '${at.month.toString().padLeft(2, '0')}-'
        '${at.day.toString().padLeft(2, '0')}';
  }

  /// Fluxo em andamento nesta sessão? Devolve o dia e já pede o foco.
  /// Flow in progress this session? Returns the day and requests the focus.
  static String? takeFlowDay() {
    final d = _flowDay;
    _flowDay = null;
    if (d != null) _requested = true;
    return d;
  }

  /// O app vai navegar para `/?day=` de propósito (post finalizado).
  /// The app is about to navigate to `/?day=` on purpose (post finished).
  static void request() {
    _requested = true;
    _flowDay = null;
  }

  /// Usa o pedido uma única vez: devolve o `day` só se o app o pediu.
  /// Uses the request once: returns `day` only if the app asked for it.
  static String? consume(String? day) {
    final allowed = _requested;
    _requested = false;
    // Chegou no calendário: o fluxo pendente (se houver) acabou.
    // Reached the calendar: any pending flow is over.
    _flowDay = null;
    if (!allowed) return null;
    final d = (day ?? '').trim();
    return d.isEmpty ? null : d;
  }
}
