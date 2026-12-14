import 'dart:ui';

/// A grocery chain and the colors used on its pill.
/// [text] is the first accent. A pill has one text color.
class StoreBrand {
  final String name;
  final Color primary;
  final Color text;

  const StoreBrand(this.name, this.primary, this.text);
}

/// Known grocery chains. Matching ignores case, spaces, and punctuation.
class StoreBrands {
  static const List<StoreBrand> all = [
    StoreBrand('99 Ranch', Color(0xFF00529B), Color(0xFFE31837)),
    StoreBrand('Acme', Color(0xFFD71920), Color(0xFFFFFFFF)),
    StoreBrand('Albertsons', Color(0xFF0091D5), Color(0xFFFFFFFF)),
    StoreBrand('Aldi', Color(0xFF0033A0), Color(0xFF00B5E2)),
    StoreBrand('Amazon Fresh', Color(0xFF59A618), Color(0xFF232F3E)),
    StoreBrand("Bashas'", Color(0xFFC8102E), Color(0xFFFFD100)),
    StoreBrand('Big Y', Color(0xFFC8102E), Color(0xFFFFD100)),
    StoreBrand("BJ's", Color(0xFFB5121B), Color(0xFFFFFFFF)),
    StoreBrand("Brookshire's", Color(0xFF00529B), Color(0xFFE31837)),
    StoreBrand('Central Market', Color(0xFF006838), Color(0xFFF7941D)),
    StoreBrand('Costco', Color(0xFFC8102E), Color(0xFF0032A0)),
    StoreBrand('Cub', Color(0xFFE31837), Color(0xFFFFFFFF)),
    StoreBrand('Dierbergs', Color(0xFF005837), Color(0xFFFFFFFF)),
    StoreBrand('Dollar General', Color(0xFFFFF200), Color(0xFF000000)),
    StoreBrand('Dollar Tree', Color(0xFF00A94F), Color(0xFFFFFFFF)),
    StoreBrand('Erewhon', Color(0xFF000000), Color(0xFFFFFFFF)),
    StoreBrand('Family Dollar', Color(0xFFED1C24), Color(0xFFF05A22)),
    StoreBrand('Fareway', Color(0xFFC8102E), Color(0xFFFFFFFF)),
    StoreBrand('Festival', Color(0xFF007A33), Color(0xFFE31837)),
    StoreBrand('Fiesta Mart', Color(0xFFE31837), Color(0xFFFDB913)),
    StoreBrand('Food Lion', Color(0xFF005596), Color(0xFFF7941D)),
    StoreBrand('Fred Meyer', Color(0xFFE31837), Color(0xFFFFFFFF)),
    StoreBrand('Fresh Market', Color(0xFF00563F), Color(0xFFB38E5D)),
    StoreBrand("Fry's", Color(0xFFE31837), Color(0xFFFFFFFF)),
    StoreBrand('Giant', Color(0xFFEE3124), Color(0xFF6D2077)),
    StoreBrand('Giant Eagle', Color(0xFFD22630), Color(0xFF004B87)),
    StoreBrand('Grocery Outlet', Color(0xFFD61F26), Color(0xFFFFFFFF)),
    StoreBrand('H Mart', Color(0xFFE31837), Color(0xFF009A44)),
    StoreBrand('Hannaford', Color(0xFFD71920), Color(0xFF008542)),
    StoreBrand('Harris Teeter', Color(0xFFB22234), Color(0xFF1D4F91)),
    StoreBrand('H-E-B', Color(0xFFED2E24), Color(0xFFFFFFFF)),
    StoreBrand('Hy-Vee', Color(0xFFE31837), Color(0xFFFFFFFF)),
    StoreBrand('Ingles', Color(0xFF00539F), Color(0xFFE31837)),
    StoreBrand('Jewel-Osco', Color(0xFFE31837), Color(0xFFFFFFFF)),
    StoreBrand('King Soopers', Color(0xFFE31837), Color(0xFF00529B)),
    StoreBrand('Kroger', Color(0xFF084999), Color(0xFFFFFFFF)),
    StoreBrand('Lidl', Color(0xFF0050AA), Color(0xFFFFF000)),
    StoreBrand("Mariano's", Color(0xFF6A2C70), Color(0xFF8DC63F)),
    StoreBrand('Market 32', Color(0xFFE31837), Color(0xFF78BE20)),
    StoreBrand('Market Basket', Color(0xFFC8102E), Color(0xFFFFFFFF)),
    StoreBrand('Meijer', Color(0xFFDD1321), Color(0xFF0C60A5)),
    StoreBrand('New Seasons', Color(0xFF4E8A38), Color(0xFFE87722)),
    StoreBrand('Pavilions', Color(0xFF1A1A1A), Color(0xFFC5A059)),
    StoreBrand('Piggly Wiggly', Color(0xFFE41B17), Color(0xFFFFCD00)),
    StoreBrand('Price Chopper', Color(0xFFE31837), Color(0xFF000000)),
    StoreBrand('Publix', Color(0xFF3F8F29), Color(0xFFFFFFFF)),
    StoreBrand('QFC', Color(0xFF00529B), Color(0xFFFFFFFF)),
    StoreBrand("Raley's", Color(0xFFE31837), Color(0xFFFFFFFF)),
    StoreBrand('Ralphs', Color(0xFFD71920), Color(0xFFFFFFFF)),
    StoreBrand('Rouses', Color(0xFF006838), Color(0xFFF7941D)),
    StoreBrand('Safeway', Color(0xFFE41E26), Color(0xFFFFFFFF)),
    StoreBrand("Sam's Club", Color(0xFF0067A0), Color(0xFF78BE20)),
    StoreBrand('Save A Lot', Color(0xFFFFC627), Color(0xFFE31837)),
    StoreBrand('Save Mart', Color(0xFFE31837), Color(0xFF00529B)),
    StoreBrand('Schnucks', Color(0xFFD22630), Color(0xFFFFFFFF)),
    StoreBrand("Shaw's", Color(0xFF005596), Color(0xFFE31837)),
    StoreBrand('Smart & Final', Color(0xFFC8102E), Color(0xFFFDB913)),
    StoreBrand("Smith's", Color(0xFFD71920), Color(0xFFFFFFFF)),
    StoreBrand('Sprouts', Color(0xFF4A8B2C), Color(0xFF8DC63F)),
    StoreBrand('Star Market', Color(0xFFE31837), Color(0xFF008542)),
    StoreBrand('Stater Bros.', Color(0xFF004B87), Color(0xFFD71920)),
    StoreBrand('Stop & Shop', Color(0xFF7B2D8E), Color(0xFFED1C24)),
    StoreBrand('Target', Color(0xFFCC0000), Color(0xFFFFFFFF)),
    StoreBrand('Tom Thumb', Color(0xFFE31837), Color(0xFFFFFFFF)),
    StoreBrand("Trader Joe's", Color(0xFFD21242), Color(0xFFFFFFFF)),
    StoreBrand('Vons', Color(0xFFE31837), Color(0xFFFFFFFF)),
    StoreBrand('Walmart', Color(0xFF0071CE), Color(0xFFFFC220)),
    StoreBrand('Wegmans', Color(0xFF000000), Color(0xFFFFFFFF)),
    StoreBrand('Weis', Color(0xFFE31837), Color(0xFF00529B)),
    StoreBrand('Whole Foods', Color(0xFF00674B), Color(0xFFFFFFFF)),
    StoreBrand('WinCo', Color(0xFF006838), Color(0xFFFDB913)),
    StoreBrand('Winn-Dixie', Color(0xFFD9232E), Color(0xFFFFFFFF)),
    StoreBrand("Woodman's", Color(0xFF006838), Color(0xFFFDB913)),
  ];

  static final List<StoreBrand> _longestFirst = [...all]..sort(
        (a, b) => normalize(b.name).length.compareTo(normalize(a.name).length),
      );

  static List<String> get names => [for (final brand in all) brand.name];

  static String normalize(String name) {
    final lower = name.toLowerCase().trim();
    final stripped = lower.startsWith('the ') ? lower.substring(4) : lower;
    return stripped.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  /// The chain for [name], or null when the name is not one of these stores.
  /// A longer name wins, so Giant Eagle is not colored as Giant.
  static StoreBrand? match(String name) {
    final key = normalize(name);
    if (key.isEmpty) return null;
    for (final brand in _longestFirst) {
      final brandKey = normalize(brand.name);
      if (key == brandKey || key.startsWith(brandKey)) return brand;
    }
    return null;
  }

  /// Adds missing chains after the stores the list already has.
  static List<String> merge(List<String> existing) {
    final seen = existing.map(normalize).toSet();
    final next = List<String>.from(existing);
    for (final brand in all) {
      if (seen.add(normalize(brand.name))) next.add(brand.name);
    }
    return next;
  }
}
