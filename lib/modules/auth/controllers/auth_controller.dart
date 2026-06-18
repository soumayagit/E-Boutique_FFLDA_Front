import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/auth_model.dart';
import '../../users/controllers/user_controller.dart';
import '../../cart/controllers/cart_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PasswordStrength { empty, weak, medium, strong }

class AuthController extends GetxController {
  final emailCtrl           = TextEditingController();
  final passwordCtrl        = TextEditingController();
  final firstNameCtrl       = TextEditingController();
  final lastNameCtrl        = TextEditingController();
  final phoneCtrl           = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();
  final rememberMe          = false.obs;

  final isLoading       = false.obs;
  final obscurePassword = true.obs;
  final obscureConfirm  = true.obs;
  final errorMessage    = ''.obs;

  // Validation en temps réel
  final emailError       = ''.obs;
  final passwordError    = ''.obs;
  final passwordStrength = PasswordStrength.empty.obs;

  static const baseUrl = 'http://localhost:3000/api/v1';

  void togglePassword() => obscurePassword.value = !obscurePassword.value;
  void toggleConfirm()  => obscureConfirm.value  = !obscureConfirm.value;

  @override
  void onInit() {
    super.onInit();
    _loadSavedCredentials();
  }

  // ── Validation email ──
  void validateEmail(String value) {
    final regex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,4}$');
    emailError.value =
        value.isEmpty || regex.hasMatch(value) ? '' : 'Email invalide';
  }

  // ── Validation mot de passe ──
  String? _checkPasswordRules(String password) {
    if (password.length < 8)                              return 'Minimum 8 caractères';
    if (!RegExp(r'[A-Z]').hasMatch(password))             return 'Au moins une majuscule';
    if (!RegExp(r'[a-z]').hasMatch(password))             return 'Au moins une minuscule';
    if (!RegExp(r'[0-9]').hasMatch(password))             return 'Au moins un chiffre';
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password))
                                                          return 'Au moins un caractère spécial';
    return null;
  }

  // ── Force du mot de passe ──
  PasswordStrength _computeStrength(String password) {
    if (password.isEmpty) return PasswordStrength.empty;
    int score = 0;
    if (password.length >= 8)                             score++;
    if (RegExp(r'[A-Z]').hasMatch(password))              score++;
    if (RegExp(r'[a-z]').hasMatch(password))              score++;
    if (RegExp(r'[0-9]').hasMatch(password))              score++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password)) score++;
    if (score <= 2) return PasswordStrength.weak;
    if (score <= 4) return PasswordStrength.medium;
    return PasswordStrength.strong;
  }

  void onPasswordChanged(String value) {
    passwordStrength.value = _computeStrength(value);
    passwordError.value = value.isEmpty ? '' : (_checkPasswordRules(value) ?? '');
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('remember_me') ?? false) {
      emailCtrl.text    = prefs.getString('saved_email')    ?? '';
      passwordCtrl.text = prefs.getString('saved_password') ?? '';
      rememberMe.value  = true;
    }
  }

  Future<void> _saveCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe.value) {
      await prefs.setString('saved_email',    emailCtrl.text);
      await prefs.setString('saved_password', passwordCtrl.text);
      await prefs.setBool('remember_me', true);
    } else {
      await prefs.remove('saved_email');
      await prefs.remove('saved_password');
      await prefs.setBool('remember_me', false);
    }
  }

  // ── Login ──
  Future<void> login() async {
    if (emailCtrl.text.isEmpty || passwordCtrl.text.isEmpty) {
      errorMessage.value = 'Veuillez remplir tous les champs';
      return;
    }

    isLoading.value    = true;
    errorMessage.value = '';

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email':    emailCtrl.text.trim(),
          'password': passwordCtrl.text,
        }),
      );

      if (response.statusCode == 200) {
        await _saveCredentials();

        final auth  = AuthModel.fromJson(jsonDecode(response.body));
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', auth.accessToken);
        await prefs.setString('user_role',    auth.role);        
await prefs.setString('user_firstName', auth.firstName); 
await prefs.setString('user_lastName',  auth.lastName);  
await prefs.setString('user_email',     auth.email);     

        final userController = Get.put(UserController(), permanent: true);
        userController.setToken(auth.accessToken);

        Get.snackbar(
          'Succès', 'Connexion réussie',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 8,
        );
await userController.getProfile();

        // Navigation vers la home
        Get.offAllNamed('/home');

        // Recharge le panier après navigation (délai pour laisser la route s'installer)
        Future.delayed(const Duration(milliseconds: 300), () {
          if (Get.isRegistered<CartController>()) {
            Get.find<CartController>().loadCart();
          }
        });

      } else {
        final body = jsonDecode(response.body);
        errorMessage.value = body['message'] ?? 'Erreur de connexion';
      }
    } catch (e) {
      errorMessage.value = 'Erreur: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  // ── Register ──
  Future<void> register() async {
    if (firstNameCtrl.text.trim().isEmpty ||
        lastNameCtrl.text.trim().isEmpty  ||
        emailCtrl.text.trim().isEmpty     ||
        passwordCtrl.text.isEmpty) {
      errorMessage.value = 'Veuillez remplir tous les champs';
      return;
    }

    final emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,4}$');
    if (!emailRegex.hasMatch(emailCtrl.text.trim())) {
      errorMessage.value = 'Email invalide';
      return;
    }

    final pwdError = _checkPasswordRules(passwordCtrl.text);
    if (pwdError != null) {
      errorMessage.value = pwdError;
      return;
    }

    if (passwordCtrl.text != confirmPasswordCtrl.text) {
      errorMessage.value = 'Les mots de passe ne correspondent pas';
      return;
    }

    isLoading.value    = true;
    errorMessage.value = '';

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'firstName': firstNameCtrl.text.trim(),
          'lastName':  lastNameCtrl.text.trim(),
          'email':     emailCtrl.text.trim(),
          'phone':     phoneCtrl.text.trim(),
          'password':  passwordCtrl.text,
        }),
      );

      if (response.statusCode == 201) {
        Get.snackbar(
          'Succès', 'Compte créé avec succès',
          backgroundColor: const Color(0xFF1D9E75),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 8,
        );
        Get.offAllNamed('/login');
      } else {
        final body = jsonDecode(response.body);
        errorMessage.value = body['message'] ?? 'Erreur inscription';
      }
    } catch (e) {
      errorMessage.value = 'Erreur réseau';
    } finally {
      isLoading.value = false;
    }
  }

  // ── Logout ──
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    // Supprime les credentials et le token
    await prefs.remove('saved_email');
    await prefs.remove('saved_password');
    await prefs.remove('access_token');
    await prefs.setBool('remember_me', false);

    // Reset le panier local (sans supprimer en base)
    if (Get.isRegistered<CartController>()) {
      Get.find<CartController>().cart.value = null;
    }

    Get.offAllNamed('/login');
  }

  @override
  void onClose() {
    emailCtrl.dispose();
    passwordCtrl.dispose();
    firstNameCtrl.dispose();
    lastNameCtrl.dispose();
    phoneCtrl.dispose();
    confirmPasswordCtrl.dispose();
    super.onClose();
  }
}