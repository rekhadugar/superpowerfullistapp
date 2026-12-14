/// Maps a USDA FoodData Central category plus a cleaned name to one aisle.
///
/// Returns null when the row is not a shopping food. Quality-control rows
/// are detected with [isSkippedUsdaCategory] and are not counted as unmapped.
String? usdaAisle(String category, String preparedName) {
  if (isSkippedUsdaCategory(category)) return null;

  final tokens = _tokens(preparedName);
  if (tokens.contains('frozen') || preparedName.toLowerCase().contains('ice cream')) {
    return 'Frozen';
  }
  if (tokens.contains('canned') || tokens.contains('jarred')) {
    return 'Canned & Jarred';
  }
  if (tokens.contains('juice') || tokens.contains('nectar')) {
    return 'Beverages';
  }

  switch (category) {
    case 'Dairy and Egg Products':
      return 'Dairy & Eggs';
    case 'Spices and Herbs':
      return 'Condiments & Spices';
    case 'Baby Foods':
      return 'Baby & Toddler';
    case 'Fats and Oils':
    case 'Legumes and Legume Products':
    case 'Cereal Grains and Pasta':
    case 'Nut and Seed Products':
    case 'American Indian/Alaska Native Foods':
      if (category == 'Nut and Seed Products' && tokens.contains('snack')) {
        return 'Snacks & Sweets';
      }
      return 'Pantry & Dry Goods';
    case 'Poultry Products':
    case 'Pork Products':
    case 'Beef Products':
    case 'Finfish and Shellfish Products':
    case 'Lamb, Veal, and Game Products':
      return 'Meat & Seafood';
    case 'Soups, Sauces, and Gravies':
      if (tokens.contains('soup') ||
          tokens.contains('broth') ||
          tokens.contains('chowder') ||
          tokens.contains('bisque')) {
        return 'Canned & Jarred';
      }
      return 'Condiments & Spices';
    case 'Sausages and Luncheon Meats':
      if (tokens.contains('bologna') ||
          tokens.contains('salami') ||
          tokens.contains('pastrami') ||
          tokens.contains('luncheon')) {
        return 'Deli & Prepared Foods';
      }
      return 'Meat & Seafood';
    case 'Breakfast Cereals':
      return 'Breakfast & Cereal';
    case 'Fruits and Fruit Juices':
    case 'Vegetables and Vegetable Products':
      return 'Produce';
    case 'Beverages':
    case 'Alcoholic Beverages':
      return 'Beverages';
    case 'Baked Products':
      if (tokens.contains('cookie') ||
          tokens.contains('cookies') ||
          tokens.contains('brownie') ||
          tokens.contains('brownies') ||
          tokens.contains('candy')) {
        return 'Snacks & Sweets';
      }
      return 'Bakery & Bread';
    case 'Sweets':
    case 'Snacks':
      return 'Snacks & Sweets';
    case 'Fast Foods':
    case 'Meals, Entrees, and Side Dishes':
    case 'Restaurant Foods':
      return 'Deli & Prepared Foods';
    default:
      return null;
  }
}

bool isSkippedUsdaCategory(String category) {
  return category == 'Quality Control Materials';
}

Set<String> _tokens(String value) {
  return value
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9%]+'))
      .where((word) => word.isNotEmpty)
      .toSet();
}
