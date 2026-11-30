import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 28});
  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/helio_mark.svg', width: size, height: size);
}
