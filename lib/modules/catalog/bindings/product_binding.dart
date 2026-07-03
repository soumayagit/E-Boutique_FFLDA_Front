import 'package:get/get.dart';
import '../controllers/product_controller.dart';

class ProductBinding extends Bindings {
  @override
  void dependencies() {
    // ← Force la suppression et recréation à chaque navigation
    Get.delete<ProductController>(force: true);
    Get.put<ProductController>(ProductController());
  }
}