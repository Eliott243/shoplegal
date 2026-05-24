import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

sealed class AppException extends Equatable implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

final class AuthException extends AppException {
  const AuthException(super.message, {super.code});
}

final class NetworkException extends AppException {
  const NetworkException(super.message, {super.code});
}

final class SubscriptionRequiredException extends AppException {
  const SubscriptionRequiredException()
      : super('Passez au plan Solo ou Agency pour utiliser les audits et l’IA.');
}

final class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// Maps Supabase Auth (GoTrue) errors to clear user messages.
String mapAuthError(Object error) {
  if (error is supa.AuthException) {
    final msg = error.message.toLowerCase();

    if (msg.contains('email not confirmed') ||
        msg.contains('email_not_confirmed')) {
      return 'Confirmez votre email via le lien reçu, puis reconnectez-vous.';
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'Un compte existe déjà avec cet email.';
    }
    if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
      return 'Email ou mot de passe incorrect.';
    }
    if (msg.contains('password') && msg.contains('least')) {
      return 'Le mot de passe doit contenir au moins 6 caractères (8 recommandés).';
    }
    if (msg.contains('user not found')) {
      return 'Aucun compte trouvé avec cet email.';
    }
    if (msg.contains('signup') && msg.contains('disabled')) {
      return 'Les inscriptions sont désactivées. Activez Sign up dans Supabase Auth.';
    }
    return error.message;
  }

  final lower = error.toString().toLowerCase();
  if (lower.contains('email not confirmed')) {
    return 'Confirmez votre email, puis reconnectez-vous.';
  }
  if (lower.contains('already registered')) {
    return 'Un compte existe déjà avec cet email.';
  }
  if (lower.contains('invalid login') || lower.contains('invalid credentials')) {
    return 'Email ou mot de passe incorrect.';
  }
  return error.toString().replaceAll('Exception: ', '');
}
