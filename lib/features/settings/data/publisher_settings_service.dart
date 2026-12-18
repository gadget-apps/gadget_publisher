import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../queue/domain/social_post.dart';
import '../domain/publisher_settings.dart';

/// Lê/grava `publisher_settings/app` (marcas ativas).
/// Reads/writes `publisher_settings/app` (enabled brands).
class PublisherSettingsService extends ChangeNotifier {
  PublisherSettingsService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  /// Liga a escuta só após login BKF (as rules recusam leitura sem login).
  /// Starts listening only after BKF login (rules refuse reads without login).
  void start() {
    if (_sub != null) return;
    _sub = _doc.snapshots().listen(
      (snap) {
        _settings = snap.exists
            ? PublisherSettings.fromFirestore(snap.data())
            : PublisherSettings.defaults();
        _ready = true;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('PublisherSettingsService: $e');
        _settings = PublisherSettings.defaults();
        _ready = true;
        notifyListeners();
      },
    );
  }

  final FirebaseFirestore _db;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  DocumentReference<Map<String, dynamic>> get _doc =>
      _db.collection('publisher_settings').doc('app');

  PublisherSettings _settings = PublisherSettings.defaults();
  bool _ready = false;
  bool _saving = false;

  PublisherSettings get settings => _settings;
  bool get ready => _ready;
  bool get saving => _saving;

  bool isBrandEnabled(PostBrand brand) => _settings.isBrandEnabled(brand);

  /// Liga/desliga marca na estratégia (persiste no Firestore).
  /// Enables/disables brand in the strategy (persists to Firestore).
  Future<void> setBrandEnabled(PostBrand brand, bool enabled) async {
    final next = _settings.copyWithBrand(brand: brand, enabled: enabled);
    _settings = next;
    notifyListeners();
    _saving = true;
    notifyListeners();
    try {
      await _doc.set(next.toFirestore(), SetOptions(merge: true));
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
