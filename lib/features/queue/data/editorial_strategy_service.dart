import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/editorial_strategy.dart';
import '../domain/social_post.dart';

/// Carrega postagens recentes e aplica a estratégia editorial.
/// Loads recent posts and applies the editorial strategy.
class EditorialStrategyService {
  EditorialStrategyService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<List<SocialPost>> loadRecent({int limit = 80}) async {
    final snap = await _db
        .collection('social_posts')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(SocialPost.fromDoc).toList();
  }

  Future<FormatDecision> decideFor(PostBrand brand) async {
    final recent = await loadRecent();
    return EditorialStrategy.decide(brand: brand, recentPosts: recent);
  }

  Future<List<PostFormat>> formatsBehind(PostBrand brand) async {
    final recent = await loadRecent();
    return EditorialStrategy.formatsBehind(brand: brand, recentPosts: recent);
  }
}
