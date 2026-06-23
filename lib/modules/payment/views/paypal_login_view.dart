import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PaypalLoginView extends StatefulWidget {
  const PaypalLoginView({super.key});

  @override
  State<PaypalLoginView> createState() => _PaypalLoginViewState();
}

class _PaypalLoginViewState extends State<PaypalLoginView> {
  final emailCtrl    = TextEditingController(text: 'buyer@sandbox.paypal.com');
  final passwordCtrl = TextEditingController();
  bool isLoading     = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                // Logo PayPal
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF003087),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('PayPal',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1)),
                ),
                const SizedBox(height: 8),
                const Text('Connexion sécurisée',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 32),

                // Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFFE0E0E0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Connectez-vous à votre compte',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF002C8C))),
                      const SizedBox(height: 20),

                      // Email
                      const Text('E-mail',
                          style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF333333))),
                      const SizedBox(height: 6),
                      TextField(
                        controller: emailCtrl,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'exemple@email.com',
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: const BorderSide(
                                  color: Color(0xFFCCCCCC))),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: const BorderSide(
                                  color: Color(0xFFCCCCCC))),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Mot de passe
                      const Text('Mot de passe',
                          style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF333333))),
                      const SizedBox(height: 6),
                      TextField(
                        controller: passwordCtrl,
                        obscureText: true,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: '••••••••',
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: const BorderSide(
                                  color: Color(0xFFCCCCCC))),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: const BorderSide(
                                  color: Color(0xFFCCCCCC))),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text('Mot de passe oublié ?',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue[700])),
                      ),
                      const SizedBox(height: 20),

                      // Bouton connexion
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0070BA),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                          ),
                          onPressed: () {
                            setState(() => isLoading = true);
                            Future.delayed(
                                const Duration(seconds: 1), () {
                              setState(() => isLoading = false);
                              Get.toNamed('/paypal-confirm',
                                  arguments: Get.arguments);
                            });
                          },
                          child: isLoading
                              ? const SizedBox(
                                  width: 20, height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2))
                              : const Text('Se connecter',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600)),
                        ),
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),

                      // Payer sans compte
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Color(0xFF0070BA)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                          ),
                          onPressed: () => Get.toNamed(
                              '/paypal-confirm',
                              arguments: Get.arguments),
                          child: const Text('Payer par carte sans compte',
                              style: TextStyle(
                                  color: Color(0xFF0070BA),
                                  fontSize: 14)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.lock_outline, size: 14, color: Colors.grey),
                    SizedBox(width: 4),
                    Text('Connexion sécurisée SSL',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}