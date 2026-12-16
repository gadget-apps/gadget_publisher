import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/posts_theme_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('PostsThemeCatalog', () {
    test('builtins não vazios e ids únicos', () {
      expect(PostsThemeCatalog.builtins, isNotEmpty);
      final ids = PostsThemeCatalog.builtins.map((o) => o.id).toSet();
      expect(ids.length, PostsThemeCatalog.builtins.length);
      expect(ids, contains(PostsThemeCatalog.official.id));
    });

    test('forBrand: AGC e DS usam o tema do Angel\'s Care; GAT usa o oficial', () {
      expect(
        PostsThemeCatalog.forBrand(PostBrand.angelsCare).fileName,
        'tema_angels_care.wav',
      );
      expect(
        PostsThemeCatalog.forBrand(PostBrand.diariaSegura).fileName,
        'tema_angels_care.wav',
      );
      expect(
        PostsThemeCatalog.forBrand(PostBrand.gadgetApps).id,
        PostsThemeCatalog.official.id,
      );
    });

    test('byId cai no oficial quando desconhecido', () {
      expect(PostsThemeCatalog.byId(null).id, PostsThemeCatalog.official.id);
      expect(PostsThemeCatalog.byId('').id, PostsThemeCatalog.official.id);
      expect(PostsThemeCatalog.byId('x.wav').id, PostsThemeCatalog.official.id);
      expect(
        PostsThemeCatalog.byId('tema_angels_care.wav').id,
        PostsThemeCatalog.angelsCare.id,
      );
    });
  });

  group('MotionThemeChoice', () {
    test('builtin expõe themeKey e label', () {
      final c = MotionThemeChoice.builtin(PostsThemeCatalog.gadgetApps);
      expect(c.isCustom, isFalse);
      expect(c.themeKey, 'tema_gadget_apps.wav');
      expect(c.labelPt, contains('Gadget Apps'));
    });

    test('custom usa bytes e nome do WAV', () {
      final c = MotionThemeChoice.custom(
        bytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'meu_tema.wav',
      );
      expect(c.isCustom, isTrue);
      expect(c.labelPt, 'meu_tema.wav');
      expect(c.themeKey, PostsThemeCatalog.official.fileName);
    });
  });
}
