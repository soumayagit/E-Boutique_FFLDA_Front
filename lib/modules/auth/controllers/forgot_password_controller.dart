// lib/modules/auth/controllers/forgot_password_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import '../../../core/app_constants.dart';

class ForgotPasswordController extends GetxController {
  final emailCtrl = TextEditingController();
  final isSending = false.obs;

  final _dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api/v1'));

  @override
  void onClose() {
    emailCtrl.dispose();
    super.onClose();
  }

  Future<void> sendResetEmail() async {
    final email = emailCtrl.text.trim();

    if (email.isEmpty || !GetUtils.isEmail(email)) {
      Get.snackbar(
        'Erreur', 'Email invalide',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 8,
      );
      return;
    }

    try {
      isSending.value = true;
      await _dio.post('/auth/forgot-password', data: {'email': email});

      Get.snackbar(
        'Email envoyé', 'Vérifiez votre boîte mail',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: kRed,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 8,
      );

      Get.back();
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? 'Email introuvable';
      Get.snackbar(
        'Erreur', msg,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 8,
      );
    } finally {
      isSending.value = false;
    }
  }
}