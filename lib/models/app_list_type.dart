import 'package:flutter/material.dart';

class AppListType {
  final String id;
  final String name;
  final String axis1Label;
  final String axis2Label;
  final int iconCodePoint;

  // The stored point is not a const icon. Callers use this instead of building one.
  // ignore: non_const_argument_for_const_parameter
  IconData get icon => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  const AppListType({
    required this.id,
    required this.name,
    required this.axis1Label,
    required this.axis2Label,
    required this.iconCodePoint,
  });

  static final AppListType shopping = AppListType(
    id: 'sys_shopping',
    name: 'Shopping',
    axis1Label: 'Stores',
    axis2Label: 'Categories',
    iconCodePoint: Icons.shopping_cart_outlined.codePoint,
  );

  static List<AppListType> get systemDefaults => [shopping];
}
