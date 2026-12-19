import 'package:flutter/widgets.dart';

// Existing identifiers keep the shared animations and product references stable.
enum Produce { chicken, mutton, lamb, offal, mixedCuts, muttonChops, liver, wholeChicken, chickenPieces }

class ProduceArt extends StatelessWidget {
  const ProduceArt(this.produce, {super.key, this.size = 120});
  final Produce produce;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = switch (produce) {
      Produce.chicken => 'chickenicon.png',
      Produce.mutton => 'Mutton.png',
      Produce.lamb => 'lambicon.png',
      Produce.offal => 'lamboffal.png',
      Produce.mixedCuts => 'stuff.png',
      Produce.muttonChops => 'Mutton.png',
      Produce.liver => 'lamboffal.png',
      Produce.wholeChicken => 'chickenicon2.png',
      Produce.chickenPieces => 'chickenicon.png',
    };
    return Image.asset('assets/meats/$asset', width: size, height: size, fit: BoxFit.contain, excludeFromSemantics: true);
  }
}
