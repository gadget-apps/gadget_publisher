import 'package:go_router/go_router.dart';

import '../features/queue/presentation/agenda_page.dart';
import '../features/queue/presentation/home_page.dart';
import '../features/queue/presentation/post_detail_page.dart';
import '../features/queue/presentation/queue_page.dart';
import '../features/queue/presentation/repost_picker_page.dart';
import '../features/queue/presentation/request_post_page.dart';
import '../features/settings/presentation/settings_page.dart';

/// Rotas do Flutter Web — sem tela de login (site privado).
/// Flutter Web routes — no login screen (private site).
GoRouter createPublisherRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, state) => HomePage(
          focusDay: state.uri.queryParameters['day'],
        ),
      ),
      GoRoute(path: '/fila', builder: (_, __) => const QueuePage()),
      GoRoute(path: '/agenda', builder: (_, __) => const AgendaPage()),
      GoRoute(
        path: '/configuracoes',
        builder: (_, __) => const SettingsPage(),
      ),
      GoRoute(
        path: '/solicitar',
        builder: (_, state) => RequestPostPage(
          initialBrandId: state.uri.queryParameters['brand'],
          initialFormatId: state.uri.queryParameters['format'],
          suggestedDay: state.uri.queryParameters['day'],
          lockedTime: state.uri.queryParameters['time'],
          // mode=avulso = fora da grade. Dia na URL = slot da grade (não avulso).
          // mode=avulso = off-grid. Day in URL = grid slot (not one-off).
          avulso: state.uri.queryParameters['mode'] == 'avulso' ||
              ((state.uri.queryParameters['format'] ?? '').isEmpty &&
                  (state.uri.queryParameters['day'] ?? '').isEmpty),
        ),
      ),
      GoRoute(
        path: '/repost',
        builder: (_, __) => const RepostPickerPage(),
      ),
      GoRoute(
        path: '/post/:id',
        builder: (_, state) => PostDetailPage(
          postId: state.pathParameters['id']!,
          uploadJustSucceeded:
              state.uri.queryParameters['uploaded'] == '1',
          // Semana do panorama ao abrir o post (voltar sem saltar para "hoje").
          // Panorama week when opening the post (back without jumping to "today").
          returnDay: state.uri.queryParameters['fromDay'],
        ),
      ),
    ],
  );
}
