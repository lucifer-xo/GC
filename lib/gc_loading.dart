import 'package:flutter/material.dart';

/// Static activity indicator for GC. It deliberately avoids rotating spinners.
class GCLoadingMark extends StatelessWidget {
  final double size;
  final Color color;
  const GCLoadingMark({
    super.key,
    this.size = 22,
    this.color = const Color(0xFFD8B4FE),
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Center(
      child: Icon(
        Icons.more_horiz_rounded,
        size: size,
        color: color.withValues(alpha: .82),
      ),
    ),
  );
}

/// Quiet, non-animated placeholder used while remote images or data arrive.
class GCLoadingBlock extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const GCLoadingBlock({
    super.key,
    this.width,
    this.height = 44,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFF242033),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withValues(alpha: .025)),
    ),
  );
}
