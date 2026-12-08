import 'dart:convert';
import 'dart:io';

void main() async {
  final categoryFile = File('scripts/data_source/food_category.csv');
  final foodFile = File('scripts/data_source/food.csv');

  if (!await categoryFile.exists() || !await foodFile.exists()) {
    print('❌ Missing CSV files. Ensure food.csv and food_category.csv are in scripts/data_source/');
    return;
  }

  print('1. Loading Category Map...');
  final categoryLines = await categoryFile.readAsLines();

  Map<String, String> categoryMap = {};
  for (int i = 1; i < categoryLines.length; i++) {
    // Basic CSV split
    final row = categoryLines[i].split('","');
    // FIXED: Ensure we have at least 3 columns and grab the 3rd column (index 2) for the text description!
    if (row.length >= 3) {
      final id = row[0].replaceAll('"', '').trim();
      final description = row[2].replaceAll('"', '').trim();
      categoryMap[id] = description;
    }
  }

  print('2. Reading Food Items and Joining Categories...');
  final foodLines = await foodFile.readAsLines();
  List<Map<String, dynamic>> dictionary = [];

  for (int i = 1; i < foodLines.length; i++) {
    final row = foodLines[i].split('","');

    if (row.length >= 4) {
      final rawTitle = row[2].replaceAll('"', '').trim();
      final categoryId = row[3].replaceAll('"', '').trim();

      final cleanTitle = rawTitle.split(',').first.trim();

      final categoryName = categoryMap[categoryId] ?? 'Other';

      if (cleanTitle.toLowerCase() != 'water' && cleanTitle.isNotEmpty) {
        dictionary.add({
          'title': cleanTitle,
          'category': categoryName,
          'defaultUnit': 'pcs',
        });
      }
    }
  }

  // Maps do not compare by contents, so toSet() kept every USDA row.
  // Keep one row per title and the category that occurs most often.
  final counts = <String, Map<String, int>>{};
  final firstByTitle = <String, Map<String, dynamic>>{};
  for (final item in dictionary) {
    final titleKey = (item['title'] as String).trim().toLowerCase();
    final category = item['category'] as String;
    counts.putIfAbsent(titleKey, () => {});
    counts[titleKey]![category] = (counts[titleKey]![category] ?? 0) + 1;
    firstByTitle.putIfAbsent(titleKey, () => item);
  }

  final uniqueDictionary = <Map<String, dynamic>>[];
  for (final entry in firstByTitle.entries) {
    final categoryCounts = counts[entry.key]!;
    var bestCategory = entry.value['category'] as String;
    var bestCount = 0;
    categoryCounts.forEach((category, count) {
      if (count > bestCount) {
        bestCategory = category;
        bestCount = count;
      }
    });
    uniqueDictionary.add({
      'title': entry.value['title'],
      'category': bestCategory,
      'defaultUnit': entry.value['defaultUnit'],
    });
  }

  print('3. Saving to JSON...');
  final outputFile = File('scripts/clean_global_dictionary.json');
  await outputFile.writeAsString(const JsonEncoder.withIndent('  ').convert(uniqueDictionary));

  print('✅ Success! Converted ${uniqueDictionary.length} items with real USDA categories.');
}