import 'package:flutter/material.dart';

/// Categories store an index into this list (keeps icons const so Flutter can
/// tree-shake the icon font). Append only; never reorder existing entries.
const List<IconData> kCategoryIcons = [
  Icons.restaurant, Icons.directions_bus, Icons.shopping_bag, Icons.receipt_long,
  Icons.favorite, Icons.movie, Icons.home, Icons.school, Icons.flight, Icons.pets,
  Icons.savings, Icons.work, Icons.card_giftcard, Icons.trending_up, Icons.local_cafe,
  Icons.phone_android, Icons.fitness_center, Icons.child_care, Icons.build,
  Icons.local_gas_station, Icons.attach_money, Icons.category, Icons.more_horiz, Icons.wifi,
];

IconData categoryIcon(int index) =>
    index >= 0 && index < kCategoryIcons.length ? kCategoryIcons[index] : Icons.category;
