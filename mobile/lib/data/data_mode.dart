/// Bascule entre données fictives et Firebase, à la compilation :
///
///   flutter run                                        -> données fictives (défaut)
///   flutter run --dart-define=USE_FAKE_DATA=false      -> Firebase réel
///   flutter run --dart-define=USE_FAKE_DATA=false --dart-define=USE_FIREBASE_EMULATOR=true
///                                                      -> émulateurs locaux (projet demo-vtc-bamako)
///
/// Défaut = fictif tant que le projet Firebase n'est pas configuré.
const useFakeData = bool.fromEnvironment('USE_FAKE_DATA', defaultValue: true);
const useFirebaseEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
