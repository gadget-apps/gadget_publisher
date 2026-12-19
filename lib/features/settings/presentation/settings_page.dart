import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/content_column.dart';
import '../../queue/domain/social_post.dart';
import '../data/publisher_settings_service.dart';

/// Configurações do Publisher — marcas ativas na grade.
/// Publisher settings — brands active on the grid.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Color _brandColor(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return const Color(0xFFE65100);
      case PostBrand.gadgetApps:
        return const Color(0xFF795548);
      case PostBrand.diariaSegura:
        return const Color(0xFF1565C0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PublisherSettingsService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Voltar',
          onPressed: () => context.go('/'),
        ),
      ),
      body: ContentColumn(
        maxWidth: 720,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            const Text(
              'Marcas ativas',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            const SizedBox(height: 6),
            const Text(
              'Desative marcas ainda em desenvolvimento. '
              'Elas saem da grade, do automatizado e do avulso — '
              'posts já criados continuam na fila.',
              style: TextStyle(height: 1.35),
            ),
            const SizedBox(height: 16),
            if (!svc.ready)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (final brand in PostBrand.values)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: SwitchListTile(
                    secondary: CircleAvatar(
                      backgroundColor: _brandColor(
                        brand,
                      ).withValues(alpha: 0.15),
                      child: Icon(
                        Icons.storefront_outlined,
                        color: _brandColor(brand),
                      ),
                    ),
                    title: Text(
                      brand.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      svc.isBrandEnabled(brand)
                          ? 'Na grade e no processo automatizado'
                          : 'Pausada — não gera nem agenda pela estratégia',
                    ),
                    value: svc.isBrandEnabled(brand),
                    activeThumbColor: AppColors.primary,
                    onChanged: svc.saving
                        ? null
                        : (v) => svc.setBrandEnabled(brand, v),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
