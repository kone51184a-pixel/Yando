import 'package:cloud_functions/cloud_functions.dart';

/// Région des fonctions (voir docs/API.md).
const functionsRegion = 'europe-west1';

final FirebaseFunctions functions = FirebaseFunctions.instanceFor(
  region: functionsRegion,
);
