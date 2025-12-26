import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'package:hive/hive.dart';
import 'reminder_settings_screen.dart';
import '../services/prayer_data_service.dart';
import '../models/user.dart';
import 'login_screen.dart';
import 'user_management_screen.dart';
import 'saved_prayers_screen.dart';
import 'favorite_prayers_screen.dart';
import 'history_screen.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  void _loadCurrentUser() {
    setState(() {
      _currentUser = AuthService.getCurrentUser();
    });
  }

  Future<void> _handleLogin() async {
    final user = await Navigator.push<User>(
      context,
      MaterialPageRoute(
        builder: (context) => LoginScreen(
          onLoginSuccess: (user) {
            _loadCurrentUser();
            return user;
          },
        ),
      ),
    );
    if (user != null) {
      _loadCurrentUser();
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc muốn đăng xuất?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.logout();
      _loadCurrentUser();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài khoản'),
        actions: [
          if (_currentUser != null)
            IconButton(
              icon: const Icon(Icons.settings),
              tooltip: 'Quản lý người dùng',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const UserManagementScreen(),
                  ),
                );
                _loadCurrentUser();
              },
            ),
        ],
      ),
      body: _currentUser == null
          ? _buildNotLoggedIn()
          : _buildLoggedIn(),
    );
  }

  Widget _buildNotLoggedIn() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.account_circle_outlined,
              size: 100,
              color: Colors.grey,
            ),
            const SizedBox(height: 24),
            const Text(
              'Chưa đăng nhập',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Đăng nhập để sử dụng các tính năng:',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            const Text('• Lưu bài kinh'),
            const Text('• Yêu thích bài kinh'),
            const Text('• Xem lịch sử'),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _handleLogin,
              icon: const Icon(Icons.login),
              label: const Text('Đăng nhập'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoggedIn() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // User info card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  child: Icon(Icons.person, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentUser!.username,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _currentUser!.email,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        
        // User management
        ListTile(
          leading: const Icon(Icons.people, color: Colors.purple),
          title: const Text('Quản lý tài khoản'),
          subtitle: const Text('Xem danh sách tất cả tài khoản'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const UserManagementScreen(),
              ),
            );
            _loadCurrentUser();
          },
        ),
        const Divider(),
        
        // Saved prayers
        ListTile(
          leading: const Icon(Icons.bookmark, color: Colors.blue),
          title: const Text('Bài kinh đã lưu'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SavedPrayersScreen(),
              ),
            );
          },
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.alarm, color: Colors.teal),
          title: const Text('Nhắc đọc kinh hằng ngày'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ReminderSettingsScreen()));
          },
        ),
        const Divider(),
        
        // Favorite prayers
        ListTile(
          leading: const Icon(Icons.favorite, color: Colors.red),
          title: const Text('Bài kinh yêu thích'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const FavoritePrayersScreen(),
              ),
            );
          },
        ),
        const Divider(),
        
        // History
        ListTile(
          leading: const Icon(Icons.history, color: Colors.orange),
          title: const Text('Lịch sử xem'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const HistoryScreen(),
              ),
            );
          },
        ),
        const Divider(),
        
        // Logout
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text('Đăng xuất'),
          onTap: _handleLogout,
        ),
      ],
    );
  }
}

