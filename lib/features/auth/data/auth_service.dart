import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Sessão do Publisher: mesmo login e-mail/senha do BKF (projeto gadgetapps-portal).
/// Só operador BKF cadastrado e ativo entra; anônimo é recusado.
/// Publisher session: same BKF email/password login (gadgetapps-portal project).
/// Only a registered, active BKF operator gets in; anonymous is refused.
class AuthService extends ChangeNotifier {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  User? _user;
  bool _ready = false;
  bool _operator = false;

  bool get isReady => _ready;
  bool get isSignedIn => _user != null && _operator;
  String get displayLabel => _user?.email ?? '';

  Future<void> ensureSession() async {
    try {
      var current = _auth.currentUser;
      // Sessão anônima antiga (Publisher sem login) não vale mais.
      // Old anonymous session (Publisher without login) is no longer valid.
      if (current != null && current.isAnonymous) {
        await _auth.signOut();
        current = null;
      }
      _user = current;
      _operator = current != null && await _isActiveOperator(current.uid);
    } catch (e) {
      debugPrint('ensureSession falhou: $e');
      _user = null;
      _operator = false;
    } finally {
      _ready = true;
      notifyListeners();
    }
  }

  /// Entra com e-mail/senha do BKF. Devolve mensagem de erro em PT ou null.
  /// Signs in with BKF email/password. Returns a PT error message or null.
  Future<String?> signIn(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) return 'Não foi possível entrar. Tente de novo.';
      if (!await _isActiveOperator(user.uid)) {
        await _auth.signOut();
        return 'Este e-mail não é operador BKF ativo.';
      }
      _user = user;
      _operator = true;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
        case 'invalid-email':
          return 'E-mail ou senha incorretos.';
        case 'too-many-requests':
          return 'Muitas tentativas. Aguarde alguns minutos.';
        case 'network-request-failed':
          return 'Sem conexão. Verifique a internet.';
        default:
          return 'Não foi possível entrar (${e.code}).';
      }
    } catch (e) {
      return 'Não foi possível entrar: $e';
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {}
    _user = null;
    _operator = false;
    notifyListeners();
  }

  Future<bool> _isActiveOperator(String uid) async {
    final snap = await _db.doc('bkf_operators/$uid').get();
    return snap.exists && snap.data()?['active'] != false;
  }
}
