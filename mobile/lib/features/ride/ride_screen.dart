import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';

/// Suivi d'une course (recherche, chauffeur en route, fin). Rempli aux
/// étapes suivantes : pour l'instant simple attente.
class RideScreen extends StatelessWidget {
  const RideScreen({super.key, required this.rideId});
  final String rideId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(child: Text(S.loading, style: AppText.body)),
    );
  }
}
