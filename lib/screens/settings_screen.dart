import 'package:flutter/material.dart';

import '../models/app_list_type.dart';
import 'type_detail_screen.dart';

/// Organize lists is the shopping Lists, Stores, and Categories page.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return TypeDetailScreen(listType: AppListType.shopping);
  }
}
