import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import '../../../core/app_constants.dart';

class RegisterController extends GetxController {
  final firstNameCtrl       = TextEditingController();
  final lastNameCtrl        = TextEditingController();
  final emailCtrl           = TextEditingController();
  final phoneCtrl           = TextEditingController();
  final passwordCtrl        = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();

  final isLoading       = false.obs;
  final obscurePassword = true.obs;
  final obscureConfirm  = true.obs;
  final errorMessage    = ''.obs;

  final _dio = Dio(BaseOptions(baseUrl: 'https://boutique-fflda.fr/api/v1'));

  void togglePassword() => obscurePassword.value = !obscurePassword.value;
  void toggleConfirm()  => obscureConfirm.value  = !obscureConfirm.value;

  @override
  void onClose() {
    firstNameCtrl.dispose();
    lastNameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    passwordCtrl.dispose();
    confirmPasswordCtrl.dispose();
    super.onClose();
  }

  Future<void> register() async {
    errorMessage.value = '';

    if (firstNameCtrl.text.trim().isEmpty ||
        lastNameCtrl.text.trim().isEmpty  ||
        emailCtrl.text.trim().isEmpty     ||
        passwordCtrl.text.isEmpty) {
      errorMessage.value = 'Veuillez remplir tous les champs';
      return;
    }

    if (passwordCtrl.text != confirmPasswordCtrl.text) {
      errorMessage.value = 'Les mots de passe ne correspondent pas';
      return;
    }

    if (passwordCtrl.text.length < 6) {
      errorMessage.value = 'Minimum 6 caractères';
      return;
    }

    try {
      isLoading.value = true;
      await _dio.post('/auth/register', data: {
        'firstName': firstNameCtrl.text.trim(),
        'lastName':  lastNameCtrl.text.trim(),
        'email':     emailCtrl.text.trim(),
        'phone':     phoneCtrl.text.trim(),
        'password':  passwordCtrl.text,
      });

      Get.offAllNamed('/login');

      Get.snackbar(
        'Compte créé', 'Vous pouvez maintenant vous connecter',
        snackPosition: SnackPosition.TOP,
        backgroundColor: kNavy,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 8,
      );
    } on DioException catch (e) {
      errorMessage.value =
          e.response?.data?['message'] ?? "Erreur lors de l'inscription";
    } finally {
      isLoading.value = false;
    }
  }
}