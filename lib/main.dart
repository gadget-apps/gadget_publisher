import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/firebase_options.dart';
import 'features/auth/data/auth_service.dart';
import 'features/generation/data/generation_service.dart';
import 'features/generation/data/media_upload_service.dart';
import 'features/queue/data/editorial_strategy_service.dart';
import 'features/queue/data/social_posts_repository.dart';
import 'features/settings/data/publisher_settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  // Firebase/auth não podem travar a UI em tela preta infinita.
  // Firebase/auth must not freeze the UI on an endless black screen.
  try {
    await Firebase.initializeApp(options: PublisherFirebaseOptions.web)
        .timeout(const Duration(seconds: 12));
  } catch (e) {
    debugPrint('Firebase.initializeApp falhou/timeout: $e');
  }

  final auth = AuthService();
  try {
    await auth.ensureSession().timeout(const Duration(seconds: 12));
  } catch (e) {
    debugPrint('ensureSession falhou/timeout: $e');
  }

  final posts = SocialPostsRepository();
  final media = MediaUploadService();
  final generation = GenerationService(posts: posts, media: media);
  final strategy = EditorialStrategyService();
  final publisherSettings = PublisherSettingsService();
  void startSignedInServices() {
    if (auth.isSignedIn) publisherSettings.start();
  }

  auth.addListener(startSignedInServices);
  startSignedInServices();
  final router = createPublisherRouter(auth);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: auth),
        Provider<SocialPostsRepository>.value(value: posts),
        Provider<GenerationService>.value(value: generation),
        Provider<MediaUploadService>.value(value: media),
        Provider<EditorialStrategyService>.value(value: strategy),
        ChangeNotifierProvider<PublisherSettingsService>.value(
          value: publisherSettings,
        ),
      ],
      child: MaterialApp.router(
        title: 'Gadget Publisher',
        debugShowCheckedModeBanner: false,
        theme: buildPublisherTheme(),
        routerConfig: router,
      ),
    ),
  );
}
