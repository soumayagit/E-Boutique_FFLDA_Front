import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/add_category_controller.dart';

class AddCategoryPage extends StatelessWidget {
  const AddCategoryPage({Key? key}) : super(key: key);

  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed = Color(0xFFE30613);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AddCategoryController>();
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: w < 600 ? w : 500),
                    child: Column(
                      children: [
                        _buildFormCard(controller),
                        const SizedBox(height: 16),
                        _buildFooter(controller),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      color: primaryDark,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text('Créer une catégorie',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard(AddCategoryController controller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.category_outlined, color: primaryRed, size: 16),
              const SizedBox(width: 6),
              const Text('Informations de la catégorie',
                  style: TextStyle(
                      color: primaryDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 16),
          _buildField('Nom de la catégorie *', controller.nameCtrl,
              hint: 'ex: Tenues & kimonos FFLDA'),
          const SizedBox(height: 12),
          _buildTextArea('Description', controller.descriptionCtrl,
              hint: 'Décrivez la catégorie...'),
          const SizedBox(height: 12),
          _imagePreview(controller),
          const SizedBox(height: 12),
          Obx(() => IgnorePointer(
                ignoring: controller.pickedImageBytes.value != null,
                child: Opacity(
                  opacity: controller.pickedImageBytes.value != null ? 0.4 : 1,
                  child: _buildField('URL de l\'image', controller.imageUrlCtrl,
                      hint: 'https://...'),
                ),
              )),
          const SizedBox(height: 6),
          const Text('Colle l\'URL d\'une image hébergée en ligne (Unsplash recommandé)',
              style: TextStyle(fontSize: 11, color: Colors.grey)),
          Obx(() {
            if (controller.error.value.isEmpty) return const SizedBox();
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(controller.error.value,
                  style: const TextStyle(color: primaryRed, fontSize: 12)),
            );
          }),
        ],
      ),
    );
  }

  Widget _imagePreview(AddCategoryController controller) {
    return Obx(() {
      final bytes = controller.pickedImageBytes.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 140,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF1F8),
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            child: bytes != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(bytes, fit: BoxFit.cover),
                      Positioned(
                        top: 6, right: 6,
                        child: GestureDetector(
                          onTap: controller.clearPickedImage,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                                color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                    ],
                  )
                : const Center(
                    child: Icon(Icons.image_outlined,
                        color: Colors.grey, size: 48),
                  ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: controller.isUploadingImage.value
                ? null
                : controller.pickImage,
            icon: const Icon(Icons.upload_outlined, size: 18),
            label: Text(bytes == null
                ? 'Choisir une image depuis mon appareil'
                : 'Changer l\'image'),
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryDark,
              side: const BorderSide(color: Color(0xFFE0E0E0)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildFooter(AddCategoryController controller) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text('Annuler',
              style: TextStyle(color: Colors.grey, fontSize: 14)),
        ),
        const SizedBox(width: 10),
        Obx(() => ElevatedButton.icon(
              onPressed: controller.isLoading.value
                  ? null
                  : controller.saveCategory,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryDark,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              icon: controller.isLoading.value
                  ? const SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check, color: Colors.white, size: 18),
              label: const Text('Créer la catégorie',
                  style: TextStyle(color: Colors.white, fontSize: 14)),
            )),
      ],
    );
  }

  Widget _buildField(String label, TextEditingController ctrl,
      {String hint = ''}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 5),
        TextField(
          controller: ctrl,
          style: const TextStyle(fontSize: 13, color: primaryDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            filled: true,
            fillColor: const Color(0xFFF8F9FB),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: primaryDark),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextArea(String label, TextEditingController ctrl,
      {String hint = ''}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 5),
        TextField(
          controller: ctrl,
          maxLines: 3,
          style: const TextStyle(fontSize: 13, color: primaryDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            filled: true,
            fillColor: const Color(0xFFF8F9FB),
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: primaryDark),
            ),
          ),
        ),
      ],
    );
  }
}