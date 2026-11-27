import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Repère de départ : rond bleu marine avec un point blanc.
class StartPin extends StatelessWidget {
  const StartPin({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.navy,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowNavy, blurRadius: 6),
        ],
      ),
      child: Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Repère d'arrivée : rond orange avec une épingle.
class EndPin extends StatelessWidget {
  const EndPin({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.orange,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowOrange, blurRadius: 6),
        ],
      ),
      child: const Icon(Icons.place_outlined, size: 14, color: Colors.white),
    );
  }
}

/// Repère du chauffeur : rond bleu marine avec une voiture.
class DriverPin extends StatelessWidget {
  const DriverPin({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.navy,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowNavy, blurRadius: 6),
        ],
      ),
      child: const Icon(
        Icons.directions_car_outlined,
        size: 16,
        color: Colors.white,
      ),
    );
  }
}
