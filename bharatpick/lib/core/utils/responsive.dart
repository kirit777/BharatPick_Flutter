import 'package:flutter/material.dart';

class Responsive {
  Responsive._();

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 680;

  static bool isLargeTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1024;

  static double horizontalPadding(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1024) return 36;
    if (w >= 680) return 28;
    return 18;
  }

  static int gridColumns(BuildContext context, {int mobile = 1, int tablet = 2, int desktop = 3}) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1080) return desktop;
    if (w >= 680) return tablet;
    return mobile;
  }

  static Widget constrainedBody({
    required BuildContext context,
    required Widget child,
    double maxWidth = 980,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
