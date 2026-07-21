import 'dart:convert';

class User {
  final int id;
  final String fullName;
  final String email;
  final String role;
  final int? storeId;

  User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.storeId,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      fullName: json['fullName'] ?? json['full_name'] ?? '',
      email: json['email'],
      role: json['role'] ?? 'owner',
      storeId: json['store_id'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'role': role,
      'store_id': storeId,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory User.fromJsonString(String source) => User.fromJson(jsonDecode(source));
}
