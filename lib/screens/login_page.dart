import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import 'home_page.dart';

// login and registration screen for umkm and supplier users
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isRegisterMode = false;
  bool _isLoading = false;
  String _selectedRole = 'UMKM';

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : WrapUpColors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _extractErrorMessage(dynamic response) {
    if (response is Map) {
      if (response['error'] != null) {
        return response['error'].toString();
      }
      final errors = response['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = <String>[];
        for (final entry in errors.entries) {
          final value = entry.value;
          if (value is List && value.isNotEmpty) {
            messages.add(value.first.toString());
          } else if (value != null) {
            messages.add(value.toString());
          }
        }
        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  Future<void> _handleSubmit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    final request = context.read<CookieRequest>();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    setState(() => _isLoading = true);

    try {
      dynamic response;
      if (_isRegisterMode) {
        response = await request.postJson(
          apiUrl('/auth/api/register/'),
          jsonEncode({
            'username': username,
            'password': password,
            'role': _selectedRole,
          }),
        );

        if (response is Map && response['status'] == true) {
          // log in right after registration to persist active session
          response = await request.login(
            apiUrl('/auth/api/login/'),
            {'username': username, 'password': password},
          );
        } else {
          if (!mounted) return;
          _showSnackBar(_extractErrorMessage(response), isError: true);
          return;
        }
      } else {
        response = await request.login(
          apiUrl('/auth/api/login/'),
          {'username': username, 'password': password},
        );
      }

      if (!mounted) return;

      if (request.loggedIn) {
        final loggedUsername =
            request.jsonData['username']?.toString() ?? username;
        _showSnackBar(
          _isRegisterMode
              ? 'Registrasi berhasil! Selamat datang, $loggedUsername.'
              : 'Berhasil masuk sebagai $loggedUsername.',
          isError: false,
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      } else {
        _showSnackBar(_extractErrorMessage(response), isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal terhubung ke server: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleLogout() async {
    if (_isLoading) return;
    final request = context.read<CookieRequest>();

    setState(() => _isLoading = true);

    try {
      await request.logout(apiUrl('/auth/api/logout/'));
      if (!mounted) return;
      _showSnackBar('Berhasil keluar dari akun.', isError: false);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal keluar: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final request = context.read<CookieRequest>();
    final activeUsername = request.jsonData['username']?.toString();
    final activeRole = request.jsonData['role']?.toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          request.loggedIn
              ? 'Akun Saya'
              : (_isRegisterMode ? 'Daftar Akun' : 'Masuk'),
        ),
      ),
      drawer: const AppDrawer(),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: WrapUpColors.navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'WrapUp',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        request.loggedIn
                            ? 'Anda sedang masuk dan dapat menggunakan seluruh fitur WrapUp.'
                            : (_isRegisterMode
                                ? 'Daftar sebagai UMKM atau Supplier kemasan ramah lingkungan.'
                                : 'Masuk untuk mengakses fitur patungan dan profil pemasok.'),
                        style: const TextStyle(color: WrapUpColors.lime),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (request.loggedIn)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            color: WrapUpColors.green,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activeUsername != null &&
                                          activeUsername.isNotEmpty
                                      ? 'Masuk sebagai $activeUsername'
                                      : 'Sesi aktif terdeteksi',
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: WrapUpColors.navy,
                                  ),
                                ),
                                if (activeRole != null && activeRole.isNotEmpty)
                                  Text(
                                    'Peran: $activeRole',
                                    style: textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _isLoading ? null : _handleLogout,
                            child: const Text('Keluar'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  // tampilkan form masuk/daftar hanya ketika pengguna belum login
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _isRegisterMode
                                  ? 'Buat Akun Baru'
                                  : 'Masuk ke Akun',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: WrapUpColors.navy,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _usernameController,
                              enabled: !_isLoading,
                              decoration: const InputDecoration(
                                labelText: 'Username',
                                hintText: 'Masukkan username',
                                prefixIcon: Icon(Icons.person_outline),
                                border: OutlineInputBorder(),
                              ),
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Username wajib diisi';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              enabled: !_isLoading,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                hintText: 'Masukkan password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                              ),
                              onFieldSubmitted: (_) => _handleSubmit(),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Password wajib diisi';
                                }
                                if (_isRegisterMode && value.length < 8) {
                                  return 'Password minimal 8 karakter';
                                }
                                return null;
                              },
                            ),
                            if (_isRegisterMode) ...[
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedRole,
                                decoration: const InputDecoration(
                                  labelText: 'Peran Pengguna',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'UMKM',
                                    child: Text('UMKM (Pembeli Patungan)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'SUPPLIER',
                                    child: Text('Supplier (Pemasok Kemasan)'),
                                  ),
                                ],
                                onChanged: _isLoading
                                    ? null
                                    : (value) {
                                        if (value != null) {
                                          setState(() {
                                            _selectedRole = value;
                                          });
                                        }
                                      },
                              ),
                            ],
                            const SizedBox(height: 20),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: WrapUpColors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              onPressed: _isLoading ? null : _handleSubmit,
                              child: _isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _isRegisterMode ? 'Daftar' : 'Masuk',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        _isRegisterMode = !_isRegisterMode;
                                        _formKey.currentState?.reset();
                                      });
                                    },
                              child: Text(
                                _isRegisterMode
                                    ? 'Sudah punya akun? Masuk'
                                    : 'Belum punya akun? Daftar sekarang',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
