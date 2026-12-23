import 'package:flutter/material.dart';

/// Icon on a soft colored background, used by cards and section titles.
class TonalIcon extends StatelessWidget {
  const TonalIcon(this.icon, {super.key, this.size = 40});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.55, color: scheme.onPrimaryContainer),
    );
  }
}
