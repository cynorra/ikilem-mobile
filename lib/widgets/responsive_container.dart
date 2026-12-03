import 'package:flutter/material.dart';

/// Ekran genişliğine göre uyarlanabilir düzen yardımcıları.
class Responsive {
  static const double tabletBreakpoint = 720;
  static const double contentMaxWidth = 680;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;

  static bool isLandscape(BoxConstraints c) =>
      c.maxWidth > c.maxHeight && c.maxWidth >= 520;
}

/// Tablet ve geniş ekranlarda içeriği ortalayıp maksimum genişlikle sınırlar.
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = Responsive.contentMaxWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
