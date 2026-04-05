import 'package:flutter/material.dart';

import '../models/models.dart';

class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final selectedBg = const Color(0xFFE2DDF6);
    final selectedFg = const Color(0xFF6A54D8);
    final unselectedBg = const Color(0xFFF1F1F1);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              showCheckmark: true,
              checkmarkColor: selectedFg,
              label: const Text('All'),
              selected: selectedId == null,
              selectedColor: selectedBg,
              backgroundColor: unselectedBg,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              labelStyle: TextStyle(
                color: selectedId == null ? selectedFg : const Color(0xFF2C2D33),
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onSelected: (_) => onSelect(null),
            ),
          ),
          ...categories.map(
            (category) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                showCheckmark: true,
                checkmarkColor: selectedFg,
                label: Text(category.name),
                selected: selectedId == category.id,
                selectedColor: selectedBg,
                backgroundColor: unselectedBg,
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                labelStyle: TextStyle(
                  color: selectedId == category.id
                      ? selectedFg
                      : const Color(0xFF2C2D33),
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onSelected: (_) => onSelect(category.id),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
