/// Role pengguna dari `profiles.role`.
enum UserRole {
  user,
  kasir,
  owner;

  /// Nilai tak dikenal diperlakukan sebagai `user` agar tidak memberi akses staf
  /// secara tidak sengaja.
  static UserRole parse(String? value) {
    return switch (value) {
      'kasir' => UserRole.kasir,
      'owner' => UserRole.owner,
      _ => UserRole.user,
    };
  }

  bool get isStaff => this == UserRole.kasir || this == UserRole.owner;

  String get label => switch (this) {
    UserRole.user => 'Pelanggan',
    UserRole.kasir => 'Kasir',
    UserRole.owner => 'Owner',
  };
}
