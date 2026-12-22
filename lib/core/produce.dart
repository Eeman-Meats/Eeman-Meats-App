import 'package:flutter/widgets.dart';

// Existing identifiers keep the shared animations and product references stable.
enum Produce { chicken, mutton, lamb, offal, mixedCuts, muttonChops, liver, wholeChicken, chickenPieces }

class ProduceArt extends StatelessWidget {
  const ProduceArt(this.produce, {super.key, this.size = 120, this.imageUrl});
  final Produce produce;
  final double size;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final asset = switch (produce) {
      Produce.chicken => 'chicken-photo.jpg',
      Produce.mutton => 'lamb-photo.jpg',
      Produce.lamb => 'lamb-photo.jpg',
      Produce.offal => 'offal-photo.jpg',
      Produce.mixedCuts => 'stuff.png',
      Produce.muttonChops => 'lamb-photo.jpg',
      Produce.liver => 'offal-photo.jpg',
      Produce.wholeChicken => 'chicken-photo.jpg',
      Produce.chickenPieces => 'chicken-photo.jpg',
    };
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return Image.network(imageUrl!, width: size, height: size, fit: BoxFit.contain, errorBuilder: (_, _, _) => Image.asset('assets/meats/$asset', width: size, height: size, fit: BoxFit.contain, excludeFromSemantics: true));
    }
    return Image.asset('assets/meats/$asset', width: size, height: size, fit: BoxFit.contain, excludeFromSemantics: true);
  }
}
