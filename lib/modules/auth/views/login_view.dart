import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_constants.dart';
import '../controllers/auth_controller.dart';

class LoginView extends GetView<AuthController> {
  const LoginView({super.key});

@override
Widget build(BuildContext context) {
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
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(),
              const SizedBox(height: 28),
              _buildCard(),
            ],
          ),
        ),
      ),
    ),
  );
}
  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: kNavy,
            borderRadius: BorderRadius.circular(16),
          ),
          child: FranceLutteLogo(size: 120),
        ),
        const SizedBox(height: 14),
        const Text(
          'E-Boutique-FFLDA',
          style: TextStyle(
          
             color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 4),
      Text(
  'Connexion à votre espace',
  style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 13),
),
      ],
    );
  }

  Widget _buildCard() {
    return Container(
      width: 420,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: kBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kNavyBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Adresse email'),
          const SizedBox(height: 6),
          _buildField(
            controller: controller.emailCtrl,
            hint: 'exemple@email.com',
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          _buildLabel('Mot de passe'),
          const SizedBox(height: 6),
          Obx(() => _buildPasswordField(
                controller: controller.passwordCtrl,
                obscure: controller.obscurePassword.value,
                onToggle: controller.togglePassword,
              )),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Obx(() => Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: controller.rememberMe.value,
                          onChanged: (val) =>
                              controller.rememberMe.value = val!,
                          activeColor: kRed,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          side: BorderSide(color: kNavyBorder),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Se souvenir de moi',
                        style: TextStyle(color: kMuted, fontSize: 12),
                      ),
                    ],
                  )),
              GestureDetector(
                onTap: () => Get.toNamed('/forgot-password'),
                child: const Text(
                  'Mot de passe oublié ?',
                  style: TextStyle(
                    color: kRed,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Obx(() => controller.errorMessage.value.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    controller.errorMessage.value,
                    style: const TextStyle(color: kRed, fontSize: 12),
                  ),
                )
              : const SizedBox()),
          const SizedBox(height: 16),
          Obx(() => _buildButton(
                label: 'SE CONNECTER',
                isLoading: controller.isLoading.value,
                onTap: controller.login,
              )),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: Divider(color: kNavyBorder, thickness: 0.8)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('ou', style: TextStyle(color: kMuted, fontSize: 12)),
              ),
              Expanded(child: Divider(color: kNavyBorder, thickness: 0.8)),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: GestureDetector(
              onTap: () => Get.toNamed('/register'),
              child: RichText(
                text: const TextSpan(
                  text: "Pas de compte ? ",
                  style: TextStyle(color: kMuted, fontSize: 13),
                  children: [
                    TextSpan(
                      text: "S'inscrire",
                      style: TextStyle(
                        color: kRed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) => Text(
        text,
        style: const TextStyle(
          color: kNavy,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      );

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) =>
      Container(
        height: 48,
        decoration: BoxDecoration(
          color: kNavyLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kNavyBorder, width: 0.8),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(icon, color: kMuted, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                keyboardType: keyboardType,
                style: const TextStyle(color: kNavy, fontSize: 13),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(color: kMuted, fontSize: 13),
                  border: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildPasswordField({
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggle,
  }) =>
      Container(
        height: 48,
        decoration: BoxDecoration(
          color: kNavyLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kNavyBorder, width: 0.8),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            const Icon(Icons.lock_outline, color: kMuted, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                obscureText: obscure,
                style: const TextStyle(color: kNavy, fontSize: 13),
                decoration: const InputDecoration(
                  hintText: '••••••••',
                  hintStyle: TextStyle(color: kMuted, fontSize: 13),
                  border: InputBorder.none,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: kMuted,
                size: 18,
              ),
              onPressed: onToggle,
            ),
          ],
        ),
      );

  Widget _buildButton({
    required String label,
    required bool isLoading,
    required VoidCallback onTap,
  }) =>
      SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          onPressed: isLoading ? null : onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: kRed,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
        ),
      );
}