/// Built-in deck categories (names must match [assets/data/cards.json]).
///
/// Their icons and colours are in `core/widgets/category_glyph.dart`.
class BuiltInCategoryDef {
  const BuiltInCategoryDef({required this.name});

  final String name;
}

/// Ordered list for browse grid and category selection.
const List<BuiltInCategoryDef> kBuiltInBrowseCategories = <BuiltInCategoryDef>[
  BuiltInCategoryDef(name: 'Opinion & Debate'),
  BuiltInCategoryDef(name: 'Current Affairs'),
  BuiltInCategoryDef(name: 'Personal Growth'),
  BuiltInCategoryDef(name: 'Technology'),
  BuiltInCategoryDef(name: 'Culture & Society'),
  BuiltInCategoryDef(name: 'Business & Work'),
  BuiltInCategoryDef(name: 'Storytelling & Personal'),
  BuiltInCategoryDef(name: 'Big Questions'),
  BuiltInCategoryDef(name: 'Health & Lifestyle'),
  BuiltInCategoryDef(name: 'Relationships & People'),
  BuiltInCategoryDef(name: 'Imagine & What If'),
];

/// Sentinel for the home grid "My Categories" tile (not a JSON category name).
const String kMyCategoriesGridId = '__my_categories__';
