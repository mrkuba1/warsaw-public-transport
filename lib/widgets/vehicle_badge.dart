import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/utils/line_type.dart';

class VehicleBadge extends StatelessWidget {
  final String line;
  const VehicleBadge({super.key, required this.line});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: getLineColor(line),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        line,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
