import 'package:go_router/go_router.dart';

import '../features/auth/data/auth_service.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/queue/presentation/agenda_page.dart';
import '../features/queue/presentation/home_page.dart';
import '../features/queue/presentation/post_detail_page.dart';
import '../features/queue/presentation/queue_page.dart';
import '../features/queue/presentation/repost_picker_page.dart';
import '../features/queue/presentation/request_post_page.dart';
import '../features/settings/presentation/settings_page.dart';

/// Rotas do Flutter Web — sem login de operador BKF, tudo cai em /login.
/// Flutter Web routes — without a BKF operator login, everything goes to /login.
GoRouter createPublisherRouter(AuthService auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (_, state) {
      final atLogin = state.matchedLocation == '/login';
      if (!auth.isSignedIn) {
        if (atLogin) return null;
        return Uri(
          path: '/login',
          queryParameters: {'from': state.uri.toString()},
        ).toString();
      }
      if (atLogin) {
        final from = state.uri.queryParameters['from'] ?? '';
        return from.startsWith('/') && !from.startsWith('/login') ? from : '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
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
