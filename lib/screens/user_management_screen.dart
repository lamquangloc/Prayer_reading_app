import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../models/user.dart';
import 'login_screen.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  List<User> _users = [];
  final TextEditingController _usernameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  void _loadUsers() {
    setState(() {
      _users = AuthService.getAllUsers();
    });
  }

  Future<void> _editUsername(User user) async {
    _usernameController.text = user.username;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đổi tên người dùng'),
        content: TextField(
          controller: _usernameController,
          decoration: const InputDecoration(
            labelText: 'Tên tài khoản',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              if (_usernameController.text.trim().isNotEmpty &&
                  _usernameController.text.trim().length >= 3) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final updatedUser = user.copyWith(
          username: _usernameController.text.trim(),
        );
        await AuthService.updateUser(updatedUser);
        _loadUsers();
        
        final currentUser = AuthService.getCurrentUser();
        if (currentUser?.id == user.id) {
          // Refresh current user if it's the logged in user
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã cập nhật tên người dùng')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Lỗi: ${e.toString()}')),
          );
        }
      }
    }
  }

  Future<void> _deleteUser(User user) async {
    final currentUser = AuthService.getCurrentUser();
    final isCurrentUser = currentUser?.id == user.id;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa người dùng'),
        content: Text(
          isCurrentUser
              ? 'Bạn đang đăng nhập với tài khoản này. Xóa sẽ đăng xuất bạn. Bạn có chắc?'
              : 'Bạn có chắc muốn xóa người dùng "${user.username}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.deleteUser(user.id);
      _loadUsers();
      
      if (isCurrentUser && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý người dùng'),
      ),
      body: _users.isEmpty
          ? const Center(
              child: Text('Chưa có người dùng nào'),
            )
          : ListView.builder(
              itemCount: _users.length,
              padding: const EdgeInsets.all(8),
              itemBuilder: (context, index) {
                final user = _users[index];
                final currentUser = AuthService.getCurrentUser();
                final isCurrentUser = currentUser?.id == user.id;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(user.username[0].toUpperCase()),
                    ),
                    title: Text(
                      user.username,
                      style: TextStyle(
                        fontWeight: isCurrentUser
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.email),
                        if (isCurrentUser)
                          const Text(
                            '(Đang đăng nhập)',
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          tooltip: 'Đổi tên',
                          onPressed: () => _editUsername(user),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          tooltip: 'Xóa',
                          color: Colors.red,
                          onPressed: () => _deleteUser(user),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final user = await Navigator.push<User>(
            context,
            MaterialPageRoute(
              builder: (context) => LoginScreen(
                onLoginSuccess: (user) {
                  _loadUsers();
                  return user;
                },
              ),
            ),
          );
          if (user != null) {
            _loadUsers();
          }
        },
        tooltip: 'Thêm người dùng',
        child: const Icon(Icons.add),
      ),
    );
  }
}

