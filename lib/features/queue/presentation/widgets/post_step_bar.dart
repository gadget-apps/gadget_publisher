import 'package:flutter/material.dart';

import '../../../../core/app_colors.dart';
import '../../domain/post_flow_step.dart';

/// Barra das 4 etapas (Pedido → Texto → Arte → Publicar).
/// Bar for the 4 stages (Request → Text → Art → Publish).
class PostStepBar extends StatelessWidget {
  const PostStepBar({super.key, required this.current});

  final PostFlowStep current;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final step in PostFlowStep.values) ...[
              if (step.number > 1)
                Expanded(
                  child: Container(
                    height: 2,
                    color: step.number <= current.number
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
              _StepChip(
                number: step.number,
                label: step.labelPt,
                active: step.number == current.number,
                done: step.number < current.number,
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          current.hintPt,
          style: TextStyle(
            fontSize: 14,
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: AppColors.text.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
    required this.number,
    required this.label,
    required this.active,
    required this.done,
  });

  final int number;
  final String label;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final color = active || done ? AppColors.primary : AppColors.border;
    return Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: color,
          child: done && !active
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : Text(
                  '$number',
                  style: TextStyle(
                    color: active || done ? Colors.white : AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color: active
                ? AppColors.text
                : AppColors.text.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }
}
