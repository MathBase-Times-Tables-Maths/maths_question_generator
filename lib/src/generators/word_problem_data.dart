// The built-in names and items for word problems (spec §8, D51).

/// The built-in names for word problems (spec D51): varied, and used with
/// "they" in every template.
const List<String> builtInWordNames = [
  'Aisha',
  'Ben',
  'Chen',
  'Dara',
  'Eli',
  'Femi',
  'Grace',
  'Hiro',
  'Isla',
  'Jamal',
  'Kai',
  'Leila',
  'Mateo',
  'Nia',
  'Omar',
  'Priya',
  'Quinn',
  'Rosa',
  'Sami',
  'Zara',
];

/// The keys of the built-in items, for `MathsStrings.itemNoun`.
const List<String> builtInItemKeys = [
  'apple',
  'banana',
  'pencil',
  'notebook',
  'sticker',
  'marble',
  'shell',
  'card',
  'sweet',
  'balloon',
  'cupcake',
  'book',
  'comic',
  'badge',
  'toy_car',
];

/// Realistic prices in minor units for the built-in items that are sold
/// in money questions (D48).
const Map<String, (int, int)> builtInItemPrices = {
  'apple': (20, 60),
  'banana': (15, 40),
  'pencil': (25, 90),
  'notebook': (95, 350),
  'sticker': (10, 50),
  'sweet': (5, 25),
  'balloon': (15, 75),
  'cupcake': (80, 250),
  'book': (299, 899),
  'comic': (150, 450),
  'badge': (50, 200),
  'toy_car': (150, 499),
};
