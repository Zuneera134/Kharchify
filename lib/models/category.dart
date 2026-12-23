import 'package:flutter/material.dart';

/// A spending category. IDs are stable because expenses store [Category.id].
class Category {
  const Category(this.id, this.name, this.icon, this.color);

  final String id;
  final String name;
  final IconData icon;
  final Color color;
}

const categories = <Category>[
  Category('food', 'Food & Dining', Icons.restaurant_rounded, Color(0xFF4D7C0F)),
  Category('transport', 'Transport', Icons.directions_bus_rounded, Color(0xFF0D9488)),
  Category('shopping', 'Shopping', Icons.shopping_bag_rounded, Color(0xFFCA8A04)),
  Category('bills', 'Bills & Utilities', Icons.receipt_long_rounded, Color(0xFF15803D)),
  Category('education', 'Education', Icons.school_rounded, Color(0xFF84CC16)),
  Category('health', 'Health', Icons.favorite_rounded, Color(0xFF0F766E)),
  Category('fun', 'Entertainment', Icons.movie_rounded, Color(0xFFEAB308)),
  Category('savings', 'Savings', Icons.savings_rounded, Color(0xFF7E22CE)),
  Category('other', 'Other', Icons.more_horiz_rounded, Color(0xFF64748B)),
];

Category categoryById(String id) => categories.firstWhere((c) => c.id == id, orElse: () => categories.last);
