import 'package:flutter/material.dart';

class Responsive {
  static double height(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  static double getMaxWidth(
      BuildContext context, {
        required double mobile,
        required double tablet,
        required double desktop,
      }) {
    final width = MediaQuery.of(context).size.width;

    if (width >= 1200) {
      return desktop;
    } else if (width >= 600) {
      return tablet;
    } else {
      return mobile;
    }
  }
}

