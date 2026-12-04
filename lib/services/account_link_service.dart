import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LinkResult { linked, switched, cancelled, failed }

/// İsteğe bağlı Google hesabı bağlama. Anonim hesap korunur ve Google
/// kimliğine bağlanır; böylece seri/puan yeniden kurulumda kaybolmaz.
class AccountLinkService {
  static bool _initialized = false;

  static Future<void> _ensureInit() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize();
    _initialized = true;
  }

  static User? get _user => FirebaseAuth.instance.currentUser;

  static bool get isLinked =>
      _user?.providerData.any((p) => p.providerId == 'google.com') ?? false;

  static String? get email {
    final info = _user?.providerData
        .where((p) => p.providerId == 'google.com')
        .firstOrNull;
    return info?.email ?? _user?.email;
  }

  /// Kullanıcı iptal ederse null döner.
  static Future<AuthCredential?> _googleCredential() async {
    await _ensureInit();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw StateError('Google idToken yok');
      return GoogleAuthProvider.credential(idToken: idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  /// Mevcut anonim hesabı Google'a bağlar. Bu Google hesabı zaten başka bir
  /// Firebase kullanıcısına aitse (örn. eski cihaz), [confirmSwitch] ile
  /// onay alınır ve o hesaba geçilir (mevcut anonim ilerleme bırakılır).
  static Future<LinkResult> linkGoogle({
    required Future<bool> Function() confirmSwitch,
  }) async {
    final user = _user;
    if (user == null) return LinkResult.failed;
    final cred = await _googleCredential();
    if (cred == null) return LinkResult.cancelled;
    try {
      await user.linkWithCredential(cred);
      return LinkResult.linked;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' ||
          e.code == 'email-already-in-use') {
        if (!await confirmSwitch()) return LinkResult.cancelled;
        await FirebaseAuth.instance.signInWithCredential(e.credential ?? cred);
        return LinkResult.switched;
      }
      if (e.code == 'provider-already-linked') return LinkResult.linked;
      rethrow;
    }
  }

  /// Silme gibi hassas işlemler için Google ile yeniden doğrulama.
  static Future<void> reauthenticate() async {
    final user = _user;
    if (user == null) return;
    final cred = await _googleCredential();
    if (cred == null) throw StateError('Yeniden doğrulama iptal edildi');
    await user.reauthenticateWithCredential(cred);
  }

  static Future<void> signOutGoogleOnly() async {
    await _ensureInit();
    await GoogleSignIn.instance.signOut();
  }

  /// Çıkış: Google oturumunu kapatır, yeni bir anonim hesap açar.
  static Future<void> signOut() async {
    try {
      await _ensureInit();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('lobby_code');
    await FirebaseAuth.instance.signInAnonymously();
  }
}
