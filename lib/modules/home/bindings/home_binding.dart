import 'package:get/get.dart';
import '../../catalog/controllers/catalog_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CatalogController>(() => CatalogController());
  }
}