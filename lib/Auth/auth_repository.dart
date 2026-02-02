import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  /// Register user with Email & Password and save profile in Firestore
  Future<UserCredential> registerEmailPassword({
    required String email,
    required String password,
    required String name,
    required String contact,
    String? address,
    required String role,
    String? impairedEmail,
  }) async {
    // Create user account in Firebase Auth
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = cred.user!.uid;
    final now = FieldValue.serverTimestamp();

    // Save ONLY under "users" collection
    await _db.collection('users').doc(uid).set({
      'uid': uid,
      'email': email,
      'name': name,
      'contact': contact,
      'address': address,
      'role': role,
      'impairedEmail': impairedEmail,
      'active': true, // NEW
      'linkedTo': null, // Will be updated later in RegisterPage logic
      'createdAt': now,
    });

    return cred;
  }

  /// Login user with Email & Password
  Future<UserCredential> loginEmailPassword({
    required String email,
    required String password,
  }) async {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Send password reset email
  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  /// Get user role ("Impaired" or "Carer")
  Future<String?> getRole(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return doc.data()?['role'] as String?;
  }

  /// Sign out
  Future<void> signOut() => _auth.signOut();
}
