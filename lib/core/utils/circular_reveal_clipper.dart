import 'dart:math';

import 'package:flutter/material.dart';

class CircularRevealClipper extends CustomClipper<Path> {
  final Offset center;
  final double fraction;

  CircularRevealClipper({required this.center, required this.fraction});

  @override
  Path getClip(Size size) {
    final maxRadius = sqrt(
      pow(max(center.dx, size.width - center.dx), 2) +
          pow(max(center.dy, size.height - center.dy), 2),
    );

    final currentRadius = maxRadius * fraction;

    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: currentRadius));
  }

  @override
  bool shouldReclip(covariant CircularRevealClipper oldDelegate) {
    return oldDelegate.fraction != fraction || oldDelegate.center != center;
  }
}
