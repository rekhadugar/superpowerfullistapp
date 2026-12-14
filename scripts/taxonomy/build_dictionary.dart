import 'dart:convert';
import 'dart:io';

import 'aisle_vote.dart';
import 'canonical_aisles.dart';
import 'dictionary_key.dart';
import 'taxonomy_path_aisle.dart';
import 'usda_aisle.dart';

/// Builds the versioned shopping dictionary and writes it under
/// `scripts/taxonomy/out/`. Raw downloads and the gzip stay out of git.
///
/// ```
/// dart run scripts/taxonomy/build_dictionary.dart
/// ```
///
/// USDA input is SR Legacy (`scripts/data_source/food.csv` and
/// `food_category.csv`), not the branded FoodData Central dump. Shopify and
/// Google files are downloaded into `scripts/taxonomy/raw/` when missing.
Future<void> main() async {
  final root = Directory.current;
  final rawDir = Directory('scripts/taxonomy/raw');
  final outDir = Directory('scripts/taxonomy/out');
  await rawDir.create(recursive: true);
  await outDir.create(recursive: true);

  final shopify = File('${rawDir.path}/shopify_categories.json');
  final google = File('${rawDir.path}/google_product_taxonomy.txt');
  await _downloadIfMissing(
    shopify,
    'https://raw.githubusercontent.com/Shopify/product-taxonomy/main/dist/en/categories.json',
  );
  await _downloadIfMissing(
    google,
    'https://www.google.com/basepages/producttype/taxonomy-with-ids.en-US.txt',
  );

  final food = File('scripts/data_source/food.csv');
  final categories = File('scripts/data_source/food_category.csv');
  if (!await food.exists() || !await categories.exists()) {
    stderr.writeln(
      'Missing USDA SR Legacy CSVs in scripts/data_source/. '
      'Download FoodData_Central_sr_legacy_food_csv_2019-04.zip from '
      'https://fdc.nal.usda.gov/download-datasets and place food.csv and '
      'food_category.csv in scripts/data_source/.',
    );
    exitCode = 1;
    return;
  }

  final tallies = <String, Map<String, int>>{};
  final sourceVotes = {'usda': 0, 'shopify': 0, 'google': 0};
  final sourceKeys = {
    'usda': <String>{},
    'shopify': <String>{},
    'google': <String>{},
  };

  void addEntry(String key, String aisle, String source) {
    if (aisle == 'Everything Else' || !canonicalAisles.contains(aisle)) {
      throw StateError('Refusing dictionary aisle "$aisle" for "$key"');
    }
    sourceVotes[source] = sourceVotes[source]! + 1;
    sourceKeys[source]!.add(key);
    final tally = tallies.putIfAbsent(key, () => {});
    tally[aisle] = (tally[aisle] ?? 0) + 1;
  }

  final usda = await _readUsda(food, categories);
  for (final row in usda.rows) {
    addEntry(row.key, row.aisle, 'usda');
  }

  final shopifyStats = _PathStats();
  await _readTaxonomyPaths(
    shopify,
    googleStyle: false,
    onPath: (path) => _rememberPath(path, shopifyStats, 'shopify', addEntry),
  );
  final googleStats = _PathStats();
  await _readTaxonomyPaths(
    google,
    googleStyle: true,
    onPath: (path) => _rememberPath(path, googleStats, 'google', addEntry),
  );

  final entries = <String, String>{};
  final perAisle = {for (final aisle in canonicalAisles) aisle: 0};
  var conflicts = 0;
  tallies.forEach((key, counts) {
    if (counts.length > 1) conflicts += 1;
    final aisle = winningAisle(counts);
    entries[key] = aisle;
    perAisle[aisle] = perAisle[aisle]! + 1;
  });

  final payload = <String, Object>{
    'version': dictionaryVersion,
    'aisles': canonicalAisles,
    'entries': Map<String, String>.fromEntries(
      entries.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    ),
  };
  final gzipBytes = gzip.encode(utf8.encode(jsonEncode(payload)));
  final artifact = File('${outDir.path}/item_dictionary_v$dictionaryVersion.json.gz');
  await artifact.writeAsBytes(gzipBytes);
  final hash = await _sha256(artifact);

  final stats = <String, Object>{
    'dictionaryVersion': dictionaryVersion,
    'storagePath': dictionaryStoragePath,
    'sha256': hash,
    'bytes': gzipBytes.length,
    'entries': entries.length,
    'conflicts': conflicts,
    'perAisle': perAisle,
    'usda': {
      'rows': usda.rowsRead,
      'votes': sourceVotes['usda'],
      'uniqueKeys': sourceKeys['usda']!.length,
      'skippedQualityControl': usda.skippedQualityControl,
      'droppedNames': usda.droppedNames,
      'unmapped': usda.unmapped,
      'unmappedByCategory': usda.unmappedByCategory,
    },
    'shopify': {
      'paths': shopifyStats.paths,
      'votes': sourceVotes['shopify'],
      'uniqueKeys': sourceKeys['shopify']!.length,
      'genericSkipped': shopifyStats.genericSkipped,
      'unmapped': shopifyStats.unmapped,
      'unmappedByRoot': shopifyStats.unmappedByRoot,
    },
    'google': {
      'paths': googleStats.paths,
      'votes': sourceVotes['google'],
      'uniqueKeys': sourceKeys['google']!.length,
      'genericSkipped': googleStats.genericSkipped,
      'unmapped': googleStats.unmapped,
      'unmappedByRoot': googleStats.unmappedByRoot,
    },
    'manifest': {
      'dictionaryVersion': dictionaryVersion,
      'storagePath': dictionaryStoragePath,
      'sha256': hash,
    },
    'firestoreManifest': dictionaryManifestPath,
  };

  final statsFile = File('${outDir.path}/item_dictionary_v${dictionaryVersion}_stats.json');
  await statsFile.writeAsString(const JsonEncoder.withIndent('  ').convert(stats));

  stdout.writeln('Artifact: ${artifact.path}');
  stdout.writeln('Stats: ${statsFile.path}');
  stdout.writeln('Entries: ${entries.length}  gzip bytes: ${gzipBytes.length}  sha256: $hash');
  stdout.writeln('Keys with more than one aisle vote: $conflicts');
  stdout.writeln('USDA votes ${sourceVotes['usda']} across ${sourceKeys['usda']!.length} keys '
      'from ${usda.rowsRead} rows (unmapped ${usda.unmapped}, '
      'quality control ${usda.skippedQualityControl}, dropped names ${usda.droppedNames})');
  stdout.writeln('Shopify votes ${sourceVotes['shopify']} across ${sourceKeys['shopify']!.length} keys '
      'from ${shopifyStats.paths} paths (unmapped ${shopifyStats.unmapped}, '
      'generic ${shopifyStats.genericSkipped})');
  stdout.writeln('Google votes ${sourceVotes['google']} across ${sourceKeys['google']!.length} keys '
      'from ${googleStats.paths} paths (unmapped ${googleStats.unmapped}, '
      'generic ${googleStats.genericSkipped})');
  stdout.writeln('Per aisle:');
  for (final aisle in canonicalAisles) {
    stdout.writeln('  $aisle: ${perAisle[aisle]}');
  }
  stdout.writeln('Working directory: ${root.path}');
}

class _UsdaRow {
  final String key;
  final String aisle;
  const _UsdaRow(this.key, this.aisle);
}

class _UsdaRead {
  final int rowsRead;
  final int skippedQualityControl;
  final int droppedNames;
  final int unmapped;
  final Map<String, int> unmappedByCategory;
  final List<_UsdaRow> rows;
  const _UsdaRead({
    required this.rowsRead,
    required this.skippedQualityControl,
    required this.droppedNames,
    required this.unmapped,
    required this.unmappedByCategory,
    required this.rows,
  });
}

Future<_UsdaRead> _readUsda(File food, File categories) async {
  final categoryById = <String, String>{};
  final categoryLines = await categories.readAsLines();
  for (var i = 1; i < categoryLines.length; i++) {
    final row = _parseCsvLine(categoryLines[i]);
    if (row.length < 3) continue;
    categoryById[row[0].trim()] = row[2].trim();
  }

  final rows = <_UsdaRow>[];
  final unmappedByCategory = <String, int>{};
  var rowsRead = 0;
  var skippedQualityControl = 0;
  var droppedNames = 0;
  var unmapped = 0;

  final foodLines = await food.readAsLines();
  for (var i = 1; i < foodLines.length; i++) {
    if (foodLines[i].trim().isEmpty) continue;
    rowsRead += 1;
    final row = _parseCsvLine(foodLines[i]);
    if (row.length < 4) {
      droppedNames += 1;
      continue;
    }
    final category = categoryById[row[3].trim()] ?? '';
    if (isSkippedUsdaCategory(category)) {
      skippedQualityControl += 1;
      continue;
    }
    final prepared = prepareUsdaName(row[2]);
    if (prepared == null) {
      droppedNames += 1;
      continue;
    }
    final aisle = usdaAisle(category, prepared.name);
    if (aisle == null) {
      unmapped += 1;
      final label = category.isEmpty ? '(missing category)' : category;
      unmappedByCategory[label] = (unmappedByCategory[label] ?? 0) + 1;
      continue;
    }
    rows.add(_UsdaRow(prepared.key, aisle));
  }

  return _UsdaRead(
    rowsRead: rowsRead,
    skippedQualityControl: skippedQualityControl,
    droppedNames: droppedNames,
    unmapped: unmapped,
    unmappedByCategory: unmappedByCategory,
    rows: rows,
  );
}

class _PathStats {
  int paths = 0;
  int genericSkipped = 0;
  int unmapped = 0;
  final unmappedByRoot = <String, int>{};
}

typedef _EntryAdder = void Function(String key, String aisle, String source);

Future<void> _readTaxonomyPaths(
  File file, {
  required bool googleStyle,
  required void Function(String path) onPath,
}) async {
  final fullName = RegExp(r'"full_name"\s*:\s*"(.*)"\s*,?\s*$');
  final lines = file
      .openRead()
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  await for (final line in lines) {
    String? path;
    if (googleStyle) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      final splitAt = trimmed.indexOf(' - ');
      if (splitAt < 0) continue;
      path = trimmed.substring(splitAt + 3).trim();
    } else {
      final match = fullName.firstMatch(line.trim());
      if (match == null) continue;
      path = _unescapeJson(match.group(1)!);
    }
    if (path.isEmpty) continue;
    onPath(path);
  }
}

void _rememberPath(String path, _PathStats stats, String source, _EntryAdder addEntry) {
  stats.paths += 1;
  final aisle = taxonomyAisle(path);
  final root = path.split('>').first.trim();
  if (aisle == null) {
    stats.unmapped += 1;
    stats.unmappedByRoot[root] = (stats.unmappedByRoot[root] ?? 0) + 1;
    return;
  }
  final leaf = path.split('>').last.trim();
  final key = dictionaryKey(leaf);
  if (key.isEmpty || _genericKeys.contains(key)) {
    stats.genericSkipped += 1;
    return;
  }
  addEntry(key, aisle, source);
}

const Set<String> _genericKeys = {
  'accessories',
  'products',
  'supplies',
  'other',
  'general',
  'miscellaneous',
  'uncategorized',
  'sets',
  'kits',
};

Future<void> _downloadIfMissing(File file, String url) async {
  if (await file.exists() && await file.length() > 0) {
    stdout.writeln('Using ${file.path}');
    return;
  }
  stdout.writeln('Downloading $url');
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(url));
    final response = await request.close();
    if (response.statusCode != 200) {
      throw HttpException('Download failed (${response.statusCode}) for $url', uri: Uri.parse(url));
    }
    final sink = file.openWrite();
    await response.pipe(sink);
  } finally {
    client.close();
  }
}

Future<String> _sha256(File file) async {
  final result = await Process.run(
    'powershell',
    [
      '-NoProfile',
      '-Command',
      "(Get-FileHash -Algorithm SHA256 -Path '${file.path}').Hash.ToLower()",
    ],
  );
  if (result.exitCode != 0) {
    throw ProcessException('powershell', ['Get-FileHash'], '${result.stderr}'.trim(), result.exitCode);
  }
  return '${result.stdout}'.trim();
}

String _unescapeJson(String value) {
  return value.replaceAllMapped(RegExp(r'\\u([0-9a-fA-F]{4})|\\(.)'), (match) {
    final hex = match.group(1);
    if (hex != null) return String.fromCharCode(int.parse(hex, radix: 16));
    final escaped = match.group(2)!;
    switch (escaped) {
      case 'n':
        return '\n';
      case 't':
        return '\t';
      case '"':
        return '"';
      case '\\':
        return r'\';
      case '/':
        return '/';
      default:
        return escaped;
    }
  });
}

List<String> _parseCsvLine(String line) {
  final fields = <String>[];
  final buffer = StringBuffer();
  var inQuotes = false;
  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (inQuotes) {
      if (char == '"') {
        if (i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i += 1;
        } else {
          inQuotes = false;
        }
      } else {
        buffer.write(char);
      }
      continue;
    }
    if (char == '"') {
      inQuotes = true;
    } else if (char == ',') {
      fields.add(buffer.toString());
      buffer.clear();
    } else {
      buffer.write(char);
    }
  }
  fields.add(buffer.toString());
  return fields;
}
