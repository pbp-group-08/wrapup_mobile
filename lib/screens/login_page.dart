import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/session.dart';
import '../widgets/app_drawer.dart';
import '../widgets/wrapup_chrome.dart';
import '../widgets/wrapup_sheets.dart';
import 'home_page.dart';
import 'supplier_profile_page.dart';
import 'suppliers_style.dart';

// login and registration screen for umkm and supplier users
class LoginPage extends StatefulWidget {
  /// true: langsung tampil di mode daftar akun.
  final bool register;

  const LoginPage({super.key, this.register = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  late bool _isRegisterMode = widget.register;
  bool _isLoading = false;
  String _selectedRole = 'UMKM';

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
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
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    setState(() => _isLoading = true);

    try {
      dynamic response;
      if (_isRegisterMode) {
        response = await request.postJson(
          apiUrl('/auth/api/register/'),
          jsonEncode({
            'username': username,
            'email': email,
            'role': _selectedRole,
            'password1': password,
            'password2': confirmPassword,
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
          showSupplierSnackBar(
            context,
            _extractErrorMessage(response),
            isError: true,
          );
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
        showSupplierSnackBar(
          context,
          _isRegisterMode
              ? 'Registrasi berhasil! Selamat datang, $loggedUsername.'
              : 'Berhasil masuk sebagai $loggedUsername.',
          isError: false,
        );
        sessionChanges.value++;
        _leave();
      } else {
        showSupplierSnackBar(
          context,
          _extractErrorMessage(response),
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showSupplierSnackBar(
        context,
        'Gagal terhubung ke server: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Kembali ke halaman yang membuka login, atau ke Beranda kalau tidak ada.
  void _leave() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }

  Future<void> _handleLogout() async {
    if (_isLoading) return;
    final request = context.read<CookieRequest>();

    setState(() => _isLoading = true);

    try {
      await request.logout(apiUrl('/auth/api/logout/'));
      if (!mounted) return;
      showSupplierSnackBar(
        context,
        'Berhasil keluar dari akun.',
        isError: false,
      );
      sessionChanges.value++;
      // Sama seperti web: kembali ke halaman login, dengan Beranda di bawahnya.
      openModule(context, const LoginPage());
    } catch (e) {
      if (!mounted) return;
      showSupplierSnackBar(context, 'Gagal keluar: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _toggleAuthMode() {
    setState(() {
      _isRegisterMode = !_isRegisterMode;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _pickRole() async {
    final picked = await showPickerSheet<String>(
      context,
      title: 'Pilih Peran',
      options: const ['UMKM', 'SUPPLIER'],
      labelOf: (role) => role == 'SUPPLIER' ? 'Supplier' : 'UMKM',
      subtitleOf: (role) => role == 'SUPPLIER'
          ? 'Penjual kemasan ramah lingkungan'
          : 'Pelaku usaha kecil atau pembeli patungan',
      selected: _selectedRole,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedRole = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    final activeUsername = request.loggedIn
        ? request.jsonData['username']?.toString()
        : null;
    final activeRole = request.loggedIn
        ? request.jsonData['role']?.toString()
        : null;
    final isSupplier = activeRole?.toUpperCase() == 'SUPPLIER';
    final heading = request.loggedIn
        ? 'Akun Saya'
        : (_isRegisterMode ? 'Daftar Akun' : 'Masuk');
    final subtitle = request.loggedIn
        ? 'Anda sedang masuk dan dapat menggunakan seluruh fitur WrapUp.'
        : (_isRegisterMode
              ? 'Buat akun UMKM atau Supplier.'
              : 'Masuk untuk ikut patungan dan menulis ulasan.');

    return Theme(
      data: suppliersTheme(context),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: suppliersAppBar(
            context,
            username: activeUsername,
            showLoginButton: false,
          ),
          drawer: const AppDrawer(),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SupplierBackRow(
                      label: 'Kembali',
                      onTap: _leave,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      heading,
                      style: const TextStyle(
                        fontFamily: suppliersFont,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: SupplierColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: suppliersFont,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: SupplierColors.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (request.loggedIn)
                      SupplierGlowCard(
                        radius: 28,
                        border: 3,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: SupplierColors.ink,
                                  foregroundColor: Colors.white,
                                  child: Text(
                                    (activeUsername != null &&
                                            activeUsername.isNotEmpty)
                                        ? activeUsername[0].toUpperCase()
                                        : 'U',
                                    style: const TextStyle(
                                      fontFamily: suppliersFont,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        activeUsername != null &&
                                                activeUsername.isNotEmpty
                                            ? 'Masuk sebagai $activeUsername'
                                            : 'Sesi aktif terdeteksi',
                                        style: const TextStyle(
                                          fontFamily: suppliersFont,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: SupplierColors.ink,
                                        ),
                                      ),
                                      if (activeRole != null &&
                                          activeRole.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: SupplierColors.badgeBlueBg,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            'Peran: $activeRole',
                                            style: const TextStyle(
                                              fontFamily: suppliersFont,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: SupplierColors.badgeBlueFg,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (isSupplier) ...[
                              const SizedBox(height: 14),
                              FilledButton(
                                onPressed: _isLoading
                                    ? null
                                    : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const SupplierProfilePage(),
                                        ),
                                      ),
                                child: const Text('Kelola Profil Saya'),
                              ),
                            ],
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SupplierColors.red,
                                side: const BorderSide(
                                  color: SupplierColors.red,
                                ),
                              ),
                              onPressed: _isLoading ? null : _handleLogout,
                              icon: const Icon(Icons.logout, size: 16),
                              label: const Text('Keluar'),
                            ),
                          ],
                        ),
                      )
                    else
                      // tampilkan form masuk atau daftar hanya ketika belum login
                      SupplierGlowCard(
                        radius: 28,
                        border: 3,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SupplierFieldLabel('Username *'),
                              TextFormField(
                                key: const ValueKey('auth_username'),
                                controller: _usernameController,
                                enabled: !_isLoading,
                                decoration: supplierFieldDecoration(
                                  hint: 'Username',
                                ),
                                textInputAction: TextInputAction.next,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Username wajib diisi';
                                  }
                                  return null;
                                },
                              ),
                              if (_isRegisterMode) ...[
                                const SizedBox(height: 10),
                                const SupplierFieldLabel('Email'),
                                TextFormField(
                                  key: const ValueKey('auth_email'),
                                  controller: _emailController,
                                  enabled: !_isLoading,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: supplierFieldDecoration(
                                    hint: 'nama@contoh.com',
                                  ),
                                  textInputAction: TextInputAction.next,
                                  validator: (value) {
                                    final text = (value ?? '').trim();
                                    if (text.isNotEmpty &&
                                        !text.contains('@')) {
                                      return 'Format email tidak valid';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 10),
                                const SupplierFieldLabel('Peran *'),
                                InkWell(
                                  key: const ValueKey('auth_role'),
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: _isLoading ? null : _pickRole,
                                  child: InputDecorator(
                                    decoration: supplierFieldDecoration(
                                      hint: 'UMKM',
                                      suffixIcon: const Icon(
                                        Icons.keyboard_arrow_down,
                                        color: SupplierColors.ink,
                                      ),
                                    ),
                                    child: Text(
                                      _selectedRole == 'SUPPLIER'
                                          ? 'Supplier'
                                          : 'UMKM',
                                      style: const TextStyle(
                                        fontFamily: suppliersFont,
                                        color: SupplierColors.ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              const SupplierFieldLabel('Password *'),
                              TextFormField(
                                key: const ValueKey('auth_password'),
                                controller: _passwordController,
                                enabled: !_isLoading,
                                obscureText: _obscurePassword,
                                decoration: supplierFieldDecoration(
                                  hint: '••••••••',
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                  ),
                                ),
                                textInputAction: _isRegisterMode
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                onFieldSubmitted: _isRegisterMode
                                    ? null
                                    : (_) => _handleSubmit(),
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
                                const SizedBox(height: 10),
                                const SupplierFieldLabel('Ulangi Password *'),
                                TextFormField(
                                  key: const ValueKey('auth_confirm_password'),
                                  controller: _confirmPasswordController,
                                  enabled: !_isLoading,
                                  obscureText: _obscureConfirmPassword,
                                  decoration: supplierFieldDecoration(
                                    hint: '••••••••',
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscureConfirmPassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscureConfirmPassword =
                                              !_obscureConfirmPassword;
                                        });
                                      },
                                    ),
                                  ),
                                  onFieldSubmitted: (_) => _handleSubmit(),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Konfirmasi password wajib diisi';
                                    }
                                    if (value != _passwordController.text) {
                                      return 'Password tidak cocok';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _isLoading ? null : _handleSubmit,
                                child: _isLoading
                                    ? const LoadingDots(color: Colors.white)
                                    : Text(_isRegisterMode ? 'Daftar' : 'Masuk'),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: _isLoading ? null : _toggleAuthMode,
                                child: Text(
                                  _isRegisterMode
                                      ? 'Sudah punya akun? Masuk'
                                      : 'Belum punya akun? Daftar',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    const SupplierFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
