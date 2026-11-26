import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/biometric_service.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final BiometricService _biometricService = BiometricService();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _enableBiometrics = true;

  // Paleta Deep Berry / Wine Rose
  static const Color _primaryBerry = Color(0xFFA8385B);
  static const Color _darkWine = Color(0xFF6B1D38);
  static const Color _softBlush = Color(0xFFF7ECEF);

  // Validaciones en vivo de contraseña
  bool get _hasMinLength => _passwordController.text.length >= 8;
  bool get _hasUppercase => RegExp(r'[A-Z]').hasMatch(_passwordController.text);
  bool get _hasLowercase => RegExp(r'[a-z]').hasMatch(_passwordController.text);
  bool get _hasNumber => RegExp(r'[0-9]').hasMatch(_passwordController.text);
  bool get _hasSpecialChar =>
      RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\]').hasMatch(_passwordController.text);

  bool get _isPasswordStrong =>
      _hasMinLength &&
          _hasUppercase &&
          _hasLowercase &&
          _hasNumber &&
          _hasSpecialChar;

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  Future<void> _registerUser() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isPasswordStrong) {
      _showMessage('Cumple todos los requisitos de seguridad en tu contraseña.');
      return;
    }

    setState(() => _isLoading = true);

    // Si el usuario activó biometría, verifica con el diálogo nativo del teléfono (Rostro / Huella)
    if (_enableBiometrics) {
      final bool isAvailable = await _biometricService.isBiometricAvailable();
      if (isAvailable) {
        final bool verified =
        await _biometricService.authenticateWithDeviceBiometrics();
        if (!verified) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          _showMessage(
            'No se verificó tu rostro o huella. Inténtalo de nuevo o desactiva la opción biométrica.',
          );
          return;
        }
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', _nameController.text.trim());
    await prefs.setString('user_email', _emailController.text.trim().toLowerCase());
    await prefs.setString(
      'user_password_hash',
      _hashPassword(_passwordController.text),
    );
    await prefs.setBool('biometrics_enabled', _enableBiometrics);

    if (!mounted) return;
    setState(() => _isLoading = false);

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _darkWine,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget _buildRequirementItem(String text, bool met) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 16,
            color: met ? Colors.green.shade700 : _darkWine.withValues(alpha: 0.45),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              color: met ? Colors.green.shade800 : _darkWine.withValues(alpha: 0.75),
              fontWeight: met ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _softBlush,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: _darkWine),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            children: [
              // Ícono de pisadas de tenis
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_primaryBerry, _darkWine],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryBerry.withValues(alpha: 0.3),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.directions_walk_rounded,
                  size: 40,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Crear cuenta',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: _darkWine,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Configura tu perfil y acceso biométrico',
                style: TextStyle(
                  fontSize: 13.5,
                  color: _darkWine.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 20),

              // Tarjeta de formulario
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: _darkWine.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Nombre completo
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Nombre completo',
                          labelStyle: const TextStyle(color: _darkWine),
                          prefixIcon: const Icon(
                            Icons.person_outline_rounded,
                            color: _primaryBerry,
                          ),
                          filled: true,
                          fillColor: _softBlush.withValues(alpha: 0.55),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: _primaryBerry,
                              width: 1.8,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Completa tu nombre de usuario';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Correo electrónico
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'Correo electrónico',
                          labelStyle: const TextStyle(color: _darkWine),
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            color: _primaryBerry,
                          ),
                          filled: true,
                          fillColor: _softBlush.withValues(alpha: 0.55),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: _primaryBerry,
                              width: 1.8,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa un correo electrónico';
                          }
                          if (!value.contains('@')) {
                            return 'Correo electrónico no válido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Contraseña
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Contraseña segura',
                          labelStyle: const TextStyle(color: _darkWine),
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            color: _primaryBerry,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: _darkWine,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          filled: true,
                          fillColor: _softBlush.withValues(alpha: 0.55),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: _primaryBerry,
                              width: 1.8,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingresa una contraseña';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Checklist de seguridad en vivo
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _softBlush.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildRequirementItem(
                              'Mínimo 8 caracteres',
                              _hasMinLength,
                            ),
                            _buildRequirementItem(
                              'Al menos una mayúscula (A-Z)',
                              _hasUppercase,
                            ),
                            _buildRequirementItem(
                              'Al menos una minúscula (a-z)',
                              _hasLowercase,
                            ),
                            _buildRequirementItem(
                              'Al menos un número (0-9)',
                              _hasNumber,
                            ),
                            _buildRequirementItem(
                              'Al menos un signo (!@#\$%&*)',
                              _hasSpecialChar,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Switch de acceso biométrico nativo (Rostro / Huella)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeColor: _primaryBerry,
                        title: const Text(
                          'Activar Rostro / Huella del teléfono',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _darkWine,
                          ),
                        ),
                        subtitle: Text(
                          'Usa el reconocimiento biométrico nativo de tu dispositivo',
                          style: TextStyle(
                            fontSize: 12,
                            color: _darkWine.withValues(alpha: 0.7),
                          ),
                        ),
                        value: _enableBiometrics,
                        onChanged: (val) {
                          setState(() => _enableBiometrics = val);
                        },
                      ),
                      const SizedBox(height: 16),

                      // Botón de registro
                      SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _registerUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryBerry,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 2,
                          ),
                          icon: _isLoading
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.2,
                            ),
                          )
                              : const Icon(Icons.directions_run_rounded),
                          label: Text(
                            _isLoading ? 'Registrando...' : 'Registrarme',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}