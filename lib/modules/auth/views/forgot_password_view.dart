// lib/modules/auth/views/forgot_password_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_constants.dart';
import '../controllers/forgot_password_controller.dart';

class ForgotPasswordView extends StatelessWidget {
  const ForgotPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(ForgotPasswordController());

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0A1330), // bleu marine profond
              Color(0xFF1D2E6E), // bleu intermédiaire
              Color(0xFFB3121F), // rouge sombre
              Color(0xFFE30613), // rouge FFLDA
            ],
            stops: [0.0, 0.4, 0.75, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.12),
                            ),
                            child: const Icon(Icons.lock_reset_outlined,
                                color: Colors.white, size: 36),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Réinitialiser votre mot de passe',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Entrez votre email pour recevoir\nun lien de réinitialisation',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.75),
                                fontSize: 13.5),
                          ),
                          const SizedBox(height: 28),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: kBackground,
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: kNavyBorder, width: 0.8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Email',
                                    style: TextStyle(
                                        color: kNavy,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 6),
                                Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: kNavyLight,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: kNavyBorder, width: 0.8),
                                  ),
                                  child: Row(
                                    children: [
                                      const SizedBox(width: 12),
                                      const Icon(Icons.mail_outline,
                                          color: kMuted, size: 18),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextField(
                                          controller: ctrl.emailCtrl,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          style: const TextStyle(
                                              color: kNavy, fontSize: 13),
                                          decoration: InputDecoration(
                                            hintText: 'exemple@email.com',
                                            hintStyle: TextStyle(
                                                color: kMuted, fontSize: 13),
                                            border: InputBorder.none,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Obx(() => SizedBox(
                                      width: double.infinity,
                                      height: 48,
                                      child: ElevatedButton(
                                        onPressed: ctrl.isSending.value
                                            ? null
                                            : ctrl.sendResetEmail,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: kRed,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        child: ctrl.isSending.value
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Text(
                                                'Envoyer le lien',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 1.5,
                                                ),
                                              ),
                                      ),
                                    )),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          GestureDetector(
                            onTap: () => Get.offNamed('/login'),
                            child: RichText(
                              text: TextSpan(
                                text: 'Vous vous souvenez ? ',
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.75),
                                    fontSize: 12),
                                children: const [
                                  TextSpan(
                                    text: 'Se connecter',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.offNamed('/login'),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          ),
          const Expanded(
            child: Text(
              'Mot de passe oublié',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 22),
        ],
      ),
    );
  }
}