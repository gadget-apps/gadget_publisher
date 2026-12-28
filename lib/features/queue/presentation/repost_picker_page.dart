import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/content_column.dart';
import '../data/social_posts_repository.dart';
import '../domain/repost_platforms.dart';
import '../domain/social_post.dart';
import 'widgets/repost_platforms_dialog.dart';

/// Lista posts reutilizáveis e clona o escolhido (novo ID).
/// Lists reusable posts and clones the chosen one (new ID).
class RepostPickerPage extends StatefulWidget {
  const RepostPickerPage({super.key});

  @override
  State<RepostPickerPage> createState() => _RepostPickerPageState();
}

class _RepostPickerPageState extends State<RepostPickerPage> {
  bool _busy = false;

  Future<void> _clone(SocialPost source) async {
    if (_busy) return;
    setState(() {
      _busy = true;
    });
    try {
      await showRepostPlatformsDialog(context, source);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<SocialPostsRepository>();
    return Scaffold(
      appBar: AppBar(title: const Text('Repostagem')),
      body: StreamBuilder<List<SocialPost>>(
        stream: repo.watchQueue(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Erro: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!.where((p) => p.canRepost).toList()
            ..sort((a, b) {
              final aa = a.publishedAt ?? a.createdAt ?? DateTime(1970);
              final bb = b.publishedAt ?? b.createdAt ?? DateTime(1970);
              return bb.compareTo(aa);
            });
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nenhum post reutilizável na fila recente.\n'
                  'Precisa de mídia e status Publicado, Aprovado ou Uso externo.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ContentColumn(
            maxWidth: 720,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, i) {
                final p = items[i];
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: AppColors.muted.withValues(alpha: 0.6),
                    ),
                  ),
                  leading: Icon(Icons.replay, color: AppColors.primary),
                  title: Text(
                    p.displayCode,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (RepostPlatforms.subjectOf(p).isNotEmpty)
                        Text(
                          RepostPlatforms.subjectOf(p),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      Text(
                        '${p.brand.label} · ${p.format.label} · ${p.status.labelPt}',
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  enabled: !_busy,
                  onTap: () => _clone(p),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
