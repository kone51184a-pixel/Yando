import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Numéro saisi (8 chiffres), gardé entre l'écran de connexion et la vérification.
class PhoneNumber extends Notifier<String> {
  @override
  String build() => '';
  void set(String value) => state = value;
}

final phoneNumberProvider = NotifierProvider<PhoneNumber, String>(
  PhoneNumber.new,
);
