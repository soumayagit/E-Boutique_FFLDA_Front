import 'package:get/get.dart';
import '../views/checkout_page.dart';

class CheckoutBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<CheckoutController>(CheckoutController());
  }
}