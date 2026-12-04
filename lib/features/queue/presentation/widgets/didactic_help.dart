import 'package:flutter/material.dart';

import '../../../../core/app_colors.dart';

/// Caixa didática expansível — explica conceitos sem jargão.
/// Expandable didactic box — explains concepts without jargon.
class DidacticHelp extends StatelessWidget {
  const DidacticHelp({
    super.key,
    required this.title,
    required this.body,
    this.initiallyExpanded = false,
    this.action,
  });

  final String title;
  final String body;
  final bool initiallyExpanded;

  /// Ação no rodapé do guia (ex.: Trocar still no Passo 3).
  /// Footer action in the guide (e.g. Replace still on Step 3).
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.border),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.border),
        ),
        backgroundColor: AppColors.muted.withValues(alpha: 0.35),
        collapsedBackgroundColor: AppColors.muted.withValues(alpha: 0.35),
        leading: const Icon(Icons.school_outlined, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.text,
          ),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              body,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.text,
              ),
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Faixa curta de dica fixa (não expansível).
/// Short fixed tip strip (not expandable).
class TipBanner extends StatelessWidget {
  const TipBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
