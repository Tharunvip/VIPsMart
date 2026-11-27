import 'package:flutter/material.dart';

class MockProduct {
  const MockProduct({
    required this.name,
    required this.category,
    required this.price,
    required this.unit,
    required this.image,
    required this.tag,
    this.rating = 0,
    this.vegetarian = true,
    this.minutes = 0,
  });

  final String name;
  final String category;
  final int price;
  final String unit;
  final String image;
  final String tag;
  final double rating;
  final bool vegetarian;
  final int minutes;
}

class MockShop {
  const MockShop({
    required this.name,
    required this.cuisine,
    required this.rating,
    required this.minutes,
    required this.image,
    required this.offer,
  });

  final String name;
  final String cuisine;
  final double rating;
  final int minutes;
  final String image;
  final String offer;
}

const categories = [
  ('Groceries', Icons.shopping_basket_rounded, Color(0xFFE8F3E7)),
  ('Eggs', Icons.egg_alt_rounded, Color(0xFFFFF0D8)),
  ('Meat', Icons.kebab_dining_rounded, Color(0xFFF8E4DF)),
  ('Fish', Icons.set_meal_rounded, Color(0xFFE0F0F5)),
  ('Vegetables', Icons.eco_rounded, Color(0xFFE5F3E8)),
  ('Fruits', Icons.apple_rounded, Color(0xFFFFE9E3)),
  ('Food', Icons.restaurant_rounded, Color(0xFFFFEFCF)),
];

const mockShops = <MockShop>[];
const mockOrderItems = <(String, String, String, String, String)>[];
