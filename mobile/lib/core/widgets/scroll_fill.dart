import 'package:flutter/material.dart';

/// Contenu qui remplit l'écran (permet un `Spacer`) mais défile si l'écran est
/// trop petit ou si le clavier est ouvert.
class ScrollFill extends StatelessWidget {
  const ScrollFill({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}
