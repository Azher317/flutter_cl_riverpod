import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:flutter/material.dart';

/// A horizontal rounded pill, [width] wide and [height] tall (36 x 4 by
/// default): a sheet's grab handle.
class BreakLine extends StatelessWidget {
  final double width;
  final double height;
  final Color? color;
  final double? borderRadius;
  const BreakLine({
    super.key,
    this.width = 36,
    this.height = 4,
    this.color,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color ?? context.colorScheme.outlineVariant,
          borderRadius: BorderRadius.all(
            Radius.circular(borderRadius ?? BorderSize.medium),
          ),
        ),
      ),
    );
  }
}
