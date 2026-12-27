import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/icons.dart';
import '../../core/motion.dart';
import '../../core/produce.dart';
import '../../core/svg_path.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../data/order_rules.dart';
import '../../widgets/common.dart';
import '../../widgets/shop.dart';

/// 03 · Product Detail — the card's produce flies in as a shared-element hero.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.args});
  final ProductArgs args;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int? _qtyState;
  bool _expanded = false;
  bool _added = false;
  String? _selectedCustomization;
  late final TextEditingController _noteController;
  List<Product> _recommendations = const [];
  bool _recommendationsLoading = false;

  Product get p => widget.args.product;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
    if (OrderRules.isOffal(p)) _loadOffalRecommendations();
  }

  Future<void> _loadOffalRecommendations() async {
    if (_recommendationsLoading) return;
    _recommendationsLoading = true;
    try {
      final overview = await AppScope.read(context).api.offalOverview();
      final ranked = [...overview.products]
        ..removeWhere((item) => item.name.toLowerCase() == p.name.toLowerCase())
        ..sort((a, b) => b.activity.unitsSold.compareTo(a.activity.unitsSold) == 0
            ? b.activity.recentUnits.compareTo(a.activity.recentUnits)
            : b.activity.unitsSold.compareTo(a.activity.unitsSold));
      final byName = {for (final item in Catalog.current) item.name.toLowerCase(): item};
      final live = ranked.map((item) => byName[item.name.toLowerCase()]).whereType<Product>().take(4).toList();
      if (!mounted) return;
      setState(() => _recommendations = live.isNotEmpty ? live : Catalog.inCategory(Category.offal).where((item) => item.id != p.id).take(4).toList());
    } catch (_) {
      if (mounted) setState(() => _recommendations = Catalog.inCategory(Category.offal).where((item) => item.id != p.id).take(4).toList());
    } finally {
      _recommendationsLoading = false;
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  /// Starts at the quantity already in the cart (or 1).
  int get _qty => _qtyState ??= () {
    final inCart = AppScope.read(context).qty(p);
    return inCart > 0 ? inCart : 1;
  }();
  set _qty(int v) => _qtyState = v;

  Future<void> _addToCart() async {
    final app = AppScope.read(context);
    if (p.customizationOptions.isNotEmpty && p.customizationRequired && (_selectedCustomization == null || !app.setCustomization(p, _selectedCustomization))) {
      showToast(context, 'Choose a cut size first');
      return;
    }
    app.setProductNote(p, _noteController.text);
    if (!app.setQty(p, _qty)) {
      showToast(context, app.addError([p]) ?? 'Unable to add item');
      return;
    }
    setState(() => _added = true);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    await Navigator.of(context).pushNamed(Routes.cart);
    if (mounted) setState(() => _added = false);
  }

  Future<void> _showSpecialRequest(BuildContext context) async {
    final draft = TextEditingController(text: _noteController.text);
    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            Text('Special request', style: ts(21, w: W.black)),
            const SizedBox(height: 6),
            Text('Tell us how you would like this product prepared.', style: ts(13, c: AppColors.muted)),
            const SizedBox(height: 14),
            TextField(
              controller: draft,
              autofocus: true,
              maxLength: 500,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: 'For example: please cut into small pieces', filled: true, fillColor: AppColors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
            ),
            const SizedBox(height: 8),
            PrimaryButton(label: 'Save request', onTap: () => Navigator.pop(sheetContext, true)),
          ],
        ),
      ),
    );
    if (save == true && mounted) {
      _noteController.text = draft.text.trim();
      AppScope.read(context).setProductNote(p, _noteController.text);
      setState(() {});
    }
    draft.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final inCart = app.qty(p);
    final fav = app.isFav(p);
    final isOffal = OrderRules.isOffal(p);
    final stockStatus = isOffal ? app.offalStatus(p) : '';
    final offalCanAdd = stockStatus == 'AVAILABLE' && OrderRules.offalOpen(app.now);
    final stockMessage = stockStatus == 'AVAILABLE' ? '${app.liveOffalFor(p)?.remaining ?? 0} pieces available' : stockStatus == 'SOLD_OUT' ? 'Sold out for today' : stockStatus == 'CLOSED' ? 'Offal orders are closed' : AppState.offalStockUnavailable;
    final top = MediaQuery.paddingOf(context).top;
    final related = OrderRules.isOffal(p) ? _recommendations : Catalog.current.where((o) => o.id != p.id && o.categories.intersection(p.categories).isNotEmpty).take(4).toList();

    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.40,
            child: LayoutBuilder(
              builder: (context, c) {
                final k = c.maxWidth / 390;
                final h = c.maxHeight;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.tint,
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(48)),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 45 * k,
                      top: h - 312,
                      child: Entrance(
                        scale: 0.7,
                        offset: Offset.zero,
                        child: Breathe(
                          child: Dot(size: 300 * k, color: AppColors.white.withValues(alpha: 0.55)),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 19 * k,
                      top: h - 338,
                      child: Spin(
                        period: const Duration(seconds: 30),
                        child: DashedCircle(size: 352 * k, color: AppColors.forest.withValues(alpha: 0.18), dash: 3, gap: 9),
                      ),
                    ),
                    for (final (i, m) in [(26.0, h - 102, 56.0, 22.0), (316.0, h - 264, 44.0, -26.0), (300.0, h - 92, 50.0, -30.0)].indexed)
                      Positioned(
                        left: m.$1 * k,
                        top: m.$2,
                        child: Entrance(
                          delay: Duration(milliseconds: 400 + i * 120),
                          offset: Offset(0, i.isOdd ? 20 : -20),
                          child: Bob(
                            amplitude: 8,
                            phase: i * 0.33,
                            child: Transform.rotate(
                              angle: figmaRot(m.$4),
                            child: ProduceArt(p.art, size: m.$3, imageUrl: p.imageUrl),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: h - 290,
                      child: Center(
                        child: Bob(
                          amplitude: 6,
                          period: const Duration(milliseconds: 3400),
                      child: Hero(tag: widget.args.heroTag, child: ProduceArt(p.art, size: 240, imageUrl: p.imageUrl)),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      right: 24,
                      top: top + 8,
                      child: Entrance(
                        offset: const Offset(0, -12),
                        child: Row(
                          children: [
                            RoundButton(icon: AppIcon.chevronLeft, onTap: () => Navigator.of(context).maybePop(), tooltip: 'Back'),
                            Expanded(
                              child: Text(
                                'Details',
                                textAlign: TextAlign.center,
                                style: ts(17, w: W.bold),
                              ),
                            ),
                            Pressable(
                              onTap: () => app.toggleFav(p),
                              child: Container(
                                width: 48,
                                height: 48,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 320),
                                  transitionBuilder: (c, a) => ScaleTransition(
                                    scale: CurvedAnimation(parent: a, curve: kGentle),
                                    child: c,
                                  ),
                                  child: Ic(fav ? AppIcon.heartFill : AppIcon.heart, key: ValueKey(fav), size: 20, color: AppColors.berry),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: staggered(startMs: 300, stepMs: 70, offset: const Offset(0, 26), [
                  Row(
                    children: [
                      Pill(p.tags.isNotEmpty ? p.tags.first.label : 'Fresh', icon: AppIcon.leaf),
                      const Spacer(),
                      const Ic(AppIcon.star, size: 16),
                      const SizedBox(width: 6),
                      Text(p.rating.toStringAsFixed(1), style: ts(14, w: W.black)),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '(${p.reviews} reviews)',
                          style: ts(13, w: W.medium, c: AppColors.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    OrderRules.isOffal(p)
                        ? 'Order 6:00-9:00 AM IST for delivery today, 10 AM-12 PM. Offal must be ordered separately.'
                        : 'Order today for delivery tomorrow, 10 AM-12 PM. Offal must be ordered separately.',
                    style: ts(13, w: W.semi, c: AppColors.leafDark),
                  ),
                  if (OrderRules.isOffal(p))
                    Text(
                      stockMessage,
                      style: ts(13, w: W.bold, c: AppColors.berry),
                    ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: ts(27, w: W.black, ls: -0.7)),
                      const SizedBox(height: 4),
                      Text(
                        p.unit,
                        style: ts(14, w: W.medium, c: AppColors.muted),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        money(p.price),
                        style: ts(30, w: W.black, c: AppColors.forest, ls: -0.6),
                      ),
                      if (p.oldPrice != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          money(p.oldPrice!),
                          style: ts(15, w: W.semi, c: AppColors.muted, deco: TextDecoration.lineThrough),
                        ),
                      ],
                      const Spacer(),
                      QtyStepper(value: _qty, bg: AppColors.white, shadow: true, onChanged: (v) => setState(() => _qty = v)),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: Pressable(
                      scale: 0.99,
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Text.rich(
                        TextSpan(
                          text: '${p.description} ',
                          children: [
                            TextSpan(
                              text: _expanded ? 'Show less' : 'Read more',
                              style: ts(14, w: W.bold, c: AppColors.leaf),
                            ),
                          ],
                        ),
                        style: ts(14, c: AppColors.muted, lh: 22),
                        maxLines: _expanded ? null : 2,
                        overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (p.customizationOptions.isNotEmpty) ...[
                    Text('Choose your cut size', style: ts(14, w: W.bold, c: AppColors.forest)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedCustomization ?? AppScope.read(context).customization(p),
                      decoration: InputDecoration(filled: true, fillColor: AppColors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
                      hint: const Text('Select size'),
                      items: [for (final option in p.customizationOptions) DropdownMenuItem(value: option, child: Text(option))],
                      onChanged: (value) => setState(() { _selectedCustomization = value; if (value != null) AppScope.read(context).setCustomization(p, value); }),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (p.specialRequestEnabled) OutlinedButton.icon(
                    icon: const Ic(AppIcon.pencil, size: 17, color: AppColors.forest),
                    label: Text(_noteController.text.trim().isEmpty ? 'Add special request' : 'Edit special request', style: ts(14, w: W.bold, c: AppColors.forest)),
                    onPressed: () => _showSpecialRequest(context),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), side: const BorderSide(color: AppColors.leaf), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  ),
                  if (related.isNotEmpty) ...[SectionHeader(OrderRules.isOffal(p) ? 'Top-selling offals' : 'Goes well with')],
                  if (related.isNotEmpty)
                    SizedBox(
                      height: 96,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        itemCount: related.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final r = related[i];
                          final tag = 'art-related-${p.id}-${r.id}';
                          return Pressable(
                            onTap: () => Navigator.of(context).pushReplacementNamed(Routes.product, arguments: ProductArgs(r, tag)),
                            child: Container(
                              width: 238,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(22)),
                              child: Row(
                                children: [
                                  ProduceTile(produce: r.art, tint: r.tint, imageUrl: r.imageUrl, size: 64, artSize: 48, heroTag: tag),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          r.name,
                                          style: ts(14, w: W.bold),
                                          maxLines: 2,
                                          softWrap: true,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          money(r.price),
                                          style: ts(14, w: W.black, c: AppColors.forest),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ]).expand((w) => [w, const SizedBox(height: 14)]).toList(),
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
              child: Entrance(
                delay: const Duration(milliseconds: 600),
                offset: const Offset(0, 30),
                child: PrimaryButton(
                  label: isOffal && !offalCanAdd
                      ? (stockStatus == 'SOLD_OUT' ? 'Sold out' : stockStatus == 'AVAILABLE' || stockStatus == 'CLOSED' ? 'Offal orders closed' : 'Currently unavailable')
                      : (_added ? 'Added to cart' : '${inCart > 0 ? 'Update cart' : 'Add to cart'}  -  ${money(p.price * _qty)}'),
                  done: _added,
                  onTap: isOffal && !offalCanAdd ? null : _addToCart,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
