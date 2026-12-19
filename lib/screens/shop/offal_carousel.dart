import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/icons.dart';
import '../../core/produce.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../data/order_rules.dart';
import '../../widgets/common.dart';

/// One daily offal sale, based on India time. Inventory is not yet connected.
class OffalCarousel extends StatefulWidget {
  const OffalCarousel({super.key});

  @override
  State<OffalCarousel> createState() => _OffalCarouselState();
}

class _OffalCarouselState extends State<OffalCarousel> {
  final _pages = PageController(keepPage: false);
  Timer? _clock;
  Timer? _advance;
  int _page = 0;
  bool? _wasOpen;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _advance = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || !_pages.hasClients || !OrderRules.offalOpen(AppScope.read(context).now)) return;
      final count = Catalog.inCategory(Category.offal).length;
      if (count > 1) {
        _pages.animateToPage((_page + 1) % count, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _advance?.cancel();
    _pages.dispose();
    super.dispose();
  }

  String _countdown(DateTime instant, bool open) {
    final now = OrderRules.indiaTime(instant);
    final today = DateTime.utc(now.year, now.month, now.day);
    final end = open
        ? today.add(const Duration(hours: 9))
        : (now.hour < 6 ? today.add(const Duration(hours: 6)) : today.add(const Duration(days: 1, hours: 6)));
    final seconds = end.difference(now).inSeconds.clamp(0, 86400);
    final h = (seconds ~/ 3600).toString().padLeft(2, '0');
    final m = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void _showClosedDetails(BuildContext context, DateTime instant) {
    final beforeOpening = OrderRules.indiaTime(instant).hour < 6;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 20),
              Text('Offal orders are closed', style: ts(22, w: W.black)),
              const SizedBox(height: 12),
              Text(
                'Offal orders open every day from 6:00 AM until 9:00 AM India time. '
                'Orders placed during this window are delivered the same day, between 10:00 AM and 12:00 PM.',
                style: ts(14, c: AppColors.ink, lh: 21),
              ),
              const SizedBox(height: 12),
              Text(
                '${beforeOpening ? 'Opens today' : 'Opens tomorrow'} at 6:00 AM. '
                'Each item has a limited daily quantity. Offal must be ordered separately from regular cuts.',
                style: ts(14, c: AppColors.muted, lh: 21),
              ),
              const SizedBox(height: 20),
              PrimaryButton(label: 'Got it', onTap: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final instant = AppScope.of(context).now;
    final open = OrderRules.offalOpen(instant);
    final products = Catalog.inCategory(Category.offal);
    if (_wasOpen != open) {
      _wasOpen = open;
      _page = 0;
    }
    final countdown = _countdown(instant, open);
    if (!open || products.isEmpty) {
      final beforeOpening = OrderRules.indiaTime(instant).hour < 6;
      return _SaleCard(
        title: 'Offal orders\nare closed',
        eyebrow: 'OFFAL ORDERS',
        detail: '${beforeOpening ? 'Opens today' : 'Opens tomorrow'} at 6:00 AM IST',
        timerLabel: 'Opens in $countdown',
        action: 'How it works',
        art: const ProduceArt(Produce.offal, size: 112),
        onTap: () => _showClosedDetails(context, instant),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 188,
          child: PageView.builder(
            key: const ValueKey('offal-open-pages'),
            controller: _pages,
            itemCount: products.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, i) {
              final product = products[i];
              final tag = 'offal-sale-${product.id}';
              return _SaleCard(
                title: product.name,
                eyebrow: 'OFFAL TODAY',
                detail: 'Stock unavailable - delivery 10 AM-12 PM',
                timerLabel: 'Closes in $countdown',
                action: 'View product',
                art: Hero(tag: tag, child: ProduceArt(product.art, size: 112)),
                onTap: () => Navigator.of(context).pushNamed(Routes.product, arguments: ProductArgs(product, tag)),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        PageDots(count: products.length, index: _page.clamp(0, products.length - 1)),
      ],
    );
  }
}

class _SaleCard extends StatelessWidget {
  const _SaleCard({
    required this.title,
    required this.eyebrow,
    required this.detail,
    required this.timerLabel,
    required this.action,
    required this.art,
    required this.onTap,
  });
  final String title, eyebrow, detail, timerLabel, action;
  final Widget art;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.forest,
    borderRadius: BorderRadius.circular(26),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 188,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            eyebrow,
                            style: ts(10, w: W.black, c: AppColors.white, ls: 1),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ts(20, w: W.black, c: AppColors.white, lh: 24),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ts(11, w: W.semi, c: AppColors.white),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            timerLabel,
                            style: ts(14, w: W.black, c: AppColors.white),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  action,
                                  style: ts(12, w: W.bold, c: AppColors.white),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Ic(AppIcon.arrowRight, size: 14, color: AppColors.white),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(width: 112, height: 112, child: art),
            ],
          ),
        ),
      ),
    ),
  );
}
