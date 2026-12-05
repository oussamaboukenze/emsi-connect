import 'package:firebase_auth/firebase_auth.dart';

String authErrorMessage(FirebaseAuthException error) => switch (error.code) {
  'email-already-in-use' => 'Cette adresse email est déjà utilisée.',
  'invalid-email' => 'Adresse email invalide.',
  'weak-password' => 'Choisissez un mot de passe plus fort.',
  'invalid-credential' ||
  'invalid-login-credentials' ||
  'wrong-password' ||
  'user-not-found' => 'Email ou mot de passe incorrect.',
  'user-disabled' => 'Ce compte est désactivé.',
  'network-request-failed' => 'Connexion réseau indisponible.',
  'too-many-requests' => 'Trop de tentatives. Réessayez plus tard.',
  'operation-not-allowed' => 'La connexion par email est indisponible.',
  _ => 'L’opération a échoué. Réessayez.',
};
