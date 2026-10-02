import 'package:flutter/material.dart';

class PropertyData {
  final int position;
  final String name;
  final int price;
  final int rent;
  final String image;
  final Color color;

  const PropertyData({
    required this.position,
    required this.name,
    required this.price,
    required this.rent,
    this.image = '',
    required this.color,
  });
}