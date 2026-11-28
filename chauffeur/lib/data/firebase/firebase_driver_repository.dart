import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' hide GeoPoint;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../driver_repository.dart';
import '../models.dart';

int _int(Object? v) => v is num ? v.round() : 0;

class FirebaseDriverRepository implements DriverRepository {
  FirebaseDriverRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _db = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Utilisateur non connecté.');
    return uid;
  }

  @override
  Stream<DriverAccount?> watchAccount() =>
      _db.doc('drivers/$_uid').snapshots().map((s) {
        final d = s.data();
        final status = DriverStatus.parse(d?['status'] as String?);
        if (d == null || status == null) return null;
        return DriverAccount(
          status: status,
          name: (d['name'] as String?) ?? '',
          vehicleClass: VehicleClass.parse(d['vehicleClass'] as String?),
          reason:
              (d['rejectionReason'] as String?) ??
              (d['suspensionReason'] as String?),
          commissionDue: _int(d['commissionDue']),
          currentRideId: d['currentRideId'] as String?,
        );
      });

  @override
  Future<void> register(DriverRegistration r) async {
    final uid = _uid;
    final documents = <String, String>{};
    String? photoUrl;

    for (final entry in r.photos.entries) {
      final kind = entry.key;
      // Documents : drivers/{uid}/documents/… (5 Mo max) ;
      // photo de profil : profiles/{uid}/… (2 Mo max).
      final path = kind == DocKind.profilePhoto
          ? 'profiles/$uid/${kind.fileName}.jpg'
          : 'drivers/$uid/documents/${kind.fileName}.jpg';
      final ref = _storage.ref(path);
      await ref.putData(
        Uint8List.fromList(entry.value.bytes),
        SettableMetadata(contentType: 'image/jpeg'),
      );
      switch (kind) {
        case DocKind.license:
          documents['license'] = path;
        case DocKind.idCard:
          documents['idCard'] = path;
        case DocKind.vehicleDocs:
          documents['vehicleDocs'] = path;
        case DocKind.profilePhoto:
          photoUrl = await ref.getDownloadURL();
      }
    }

    // Seuls champs autorisés à la création (voir firestore.rules).
    await _db.doc('drivers/$uid').set({
      'name': r.name,
      'phone': _auth.currentUser?.phoneNumber,
      'photoUrl': ?photoUrl,
      'vehicleClass': r.vehicleClass.apiValue,
      'vehicle': {'model': r.model, 'color': r.color, 'plate': r.plate},
      'documents': documents,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> refreshClaims() async {
    await _auth.currentUser?.getIdToken(true);
  }

  @override
  Future<void> saveFcmToken(String token) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      await _db.doc('drivers/$uid').update({'fcmToken': token});
    } on FirebaseException catch (e) {
      // Dossier pas encore créé : le token sera enregistré à l'inscription.
      if (e.code != 'not-found') rethrow;
    }
  }
}

/// Appareil photo, image réduite pour rester sous les limites de Storage.
class ImagePickerPhotoPicker implements PhotoPicker {
  final _picker = ImagePicker();

  @override
  Future<PickedPhoto?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (file == null) return null;
    return PickedPhoto(bytes: await file.readAsBytes(), name: file.name);
  }
}
