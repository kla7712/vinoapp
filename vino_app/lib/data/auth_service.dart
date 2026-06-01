import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';
import '../data/wine_data.dart';
import '../data/storage_service.dart';

class AuthService {
  final _firebaseAuth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  CollectionReference get _users => _firestore.collection('users');

  // Stream que emite cada vez que cambia el estado de sesión
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  Future<AppUser?> getCurrentUser() async {
    final fbUser = _firebaseAuth.currentUser;
    if (fbUser == null) return null;
    return _fetchProfile(fbUser.uid);
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required WineExperience experience,
    required List<String> favoriteTypes,
    String? bio,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final uid = credential.user!.uid;

      // Guardar perfil extendido en Firestore
      final user = AppUser(
        id: uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        experience: experience,
        favoriteTypes: favoriteTypes,
        bio: bio?.trim().isNotEmpty == true ? bio!.trim() : null,
        createdAt: DateTime.now(),
      );
      await _users.doc(uid).set(user.toFirestore());
      await credential.user!.updateDisplayName(name.trim());

      // Poblar catálogo personal con los vinos predeterminados
      await StorageService().seedCatalog(WineData.catalog);

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_authErrorMessage(e.code));
    }
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = await _fetchProfile(credential.user!.uid);
      if (user == null) return AuthResult.error('Perfil no encontrado.');
      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_authErrorMessage(e.code));
    }
  }

  Future<void> logout() => _firebaseAuth.signOut();

  Future<void> sendPasswordReset(String email) async {
    await _firebaseAuth.setLanguageCode('es');
    await _firebaseAuth.sendPasswordResetEmail(
      email: email.trim().toLowerCase(),
    );
  }

  Future<AuthResult> updateProfile({
    required String userId,
    required String name,
    required WineExperience experience,
    required List<String> favoriteTypes,
    String? bio,
    String? newPassword,
    String? currentPassword,
  }) async {
    try {
      final fbUser = _firebaseAuth.currentUser;
      if (fbUser == null) return AuthResult.error('No hay sesión activa.');

      // Cambiar contraseña si se solicitó
      if (newPassword != null && newPassword.isNotEmpty) {
        if (currentPassword == null || currentPassword.isEmpty) {
          return AuthResult.error('Ingresa tu contraseña actual.');
        }
        // Re-autenticar antes de cambiar contraseña
        final cred = EmailAuthProvider.credential(
          email: fbUser.email!,
          password: currentPassword,
        );
        await fbUser.reauthenticateWithCredential(cred);
        await fbUser.updatePassword(newPassword);
      }

      // Actualizar Firestore
      final updates = {
        'name': name.trim(),
        'experience': experience.index,
        'favoriteTypes': favoriteTypes,
        'bio': bio?.trim().isNotEmpty == true ? bio!.trim() : null,
      };
      await _users.doc(userId).update(updates);
      await fbUser.updateDisplayName(name.trim());

      final updated = await _fetchProfile(userId);
      return AuthResult.success(updated!);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_authErrorMessage(e.code));
    }
  }

  Future<AppUser?> _fetchProfile(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(uid, doc.data() as Map<String, dynamic>);
  }

  String _authErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Este correo ya está registrado.';
      case 'invalid-email':
        return 'El correo no es válido.';
      case 'weak-password':
        return 'La contraseña es muy débil (mínimo 6 caracteres).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos.';
      case 'user-disabled':
        return 'Esta cuenta ha sido deshabilitada.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos.';
      case 'requires-recent-login':
        return 'Por seguridad, vuelve a iniciar sesión antes de cambiar la contraseña.';
      default:
        return 'Ocurrió un error. Inténtalo de nuevo.';
    }
  }
}

class AuthResult {
  final bool ok;
  final AppUser? user;
  final String? errorMessage;

  AuthResult._({required this.ok, this.user, this.errorMessage});

  factory AuthResult.success(AppUser user) =>
      AuthResult._(ok: true, user: user);

  factory AuthResult.error(String message) =>
      AuthResult._(ok: false, errorMessage: message);
}
