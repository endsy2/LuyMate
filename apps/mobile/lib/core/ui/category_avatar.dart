import 'package:material_ui/material_ui.dart';

/// Icon and colour for each built-in category; also used for chart slices so they match.
const categoryStyles = <String, (IconData, Color)>{
  'food': (Icons.ramen_dining_rounded, Color(0xFFE0683A)),
  'drinks': (Icons.local_cafe_rounded, Color(0xFF9C6644)),
  'transport': (Icons.two_wheeler_rounded, Color(0xFF3A7BD5)),
  'shopping': (Icons.shopping_bag_rounded, Color(0xFFD9467A)),
  'bills': (Icons.receipt_rounded, Color(0xFF7B61C9)),
  'phone_internet': (Icons.wifi_rounded, Color(0xFF2A9DB0)),
  'health': (Icons.healing_rounded, Color(0xFFD64545)),
  'education': (Icons.school_rounded, Color(0xFF4F6BD8)),
  'entertainment': (Icons.celebration_rounded, Color(0xFFC77A12)),
  'family': (Icons.diversity_3_rounded, Color(0xFF1E7F5C)),
  'other_expense': (Icons.more_horiz_rounded, Color(0xFF6B6F80)),
  'salary': (Icons.payments_rounded, Color(0xFF1E7F5C)),
  'business': (Icons.storefront_rounded, Color(0xFF2B8A6E)),
  'gift': (Icons.card_giftcard_rounded, Color(0xFFD9467A)),
  'other_income': (Icons.add_card_rounded, Color(0xFF3D8B5A)),
};

const _fallback = (Icons.category_rounded, Color(0xFF5B5FA8));

(IconData, Color) categoryStyle(String? key) => categoryStyles[key] ?? _fallback;

/// A tinted circle with the category's icon.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.categoryKey, this.size = 44});

  final String? categoryKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = categoryKey == null ? (Icons.swap_horiz_rounded, _fallback.$2) : categoryStyle(categoryKey);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.16)),
        child: Icon(icon, color: color, size: size * 0.52),
      ),
    );
  }
}
