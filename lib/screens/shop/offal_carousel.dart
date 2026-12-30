import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../app/routes.dart';
import '../../core/icons.dart';
import '../../core/produce.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/api_client.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../data/order_rules.dart';
import '../../widgets/common.dart';

/// Prominent daily offal sale with live inventory.
class OffalCarousel extends StatefulWidget {
  const OffalCarousel({super.key});

  @override
  State<OffalCarousel> createState() => _OffalCarouselState();
}

class _OffalCarouselState extends State<OffalCarousel> {
  final _strip = ScrollController();
  Timer? _clock;
  Timer? _advance;
  Timer? _refreshTimer;
  ApiOffalOverview? _overview;
  final _sinceServerUpdate = Stopwatch();
  bool _refreshing = false;
  WebSocketChannel? _liveChannel;
  StreamSubscription<dynamic>? _liveSubscription;

  @override
  void initState() {
    super.initState();
    _refreshOverview();
    _connectLiveChannel();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _advance = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || !_strip.hasClients || MediaQuery.disableAnimationsOf(context)) return;
      final max = _strip.position.maxScrollExtent;
      if (max <= 0) return;
      final next = _strip.offset >= max - 1 ? 0.0 : (_strip.offset + 124).clamp(0.0, max);
      _strip.animateTo(next, duration: const Duration(milliseconds: 550), curve: Curves.easeInOut);
    });
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshOverview());
  }

  Future<void> _refreshOverview() async {
    if (!mounted || _refreshing) return;
    _refreshing = true;
    try {
      final app = AppScope.read(context);
      final overview = await app.api.offalOverview();
      if (!mounted) return;
      app.applyOffalOverview(overview);
      _sinceServerUpdate
        ..reset()
        ..start();
      if (mounted) setState(() => _overview = overview);
    } catch (_) {
      // Keep the local presentation if the API is temporarily unavailable.
    } finally {
      _refreshing = false;
    }
  }

  void _connectLiveChannel() {
    try {
      _liveChannel = WebSocketChannel.connect(Uri.parse('wss://api.hextorq.tech/eeman-meats/api/v1/offal/live'));
      _liveSubscription = _liveChannel!.stream.listen((event) {
        if (event is String && event.isNotEmpty) {
          try {
            final message = jsonDecode(event) as Map<String, dynamic>;
            if (message['type'] == 'offal.updated' && mounted) _refreshOverview();
          } catch (_) {}
        }
      }, onError: (_) {}, onDone: () {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _clock?.cancel();
    _advance?.cancel();
    _refreshTimer?.cancel();
    _liveSubscription?.cancel();
    _liveChannel?.sink.close();
    _strip.dispose();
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
    final instant = _overview == null ? AppScope.of(context).now : _overview!.serverNow.add(_sinceServerUpdate.elapsed);
    final open = _overview?.open ?? OrderRules.offalOpen(instant);
    final products = Catalog.inCategory(Category.offal);
    final liveProducts = _overview?.products ?? const <ApiOffalItem>[];
    final countdown = _countdown(instant, open);
    if (!open) {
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
    final byId = {for (final product in products) product.id: product};
    final entries = liveProducts.where((item) => byId.containsKey(item.id)).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(26), border: Border.all(color: const Color(0xFFF6C7C7)), boxShadow: const [BoxShadow(color: Color(0x18C72127), blurRadius: 24, offset: Offset(0, 8))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const _AttentionIcon(icon: Icons.local_fire_department_rounded),
          const SizedBox(width: 8),
          Expanded(child: Text('Today’s fresh offals', style: ts(18, w: W.black))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFFFE9E9), borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const _AttentionIcon(icon: Icons.access_time_filled_rounded, size: 16),
              const SizedBox(width: 4),
              Text(countdown, style: ts(12, w: W.black, c: const Color(0xFFBA1C25))),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: const Color(0xFFFFE9E9), borderRadius: BorderRadius.circular(14)),
          child: Text('Limited daily stock · Order by 9 AM for delivery today', style: ts(11, w: W.bold, c: const Color(0xFFB51D27))),
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          Text('Stock is currently unavailable. Please check back shortly.', style: ts(12, c: AppColors.muted))
        else
          SizedBox(
            height: 178,
            child: ListView.separated(
              controller: _strip,
              scrollDirection: Axis.horizontal,
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final live = entries[index];
                final product = byId[live.id]!;
                final tag = 'offal-sale-${product.id}';
                return Material(
                  color: const Color(0xFFFFF6F6),
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pushNamed(Routes.product, arguments: ProductArgs(product, tag)),
                    child: SizedBox(width: 114, child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Center(child: Hero(tag: tag, child: _LivelyArt(seed: index, child: ProduceArt(product.art, size: 86, imageUrl: product.imageUrl))))),
                        const SizedBox(height: 4),
                        Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(11, w: W.bold, lh: 14)),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          decoration: BoxDecoration(color: live.status == 'AVAILABLE' ? const Color(0xFFBC1F2B) : const Color(0xFFF1DDDD), borderRadius: BorderRadius.circular(8)),
                          child: Text(_stockDetail(live), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10, w: W.black, c: live.status == 'AVAILABLE' ? AppColors.white : const Color(0xFF7A4444))),
                        ),
                      ]),
                    )),
                  ),
                );
              },
            ),
          ),
      ]),
    );
  }

  String _stockDetail(ApiOffalItem item) {
    if (item.status == 'UNAVAILABLE') return 'Stock not set yet';
    if (item.status == 'SOLD_OUT') return 'Sold out for today';
    final pieces = item.remaining == 1 ? '1 piece left' : '${item.remaining} pieces left';
    final activity = item.activity.recentUnits > 0 ? ' · Selling now' : '';
    return '$pieces$activity';
  }
}

class _AttentionIcon extends StatefulWidget {
  const _AttentionIcon({required this.icon, this.size = 24});
  final IconData icon;
  final double size;

  @override
  State<_AttentionIcon> createState() => _AttentionIconState();
}

class _AttentionIconState extends State<_AttentionIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 850))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = Icon(widget.icon, size: widget.size, color: const Color(0xFFCC222C));
    if (MediaQuery.disableAnimationsOf(context)) return icon;
    return AnimatedBuilder(
      animation: _controller,
      child: icon,
      builder: (context, child) => Transform.scale(
        scale: 0.92 + 0.14 * Curves.easeInOut.transform(_controller.value),
        child: child,
      ),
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

/// A subtle continuous motion keeps the sale cards feeling alive without
/// making the product artwork hard to read or tap.
class _LivelyArt extends StatefulWidget {
  const _LivelyArt({required this.child, required this.seed});
  final Widget child;
  final int seed;

  @override
  State<_LivelyArt> createState() => _LivelyArtState();
}

class _LivelyArtState extends State<_LivelyArt> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 2600 + (widget.seed % 3) * 350),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final wave = Curves.easeInOut.transform(_controller.value);
      final scale = 0.94 + wave * 0.08;
      final y = (wave - 0.5) * -7;
      final angle = (wave - 0.5) * 0.035;
      return Transform.translate(
        offset: Offset(0, y),
        child: Transform.rotate(
          angle: angle,
          child: Transform.scale(scale: scale, child: child),
        ),
      );
    },
  );
}
