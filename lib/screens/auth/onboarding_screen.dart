
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../app/routes.dart';
import 'sign_up_screen.dart';
import '../../core/icons.dart';
import '../../core/motion.dart';
import '../../core/produce.dart';
import '../../core/svg_path.dart';
import '../../core/theme.dart';
import '../../data/location_service.dart';
import '../../widgets/common.dart';

/// 01 · Onboarding — three swipeable pages (Fresh groceries · Local farms ·
/// Live tracking). Next → Next → Get started, Skip goes to Sign up.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      LocationService.requestPermissionOnLaunch().catchError((_) => LocationPermission.denied);
    });
  }

  static const _pages = [
    _PageData(
      badge: 'Fresh meat · Delivered',
      badgeIcon: AppIcon.leaf,
      headline: 'Fresh meat,\ndelivered to ',
      highlight: 'your door',
      sub: 'Explore chicken, mutton, lamb and offal for your favourite meals.',
    ),
    _PageData(
      badge: 'Quality cuts · Easy ordering',
      badgeIcon: AppIcon.leaf,
      headline: 'Straight from\n',
      highlight: 'Eeman Meats',
      sub: 'Choose your favourite cuts and place your order in a few taps.',
    ),
    _PageData(
      badge: 'Order updates · Delivery',
      badgeIcon: AppIcon.truck,
      headline: 'Track every\ndelivery from ',
      highlight: 'Eeman Meats',
      sub: 'We deliver once a day, from 10 AM to 12 PM.',
    ),
  ];

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _pages.length - 1) {
      final next = _page + 1;
      // Update the state immediately so the CTA and page content remain
      // deterministic even when a test/device temporarily pauses tickers.
      setState(() => _page = next);
      _pc.jumpToPage(next);
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const SignUpScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages.length - 1;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          Positioned(right: -110, top: -150, child: Dot(size: 460, color: AppColors.lime.withValues(alpha: 0.07))),
          Positioned(left: -120, bottom: 160, child: Dot(size: 260, color: AppColors.leaf.withValues(alpha: 0.14))),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: Entrance(
                    offset: const Offset(0, -14),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(fit: BoxFit.scaleDown, child: EemanMeatsLogo()),
                          ),
                        ),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 250),
                          opacity: last ? 0 : 1,
                          child: Pressable(
                            onTap: last ? null : () => Navigator.of(context).pushNamed(Routes.signUp),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                'Skip',
                                style: ts(15, w: W.semi, c: AppColors.ink.withValues(alpha: 0.7)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pc,
                    itemCount: _pages.length,
                    onPageChanged: (i) {
                      if (_page != i) setState(() => _page = i);
                    },
                    itemBuilder: (_, i) => _Page(index: i, data: _pages[i]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PageDots(
                        count: _pages.length,
                        index: _page,
                        active: AppColors.brand,
                        inactive: AppColors.ink.withValues(alpha: 0.25),
                      ),
                      const SizedBox(height: 18),
                      Entrance(
                        delay: const Duration(milliseconds: 1200),
                        offset: const Offset(0, 26),
                        child: PrimaryButton(label: last ? 'Get started' : 'Next', kind: ButtonStyleKind.lime, onTap: _next),
                      ),
                      Pressable(
                        onTap: () => Navigator.of(context).pushNamed(Routes.signIn),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Center(
                            child: Text.rich(
                              TextSpan(
                                text: 'Already have an account? ',
                                children: [
                                  TextSpan(
                                    text: 'Sign in',
                                    style: ts(14, w: W.bold, c: AppColors.leafDark),
                                  ),
                                ],
                              ),
                              style: ts(14, w: W.medium, c: AppColors.ink.withValues(alpha: 0.7)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PageData {
  const _PageData({required this.badge, required this.badgeIcon, required this.headline, required this.highlight, required this.sub});
  final String badge;
  final AppIcon badgeIcon;
  final String headline;
  final String highlight;
  final String sub;
}

class _Page extends StatelessWidget {
  const _Page({required this.index, required this.data});
  final int index;
  final _PageData data;

  @override
  Widget build(BuildContext context) {
    final art = switch (index) {
      0 => const _GroceriesArt(),
      1 => const _FarmsArt(),
      _ => const _GroceriesArt(),
    };
    return Column(
      children: [
        Expanded(
          child: FittedBox(
            child: SizedBox(width: 390, height: 380, child: _ClusterFrame(child: art)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: staggered(startMs: index == 0 ? 950 : 150, stepMs: 90, offset: const Offset(0, 26), [
              Pill(
                data.badge,
                bg: AppColors.brand.withValues(alpha: 0.12),
                fg: AppColors.leafDark,
                border: AppColors.brand.withValues(alpha: 0.6),
                icon: data.badgeIcon,
                ph: 12,
                pv: 7,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      text: data.headline,
                      children: [
                        TextSpan(
                          text: data.highlight,
                          style: ts(35, w: W.black, c: AppColors.leafDark),
                        ),
                      ],
                    ),
                    style: ts(35, w: W.black, c: AppColors.ink, lh: 42, ls: -1),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    data.sub,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: ts(15, c: AppColors.ink.withValues(alpha: 0.72), lh: 23),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

/// Shared backdrop: forest disc, lime glow, spinning dashed orbit, sparkles.
class _ClusterFrame extends StatelessWidget {
  const _ClusterFrame({required this.child});
  final Widget child;

  static const _sparkles = [(64.0, 20.0, 8.0), (340.0, 140.0, 10.0), (30.0, 170.0, 6.0), (330.0, 330.0, 8.0), (190.0, 4.0, 6.0)];

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 40,
          top: 28,
          child: Entrance(
            scale: 0.55,
            offset: Offset.zero,
            duration: const Duration(milliseconds: 700),
            child: const Dot(size: 310, color: AppColors.forest2),
          ),
        ),
        Positioned(
          left: 85,
          top: 73,
          child: Entrance(
            delay: const Duration(milliseconds: 100),
            scale: 0.4,
            offset: Offset.zero,
            duration: const Duration(milliseconds: 700),
            child: Breathe(child: Dot(size: 220, color: AppColors.lime.withValues(alpha: 0.09))),
          ),
        ),
        Positioned(
          left: 10,
          top: -2,
          child: Spin(
            period: const Duration(seconds: 40),
            child: DashedCircle(size: 370, color: AppColors.lime.withValues(alpha: 0.3)),
          ),
        ),
        Positioned.fill(child: child),
        for (var i = 0; i < _sparkles.length; i++)
          Positioned(
            left: _sparkles[i].$1,
            top: _sparkles[i].$2,
            child: Entrance(
              delay: Duration(milliseconds: 900 + i * 150),
              scale: 0,
              offset: Offset.zero,
              child: Twinkle(
                phase: i * 0.21,
                child: Dot(size: _sparkles[i].$3, color: AppColors.lime.withValues(alpha: 0.9)),
              ),
            ),
          ),
      ],
    );
  }
}

/// A produce item that springs in, then floats.
class _Fruit extends StatelessWidget {
  const _Fruit(this.i, this.produce, this.size, this.rot);
  final int i;
  final Produce produce;
  final double size;
  final double rot;

  @override
  Widget build(BuildContext context) => Entrance(
    delay: Duration(milliseconds: 250 + i * 80),
    duration: const Duration(milliseconds: 750),
    scale: 0.3,
    rotate: i.isOdd ? 18 : -18,
    offset: const Offset(0, 36),
    child: Bob(
      amplitude: 6,
      phase: i * 0.17,
      period: Duration(milliseconds: 2600 + i * 120),
      child: Transform.rotate(
        angle: figmaRot(rot),
        child: ProduceArt(produce, size: size),
      ),
    ),
  );
}

Widget _place(double x, double y, Widget child) => Positioned(left: x, top: y, child: child);

/// Page 1 — the produce cluster around an muttonCuts.
class _GroceriesArt extends StatelessWidget {
  const _GroceriesArt();

  static const _fruits = [
    (Produce.wholeChicken, 74.0, 196.0, 8.0, 8.0),
    (Produce.chickenPieces, 118.0, 250.0, 34.0, 0.0),
    (Produce.chicken, 108.0, 26.0, 30.0, 14.0),
    (Produce.offal, 98.0, 262.0, 164.0, -16.0),
    (Produce.lamb, 118.0, 6.0, 200.0, 28.0),
    (Produce.mixedCuts, 80.0, 268.0, 270.0, 0.0),
    (Produce.liver, 84.0, 78.0, 262.0, 12.0),
    (Produce.muttonChops, 96.0, 160.0, 252.0, 0.0),
    (Produce.mutton, 160.0, 115.0, 86.0, -8.0),
  ];

  @override
  Widget build(BuildContext context) =>
      Stack(clipBehavior: Clip.none, children: [for (final (i, f) in _fruits.indexed) _place(f.$3, f.$4, _Fruit(i, f.$1, f.$2, f.$5))]);
}

/// Page 2 — farmer card with harvest and rating chips.
class _FarmsArt extends StatelessWidget {
  const _FarmsArt();

  static const _fruits = [
    (Produce.liver, 80.0, 296.0, 14.0, -14.0),
    (Produce.lamb, 92.0, 14.0, 176.0, 28.0),
    (Produce.mixedCuts, 74.0, 300.0, 214.0, 0.0),
    (Produce.muttonChops, 80.0, 206.0, 292.0, 0.0),
    (Produce.wholeChicken, 64.0, 40.0, 40.0, 10.0),
  ];

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      for (final (i, f) in _fruits.indexed) _place(f.$3, f.$4, _Fruit(i, f.$1, f.$2, f.$5)),
      _place(
        62,
        112,
        Entrance(
          delay: const Duration(milliseconds: 150),
          duration: const Duration(milliseconds: 750),
          offset: const Offset(0, 60),
          rotate: -10,
          child: Transform.rotate(angle: figmaRot(5), child: const _FarmCard()),
        ),
      ),
      _place(
        178,
        62,
        Entrance(
          delay: const Duration(milliseconds: 600),
          scale: 0.4,
          offset: Offset.zero,
          child: Transform.rotate(angle: figmaRot(-6), child: const _Chip('Fresh cuts', AppIcon.clock, lime: true)),
        ),
      ),
      _place(
        40,
        296,
        Entrance(
          delay: const Duration(milliseconds: 750),
          scale: 0.4,
          offset: Offset.zero,
          child: Transform.rotate(angle: figmaRot(4), child: const _Chip('Quality cuts', AppIcon.star)),
        ),
      ),
    ],
  );
}

class _FarmCard extends StatelessWidget {
  const _FarmCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(28), boxShadow: AppShadows.float),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
              child: Text(
                'FY',
                style: ts(15, w: W.black, c: AppColors.forest),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Eeman Meats',
                  style: ts(15, w: W.bold),
                  textScaler: TextScaler.noScaling,
                ),
                Text(
                  'Prepared for your order',
                  style: ts(12, w: W.medium, c: AppColors.muted),
                  textScaler: TextScaler.noScaling,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (p, tint) in const [
              (Produce.lamb, AppColors.tintOrange),
              (Produce.mixedCuts, AppColors.tintBerry),
              (Produce.muttonChops, AppColors.tintLeaf),
            ]) ...[
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                child: ProduceArt(p, size: 36),
              ),
              const SizedBox(width: 8),
            ],
            const Pill('Picked today', icon: AppIcon.leaf),
          ],
        ),
      ],
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.icon, {this.lime = false});
  final String text;
  final AppIcon icon;
  final bool lime;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
    decoration: BoxDecoration(
      color: lime ? AppColors.lime : AppColors.white,
      borderRadius: BorderRadius.circular(999),
      boxShadow: AppShadows.soft,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Ic(icon, size: 14, color: lime ? AppColors.forest : AppColors.ink),
        const SizedBox(width: 6),
        Text(
          text,
          style: ts(12, w: W.black, c: lime ? AppColors.forest : AppColors.ink),
          textScaler: TextScaler.noScaling,
        ),
      ],
    ),
  );
}

