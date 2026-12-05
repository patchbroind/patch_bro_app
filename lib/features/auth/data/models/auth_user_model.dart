import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../../domain/entities/auth_user.dart';

class AuthUserModel {
  const AuthUserModel({
    required this.id,
    this.phone,
    this.email,
    this.contactEmail,
    this.provider = AuthProviderType.unknown,
  });

  final String id;
  final String? phone;
  final String? email;
  final String? contactEmail;
  final AuthProviderType provider;

  factory AuthUserModel.fromSupabaseUser(User user) {
    final appProvider = user.appMetadata['provider']?.toString().toLowerCase();

    // Supabase's app_metadata is the primary source for the
    // account's original provider. Do not use user-editable metadata
    // to decide which fields are locked.
    final provider = switch (appProvider) {
      'phone' => AuthProviderType.phone,
      'google' => AuthProviderType.google,
      'apple' => AuthProviderType.apple,
      _ => AuthProviderType.unknown,
    };

    final metadataEmail = user.userMetadata?['email']?.toString();

    return AuthUserModel(
      id: user.id,
      phone: user.phone,
      email: user.email,
      contactEmail: provider == AuthProviderType.phone ? metadataEmail : null,
      provider: provider,
    );
  }

  AuthUser toEntity() {
    return AuthUser(
      id: id,
      phone: phone,
      email: email,
      contactEmail: contactEmail,
      provider: provider,
    );
  }
}
