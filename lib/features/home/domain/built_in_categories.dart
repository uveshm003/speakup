/// Built-in deck categories (names must match [assets/data/cards.json]).
class BuiltInCategoryDef {
  const BuiltInCategoryDef({required this.name});

  final String name;
}

/// In the order the library lists them.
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
