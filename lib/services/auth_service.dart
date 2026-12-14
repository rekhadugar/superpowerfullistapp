import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../engine/account_deletion.dart';

enum GoogleUnlink { unlinked, onlySignIn, notLinked }

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn();

  static String? get currentUserId => _auth.currentUser?.uid;

  static bool get isAnonymous => _auth.currentUser?.isAnonymous ?? true;

  static List<String> get providerIds =>
      _auth.currentUser?.providerData.map((provider) => provider.providerId).toList() ?? const [];

  static Future<UserCredential> signInAnonymously() async {
    return await _auth.signInAnonymously();
  }

  static Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final currentUser = _auth.currentUser;
      User? finalUser;

      if (currentUser != null && currentUser.isAnonymous) {
        final userCredential = await currentUser.linkWithCredential(credential);
        finalUser = userCredential.user;
      } else {
        final userCredential = await _auth.signInWithCredential(credential);
        finalUser = userCredential.user;
      }

      if (finalUser != null && finalUser.email != null) {
        await FirebaseFirestore.instance.collection('users').doc(finalUser.uid).set({
          'email': finalUser.email!.toLowerCase(),
          'displayName': finalUser.displayName ?? 'Listicle User',
          'lastLogin': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      return finalUser;
    } catch (e) {
      print("ERROR: Google Sign-In Failed: $e");

      // FIXED: If the database write fails or any other error occurs,
      // forcefully sign out of the Google cache so the account picker isn't bypassed next time.
      await _googleSignIn.signOut();
      await _auth.signOut();

      return null;
    }
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  /// Removes Google when another sign-in still opens this same account.
  static Future<GoogleUnlink> unlinkGoogle() async {
    final user = _auth.currentUser;
    if (user == null) return GoogleUnlink.notLinked;
    final ids = user.providerData.map((provider) => provider.providerId).toList();
    if (!googleIsLinked(ids)) return GoogleUnlink.notLinked;
    if (!canUnlinkGoogle(ids)) return GoogleUnlink.onlySignIn;
    await user.unlink(googleProviderId);
    await _googleSignIn.signOut();
    return GoogleUnlink.unlinked;
  }

  /// Google must sign in again immediately before the account is deleted.
  /// A cancelled Google prompt throws [AccountDeletionCancelled].
  static Future<void> prepareAccountDeletion() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final ids = user.providerData.map((provider) => provider.providerId).toList();
    if (!ids.contains(googleProviderId)) return;
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) throw AccountDeletionCancelled();
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    await user.reauthenticateWithCredential(credential);
  }

  static Future<void> deleteSignedInUser() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.delete();
    await _googleSignIn.signOut();
  }
}

class AccountDeletionCancelled implements Exception {}