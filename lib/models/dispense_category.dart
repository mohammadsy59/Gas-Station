import 'package:flutter/material.dart';

class DispenseCategory {
  final int? id;
  final String name;
  final String? description;
  final String? icon;
  final String? color;

  DispenseCategory({
    this.id,
    required this.name,
    this.description,
    this.icon,
    this.color,
  });

  factory DispenseCategory.fromMap(Map<String, dynamic> map) {
    return DispenseCategory(
      id: map['id'],
      name: map['name'],
      description: map['description'],
      icon: map['icon'],
      color: map['color'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'color': color,
    };
  }

  IconData getIconData() {
    switch (icon) {
      case 'business':
        return Icons.business;
      case 'people':
        return Icons.people;
      case 'build':
        return Icons.build;
      case 'category':
        return Icons.category;
      default:
        return Icons.attach_money;
    }
  }

  Color getColor() {
    if (color != null) {
      try {
        return Color(int.parse(color!));
      } catch (e) {
        return Colors.blue;
      }
    }
    return Colors.blue;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DispenseCategory &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.icon == icon &&
        other.color == color;
  }

  @override
  int get hashCode {
    return Object.hash(id, name, description, icon, color);
  }
}
