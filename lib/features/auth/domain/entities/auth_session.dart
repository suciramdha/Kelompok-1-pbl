import 'user_role.dart';

/// Identitas minimum dari Supabase Auth (sebelum role profil dimuat).
class AuthIdentity {
  const AuthIdentity({required this.id, this.email});

  final String id;
  final String? email;
}

/// Sesi aplikasi: identitas auth + role nyata dari `profiles.role`.
class AuthSession {
  const AuthSession({required this.id, required this.role, this.email});

  final String id;
  final String? email;
  final UserRole role;

  bool get isStaff => role.isStaff;

  @override
  bool operator ==(Object other) {
    return other is AuthSession &&
        other.id == id &&
        other.email == email &&
        other.role == role;
  }

  @override
  int get hashCode => Object.hash(id, email, role);
}
