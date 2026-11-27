import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/ride_models.dart';

/// Résultat de la dernière course terminée, gardé jusqu'à ce que le chauffeur
/// ait vu le montant à encaisser (la course quitte son dossier aussitôt).
class CompletionNotifier extends Notifier<CompleteResult?> {
  @override
  CompleteResult? build() => null;
  void show(CompleteResult r) => state = r;
  void dismiss() => state = null;
}

final completionProvider =
    NotifierProvider<CompletionNotifier, CompleteResult?>(
      CompletionNotifier.new,
    );
