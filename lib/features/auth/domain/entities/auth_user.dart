enum AuthProviderType { phone, google, apple, unknown }

class AuthUser {
  const AuthUser({
    required this.id,
    this.phone,
    this.email,
    this.contactEmail,
    this.provider = AuthProviderType.unknown,
  });

  final String id;

  /// Phone number associated with the Supabase Auth account.
  final String? phone;

  /// Email belonging to the authentication identity.
  final String? email;

  /// PatchBro contact email. This is separate from Supabase Auth email.
  final String? contactEmail;

  final AuthProviderType provider;

  bool get isPhoneProvider => provider == AuthProviderType.phone;

  bool get isGoogleProvider => provider == AuthProviderType.google;

  bool get isAppleProvider => provider == AuthProviderType.apple;

  bool get isSocialProvider => isGoogleProvider || isAppleProvider;
}
