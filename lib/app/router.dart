import 'package:go_router/go_router.dart';

import '../features/queue/presentation/post_detail_page.dart';
import '../features/queue/presentation/queue_page.dart';
import '../features/queue/presentation/request_post_page.dart';

/// Rotas do Flutter Web — sem tela de login (site privado).
/// Flutter Web routes — no login screen (private site).
GoRouter createPublisherRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, __) => const QueuePage()),
      GoRoute(path: '/solicitar', builder: (_, __) => const RequestPostPage()),
      GoRoute(
        path: '/post/:id',
        builder: (_, state) =>
            PostDetailPage(postId: state.pathParameters['id']!),
      ),
    ],
  );
}
