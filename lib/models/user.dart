import 'package:hive/hive.dart';

class User extends HiveObject {
  String id;
  String email;
  String password; // Hashed password
  String username;
  DateTime createdAt;

  User({
    required this.id,
    required this.email,
    required this.password,
    required this.username,
    required this.createdAt,
  });

  User copyWith({
    String? id,
    String? email,
    String? password,
    String? username,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      password: password ?? this.password,
      username: username ?? this.username,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

