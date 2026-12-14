/** Keep this list identical to `lib/engine/canonical_aisles.dart`. */
export const canonicalAisles = [
  'Produce',
  'Dairy & Eggs',
  'Meat & Seafood',
  'Bakery & Bread',
  'Pantry & Dry Goods',
  'Canned & Jarred',
  'Condiments & Spices',
  'Breakfast & Cereal',
  'Snacks & Sweets',
  'Beverages',
  'Frozen',
  'Deli & Prepared Foods',
  'Baby & Toddler',
  'Household & Cleaning',
  'Personal Care & Beauty',
  'Health & Pharmacy',
  'Pet Supplies',
  'Electronics & Tech',
  'Clothing & Apparel',
  'Hardware & Home Improvement',
  'Home & Kitchen',
  'Everything Else',
] as const;

const aisleSet = new Set<string>(canonicalAisles);

export function isCanonicalAisle(name: string): boolean {
  return aisleSet.has(name);
}

export const shoppingTypeId = 'sys_shopping';
