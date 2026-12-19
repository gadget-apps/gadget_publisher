import 'package:flutter/material.dart';

/// Coluna central com largura máxima: o conteúdo das telas não se espalha
/// em monitor largo (mesma estratégia da agenda da tela inicial).
/// Centered column with a max width: screen content does not spread across
/// wide monitors (same strategy as the home week agenda).
class ContentColumn extends StatelessWidget {
  const ContentColumn({super.key, required this.child, this.maxWidth = 1100});

  /// Largura máxima padrão das telas de lista/agenda.
  /// Default max width of list/agenda screens.
  static const defaultMaxWidth = 1100.0;

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
