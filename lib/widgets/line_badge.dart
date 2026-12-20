import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/utils/line_type.dart';

// numer linii w kolorowym prostokacie, kolor zalezy od rodzaju linii
// (osobny plik, bo w etapie 4 przyda sie tez na mapie)
class LineBadge extends StatelessWidget {
  final String line;
  const LineBadge({super.key, required this.line});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 48),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: getLineColor(line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        line,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
