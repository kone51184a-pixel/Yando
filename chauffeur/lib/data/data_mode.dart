/// Bascule entre données fictives et Firebase, à la compilation :
///
///   flutter run                                        -> données fictives (défaut)
///   flutter run --dart-define=USE_FAKE_DATA=false      -> Firebase réel
///   flutter run --dart-define=USE_FAKE_DATA=false --dart-define=USE_FIREBASE_EMULATOR=true
///                                                      -> émulateurs locaux (projet demo-vtc-bamako)
const useFakeData = bool.fromEnvironment('USE_FAKE_DATA', defaultValue: true);
const useFirebaseEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');

/// Adresse du PC qui fait tourner les émulateurs. Par défaut `10.0.2.2` (le PC vu
/// depuis l'émulateur Android). Pour un vrai téléphone sur le même Wi-Fi :
/// --dart-define=EMULATOR_HOST=192.168.1.20  (voir docs/DEMO_LOCALE.md).
const emulatorHost = String.fromEnvironment(
  'EMULATOR_HOST',
  defaultValue: '10.0.2.2',
);

/// Test sur émulateur uniquement (debug) : « prendre une photo » renvoie une
/// petite image générée au lieu d'ouvrir l'appareil photo.
const fakePhotos = bool.fromEnvironment('FAKE_PHOTOS');
