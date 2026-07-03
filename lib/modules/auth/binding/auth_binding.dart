import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/register_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    // ── Force la suppression et recréation à chaque navigation ──
    // Évite l'usage de TextEditingController détruits lors des
    // transitions rapides entre /login et /register.
    Get.delete<AuthController>(force: true);
    Get.put<AuthController>(AuthController());

    Get.delete<RegisterController>(force: true);
    Get.put<RegisterController>(RegisterController());
  }
}