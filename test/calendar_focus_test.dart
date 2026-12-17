import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/calendar_focus.dart';

void main() {
  setUp(() => CalendarFocus.consume('2000-01-01'));

  test('F5 / link com ?day= sem pedido do app: ignora (semana de hoje)', () {
    expect(CalendarFocus.consume('2027-01-01'), isNull);
  });

  test('fim de post: o app pede e o dia é respeitado uma única vez', () {
    CalendarFocus.request();
    expect(CalendarFocus.consume('2026-12-14'), '2026-12-14');
    expect(CalendarFocus.consume('2026-12-14'), isNull);
  });

  test('voltar sem stack com fluxo da sessão: devolve a semana do post', () {
    CalendarFocus.beginFlow(DateTime(2026, 12, 15));
    expect(CalendarFocus.takeFlowDay(), '2026-12-15');
    expect(CalendarFocus.consume('2026-12-15'), '2026-12-15');
  });

  test('sem fluxo na sessão (F5 no post): nada a restaurar', () {
    expect(CalendarFocus.takeFlowDay(), isNull);
    expect(CalendarFocus.consume('2026-12-15'), isNull);
  });

  test('chegar no calendário encerra o fluxo pendente', () {
    CalendarFocus.beginFlow(DateTime(2026, 12, 15));
    CalendarFocus.consume(null);
    expect(CalendarFocus.takeFlowDay(), isNull);
  });
}
