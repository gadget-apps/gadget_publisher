import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Sessão silenciosa: site privado, sem tela de login.
/// Silent session: private site, no login screen.
///
/// Tenta auth anônima (útil para Storage). Se falhar, segue sem Auth —
/// as rules de `social_posts` permitem acesso neste MVP privado.
/// Tries anonymous auth (useful for Storage). On failure, continues without
/// Auth — `social_posts` rules allow access in this private MVP.
class AuthService extends ChangeNotifier {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? _user;
  bool _ready = false;
  String? _note;

  User? get user => _user;
  bool get isReady => _ready;
  bool get isSignedIn => true; // UI nunca bloqueia por login.
  bool get isAuthorizedOperator => true;
  String? get note => _note;
  String get displayLabel =>
      _user?.isAnonymous == true ? 'Acesso privado' : (_user?.email ?? 'Acesso privado');

  Future<void> ensureSession() async {
    try {
      _user = _auth.currentUser;
      if (_user == null) {
        final cred = await _auth.signInAnonymously();
        _user = cred.user;
        _note = null;
      }
    } on FirebaseAuthException catch (e) {
      // Anonymous pode estar desligado no console — app continua mesmo assim.
      // Anonymous may be disabled in console — app still continues.
      _user = null;
      _note = 'Auth anônima indisponível (${e.code}); modo privado sem login.';
      debugPrint(_note);
    } catch (e) {
      _user = null;
      _note = 'Sessão Firebase opcional falhou: $e';
      debugPrint(_note);
    } finally {
      _ready = true;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    // Sem logout de produto: reinicia sessão silenciosa se houver.
    // No product logout: restart silent session if any.
    try {
      await _auth.signOut();
    } catch (_) {}
    await ensureSession();
  }
}
