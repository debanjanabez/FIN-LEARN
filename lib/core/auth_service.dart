import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'progress_preferences.dart';

class FinoraUser {
  final String name;
  final String email;
  final String? uid;
  const FinoraUser(this.name, this.email, {this.uid});
  bool get isDemo => uid == null;
}

class AuthService {
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _sender = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _project = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _domain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');

  bool get configured => [_apiKey, _appId, _sender, _project].every((v) => v.isNotEmpty);
  bool get partiallyConfigured => [_apiKey, _appId, _sender, _project].any((v) => v.isNotEmpty) && !configured;
  bool get _initialized => Firebase.apps.isNotEmpty;

  Future<void> initialize() async {
    if (partiallyConfigured) throw StateError('Firebase configuration is incomplete.');
    if (!configured || _initialized) return;
    await Firebase.initializeApp(options: const FirebaseOptions(
      apiKey: _apiKey, appId: _appId, messagingSenderId: _sender,
      projectId: _project, authDomain: _domain == '' ? null : _domain,
    ));
  }

  FinoraUser _fromFirebase(User user) {
    final name = user.displayName?.trim();
    final email = user.email ?? '';
    ProgressPreferences.selectUser(user.uid);
    return FinoraUser(name == null || name.isEmpty ? email.split('@').first : name, email, uid: user.uid);
  }

  Future<FinoraUser?> restore() async {
    if (configured) {
      // The stream waits for Firebase's initial persisted session to be restored.
      final user = await FirebaseAuth.instance.authStateChanges().first;
      return user == null ? null : _fromFirebase(user);
    }
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('finora_demo_signed_in') != true) return null;
    ProgressPreferences.selectUser(null);
    return FinoraUser(prefs.getString('finora_demo_name') ?? 'Learner',
      prefs.getString('finora_demo_email') ?? '');
  }

  Future<FinoraUser> demo(String name, String email) async {
    final prefs = await SharedPreferences.getInstance();
    // A demo is one device-local profile, not an authenticated account.
    await prefs.setString('finora_demo_name', name);
    await prefs.setString('finora_demo_email', email);
    await prefs.setBool('finora_demo_signed_in', true);
    ProgressPreferences.selectUser(null);
    return FinoraUser(name, email);
  }

  Future<FinoraUser> login(String email, String password) async {
    final result = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
    return _fromFirebase(result.user!);
  }

  Future<FinoraUser> register(String name, String email, String password) async {
    final result = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
    final user = result.user!;
    await user.updateDisplayName(name);
    final profile = FinoraUser(name, email, uid: user.uid);
    ProgressPreferences.selectUser(user.uid);
    return profile;
  }

  /// The caller may retry this separately; a Firestore failure is not a login failure.
  Future<void> saveCloudProfile(FinoraUser user) async {
    if (user.isDemo) return;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'name': user.name, 'email': user.email,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> resetPassword(String email) =>
    FirebaseAuth.instance.sendPasswordResetEmail(email: email);

  Future<void> logout(FinoraUser user) async {
    if (!user.isDemo) {
      await FirebaseAuth.instance.signOut();
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('finora_demo_signed_in', false);
    }
    ProgressPreferences.selectUser(null);
  }
}
