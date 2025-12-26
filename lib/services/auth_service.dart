import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:convert';
import '../models/user.dart';

class AuthService {
  static const String _usersBoxName = 'users';
  static const String _currentUserBoxName = 'current_user';
  static Box<User>? _usersBox;
  static Box<String>? _currentUserBox;

  static Future<void> init() async {
    _usersBox = await Hive.openBox<User>(_usersBoxName);
    _currentUserBox = await Hive.openBox<String>(_currentUserBoxName);
  }

  static String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  static Future<User?> register({
    required String email,
    required String password,
    required String username,
  }) async {
    if (_usersBox == null) await init();

    // Check if email already exists
    final existingUsers = _usersBox!.values.where((u) => u.email == email);
    if (existingUsers.isNotEmpty) {
      throw Exception('Email đã được sử dụng');
    }

    // Check if username already exists
    final existingUsername = _usersBox!.values.where((u) => u.username == username);
    if (existingUsername.isNotEmpty) {
      throw Exception('Tên tài khoản đã được sử dụng');
    }

    // Create new user
    final user = User(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      email: email,
      password: _hashPassword(password),
      username: username,
      createdAt: DateTime.now(),
    );

    await _usersBox!.put(user.id, user);
    return user;
  }

  static Future<User?> login({
    required String email,
    required String password,
  }) async {
    if (_usersBox == null) await init();

    final hashedPassword = _hashPassword(password);
    final user = _usersBox!.values.firstWhere(
      (u) => u.email == email && u.password == hashedPassword,
      orElse: () => throw Exception('Email hoặc mật khẩu không đúng'),
    );

    // Save current user
    await _currentUserBox!.put('current', user.id);
    return user;
  }

  static Future<void> logout() async {
    if (_currentUserBox == null) await init();
    await _currentUserBox!.delete('current');
  }

  static User? getCurrentUser() {
    // Auto-init if not already initialized
    if (_currentUserBox == null || _usersBox == null) {
      // Note: This is synchronous check, actual init is async
      // But getCurrentUser is typically called after init in app lifecycle
      return null;
    }
    
    final userId = _currentUserBox!.get('current');
    if (userId == null) return null;
    
    return _usersBox!.get(userId);
  }
  
  // Initialize services - should be called at app start
  static Future<void> ensureInitialized() async {
    if (_usersBox == null || _currentUserBox == null) {
      await init();
    }
  }

  static Future<User?> updateUser(User updatedUser) async {
    if (_usersBox == null) await init();
    await _usersBox!.put(updatedUser.id, updatedUser);
    return updatedUser;
  }

  static Future<void> deleteUser(String userId) async {
    if (_usersBox == null) await init();
    await _usersBox!.delete(userId);
    final currentUserId = _currentUserBox!.get('current');
    if (currentUserId == userId) {
      await logout();
    }
  }

  static List<User> getAllUsers() {
    if (_usersBox == null) return [];
    return _usersBox!.values.toList();
  }
}

