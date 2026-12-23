import 'package:flutter/material.dart';

/// Main action of a page: adds a category, a group or a note.
class AddButton extends StatelessWidget {
  const AddButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
    onPressed: onPressed,
    tooltip: label,
    icon: const Icon(Icons.add),
    label: Text(label),
  );
}
