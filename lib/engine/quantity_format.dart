/// Whole quantities render as `2`. A fractional quantity keeps its decimal.
String formatQuantity(double quantity) {
  if (quantity == quantity.roundToDouble()) return quantity.toInt().toString();
  var text = quantity.toString();
  if (text.contains('e') || text.contains('E')) return text;
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    text = text.replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}
