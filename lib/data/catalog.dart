import '../core/produce.dart';
import '../core/theme.dart';
import 'models.dart';

/// Demonstration catalog; prices and availability must be confirmed by the shop.
abstract final class Catalog {
  static List<Product> _remote = const [];
  static bool get hasRemote => _remote.isNotEmpty;
  // Tests and the pre-auth shell retain the presentation catalogue; once the
  // customer signs in, _remote is installed and becomes authoritative.
  static List<Product> get current => hasRemote ? _remote : all;
  static List<Product> get freshPicksCurrent => hasRemote ? _remote.take(4).toList() : freshPicks;
  static List<Product> get trendingCurrent => hasRemote ? _remote.take(6).toList() : trending;
  static void installRemote(List<Product> products) => _remote = List.unmodifiable(products);
  static const wholeChicken = Product(
    id: 'wholeChicken',
    name: 'Whole Chicken',
    unit: '1 bird',
    price: 349.0,
    art: Produce.chicken,
    tint: AppColors.tintLeaf,
    categories: {Category.chicken},
    tags: {Tag.fresh},
    description: 'A whole chicken, suitable for roasting or cutting at home.',
    keywords: ['chicken', 'meat'],
  );
  static const chickenWholeSmall = Product(
    id: 'chickenWholeSmall',
    name: 'Skinless Whole Chicken',
    unit: '1 bird',
    price: 379.0,
    art: Produce.wholeChicken,
    tint: AppColors.tintLeaf,
    categories: {Category.chicken},
    tags: {Tag.fresh},
    description: 'Whole chicken with the skin removed, ready for your preferred recipe.',
    keywords: ['chicken', 'meat'],
  );
  static const chickenCurryCut = Product(
    id: 'chickenCurryCut',
    name: 'Chicken Curry Cut',
    unit: '500 g',
    price: 180.0,
    art: Produce.chickenPieces,
    tint: AppColors.tintLeaf,
    categories: {Category.chicken},
    tags: {Tag.fresh},
    description: 'Chicken pieces cut for curries, gravies and everyday meals.',
    keywords: ['chicken', 'meat'],
  );
  static const chickenBoneless = Product(
    id: 'chickenBoneless',
    name: 'Chicken Boneless',
    unit: '500 g',
    price: 250.0,
    art: Produce.chickenPieces,
    tint: AppColors.tintLeaf,
    categories: {Category.chicken},
    tags: {Tag.fresh},
    description: 'Boneless chicken pieces for quick cooking, grilling or curries.',
    keywords: ['chicken', 'meat'],
  );
  static const chickenLeg = Product(
    id: 'chickenLeg',
    name: 'Chicken Leg Pieces',
    unit: '500 g',
    price: 220.0,
    art: Produce.chicken,
    tint: AppColors.tintLeaf,
    categories: {Category.chicken},
    tags: {Tag.fresh},
    description: 'Chicken leg pieces suited to roasting, frying or simmering.',
    keywords: ['chicken', 'meat'],
  );
  static const chickenWings = Product(
    id: 'chickenWings',
    name: 'Chicken Wings',
    unit: '500 g',
    price: 190.0,
    art: Produce.chicken,
    tint: AppColors.tintLeaf,
    categories: {Category.chicken},
    tags: {Tag.fresh},
    description: 'Chicken wings for roasting, frying or marinating.',
    keywords: ['chicken', 'meat'],
  );
  static const muttonCuts = Product(
    id: 'muttonCuts',
    name: 'Mutton Curry Cut',
    unit: '500 g',
    price: 450.0,
    art: Produce.mutton,
    tint: AppColors.tintLeaf,
    categories: {Category.mutton},
    tags: {Tag.fresh},
    description: 'Bone-in mutton pieces for curries and slow-cooked dishes.',
    keywords: ['mutton', 'meat'],
  );
  static const muttonCurryCut = Product(
    id: 'muttonCurryCut',
    name: 'Mutton Boneless',
    unit: '500 g',
    price: 590.0,
    art: Produce.mixedCuts,
    tint: AppColors.tintLeaf,
    categories: {Category.mutton},
    tags: {Tag.fresh},
    description: 'Boneless mutton pieces for curries, kebabs and stir-fries.',
    keywords: ['mutton', 'meat'],
  );
  static const muttonChops = Product(
    id: 'muttonChops',
    name: 'Mutton Chops',
    unit: '500 g',
    price: 520.0,
    art: Produce.muttonChops,
    tint: AppColors.tintLeaf,
    categories: {Category.mutton},
    tags: {Tag.fresh},
    description: 'Mutton chops suited to marinades, grilling and pan cooking.',
    keywords: ['mutton', 'meat'],
  );
  static const muttonMince = Product(
    id: 'muttonMince',
    name: 'Mutton Mince',
    unit: '500 g',
    price: 480.0,
    art: Produce.mutton,
    tint: AppColors.tintLeaf,
    categories: {Category.mutton},
    tags: {Tag.fresh},
    description: 'Minced mutton for kebabs, meatballs and kheema.',
    keywords: ['mutton', 'meat'],
  );
  static const lambCurryCut = Product(
    id: 'lambCurryCut',
    name: 'Lamb Curry Cut',
    unit: '500 g',
    price: 440.0,
    art: Produce.lamb,
    tint: AppColors.tintLeaf,
    categories: {Category.lamb},
    tags: {Tag.fresh},
    description: 'Lamb pieces cut for curries and slow cooking.',
    keywords: ['lamb', 'meat'],
  );
  static const lambPieces = Product(
    id: 'lambPieces',
    name: 'Lamb Boneless',
    unit: '500 g',
    price: 560.0,
    art: Produce.lamb,
    tint: AppColors.tintLeaf,
    categories: {Category.lamb},
    tags: {Tag.fresh},
    description: 'Boneless lamb pieces for your favourite recipes.',
    keywords: ['lamb', 'meat'],
  );
  static const lambChops = Product(
    id: 'lambChops',
    name: 'Lamb Chops',
    unit: '500 g',
    price: 540.0,
    art: Produce.muttonChops,
    tint: AppColors.tintLeaf,
    categories: {Category.lamb},
    tags: {Tag.fresh},
    description: 'Lamb chops for grilling, roasting or pan cooking.',
    keywords: ['lamb', 'meat'],
  );
  static const lambOffal = Product(
    id: 'lambOffal',
    name: 'Lamb Offal',
    unit: '1 pc',
    price: 240.0,
    art: Produce.offal,
    tint: AppColors.tintLeaf,
    categories: {Category.offal},
    tags: {Tag.fresh},
    description: 'A selection of lamb offal for traditional recipes.',
    keywords: ['offal', 'meat'],
  );
  static const lambLiver = Product(
    id: 'lambLiver',
    name: 'Lamb Liver',
    unit: '1 pc',
    price: 260.0,
    art: Produce.liver,
    tint: AppColors.tintLeaf,
    categories: {Category.offal},
    tags: {Tag.fresh},
    description: 'Lamb liver for traditional and home-cooked dishes.',
    keywords: ['offal', 'meat'],
  );
  static const lambOffalCut = Product(
    id: 'lambOffalCut',
    name: 'Lamb Heart',
    unit: '1 pc',
    price: 240.0,
    art: Produce.offal,
    tint: AppColors.tintLeaf,
    categories: {Category.offal},
    tags: {Tag.fresh},
    description: 'Lamb heart for curries and other traditional recipes.',
    keywords: ['offal', 'meat'],
  );
  static const lambKidney = Product(
    id: 'lambKidney',
    name: 'Lamb Kidney',
    unit: '1 pc',
    price: 250.0,
    art: Produce.offal,
    tint: AppColors.tintLeaf,
    categories: {Category.offal},
    tags: {Tag.fresh},
    description: 'Lamb kidney for curries and traditional recipes.',
    keywords: ['offal', 'meat'],
  );
  static const chickenLiver = Product(
    id: 'chickenLiver',
    name: 'Chicken Liver',
    unit: '1 pc',
    price: 140.0,
    art: Produce.chickenPieces,
    tint: AppColors.tintLeaf,
    categories: {Category.offal},
    tags: {Tag.fresh},
    description: 'Chicken liver for curries, stir-fries and traditional dishes.',
    keywords: ['offal', 'meat'],
  );

  static const chickenBreast = Product(
    id: 'chickenBreast',
    name: 'Chicken Breast',
    unit: '500 g',
    price: 280.0,
    art: Produce.chickenPieces,
    tint: AppColors.tintLeaf,
    categories: {Category.chicken},
    tags: {Tag.fresh},
    description: 'Chicken breast for grilling, curries or stir-fries.',
    keywords: ['chicken', 'breast'],
  );
  static const chickenMince = Product(
    id: 'chickenMince',
    name: 'Chicken Mince',
    unit: '500 g',
    price: 240.0,
    art: Produce.chickenPieces,
    tint: AppColors.tintLeaf,
    categories: {Category.chicken},
    tags: {Tag.fresh},
    description: 'Minced chicken for kebabs, meatballs and kheema.',
    keywords: ['chicken', 'mince', 'kheema'],
  );
  static const muttonLiver = Product(
    id: 'muttonLiver',
    name: 'Mutton Liver',
    unit: '1 pc',
    price: 280.0,
    art: Produce.liver,
    tint: AppColors.tintLeaf,
    categories: {Category.offal},
    tags: {Tag.fresh},
    description: 'Mutton liver for curries and traditional dishes.',
    keywords: ['mutton', 'liver', 'offal'],
  );
  static const all = [
    wholeChicken,
    chickenWholeSmall,
    chickenCurryCut,
    chickenBoneless,
    chickenLeg,
    chickenWings,
    muttonCuts,
    muttonCurryCut,
    muttonChops,
    muttonMince,
    lambCurryCut,
    lambPieces,
    lambChops,
    lambOffal,
    lambLiver,
    lambOffalCut,
    lambKidney,
    chickenLiver,
    chickenBreast,
    chickenMince,
    muttonLiver,
  ];
  static const freshPicks = [chickenCurryCut, muttonCuts, lambCurryCut, lambOffal];
  static const trending = [chickenCurryCut, muttonCuts, lambLiver];

  static Product byId(String id) => current.firstWhere((p) => p.id == id);
  static List<Product> inCategory(Category c) => current.where((p) => p.categories.contains(c)).toList();

  static const baskets = [
    Basket(
      name: 'Family Meat Box',
      note: 'A selection for family meals',
      items: {'muttonChops': 2, 'lambCurryCut': 2, 'chickenWholeSmall': 1},
    ),
    Basket(
      name: 'Chicken and Mutton Box',
      note: 'A selection of popular cuts',
      items: {'wholeChicken': 2, 'chickenCurryCut': 2, 'muttonCuts': 1},
    ),
  ];
}
