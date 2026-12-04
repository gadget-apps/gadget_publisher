import '../../queue/domain/social_post.dart';

/// Preferências do Publisher (marcas ativas na grade / automatizado).
/// Publisher preferences (brands active on the grid / automated flow).
class PublisherSettings {
  const PublisherSettings({required this.brandsEnabled});

  /// Marca → ativa para gerar/agendar pela estratégia.
  /// Brand → enabled for strategy generate/schedule.
  final Map<PostBrand, bool> brandsEnabled;

  /// Sem documento: todas as marcas ligadas.
  /// No document: all brands on.
  static PublisherSettings defaults() => PublisherSettings(
        brandsEnabled: {for (final b in PostBrand.values) b: true},
      );

  bool isBrandEnabled(PostBrand brand) => brandsEnabled[brand] ?? true;

  List<PostBrand> get enabledBrands =>
      PostBrand.values.where(isBrandEnabled).toList(growable: false);

  PublisherSettings copyWithBrand({
    required PostBrand brand,
    required bool enabled,
  }) {
    final next = Map<PostBrand, bool>.from(brandsEnabled);
    next[brand] = enabled;
    return PublisherSettings(brandsEnabled: next);
  }

  Map<String, dynamic> toFirestore() => {
        'brandsEnabled': {
          for (final e in brandsEnabled.entries) e.key.id: e.value,
        },
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      };

  factory PublisherSettings.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return PublisherSettings.defaults();
    final raw = data['brandsEnabled'];
    final map = <PostBrand, bool>{
      for (final b in PostBrand.values) b: true,
    };
    if (raw is Map) {
      for (final b in PostBrand.values) {
        final v = raw[b.id];
        if (v is bool) map[b] = v;
      }
    }
    return PublisherSettings(brandsEnabled: map);
  }
}
