import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/add_product_controller.dart';

class AddProductPage extends StatelessWidget {
  const AddProductPage({Key? key}) : super(key: key);

  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed = Color(0xFFE30613);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AddProductController>();
    final w = MediaQuery.of(context).size.width;
    final isMobile = w < 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: isMobile
                    ? Column(
                        children: [
                          _buildInfoCard(controller),
                          const SizedBox(height: 16),
                          _buildPriceCard(controller),
                          const SizedBox(height: 16),
                          _buildImageCard(controller),
                          const SizedBox(height: 16),
                          _buildFooter(controller),
                        ],
                      )
                    : Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  children: [
                                    _buildInfoCard(controller),
                                    const SizedBox(height: 16),
                                    _buildPriceCard(controller),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildImageCard(controller),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildFooter(controller),
                        ],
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
            child: Text('Ajouter un produit',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(AddProductController controller) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(Icons.info_outline, 'Informations générales'),
          const SizedBox(height: 16),
          _buildField('Nom du produit *', controller.nameCtrl,
              hint: 'ex: Kimono compétition adulte'),
          const SizedBox(height: 12),
          _buildTextArea('Description', controller.descriptionCtrl,
              hint: 'Décrivez le produit...'),
          const SizedBox(height: 12),
          _buildCategoryDropdown(controller),
        ],
      ),
    );
  }

  Widget _buildPriceCard(AddProductController controller) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(Icons.euro_outlined, 'Prix & stock'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildField('Prix (€) *', controller.priceCtrl,
                    hint: '0.00',
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildField('Stock *', controller.stockCtrl,
                    hint: '0',
                    keyboardType: TextInputType.number),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE0E0E0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Produit actif',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: primaryDark)),
                Obx(() => Switch(
                      value: controller.isActive.value,
                      onChanged: (v) => controller.isActive.value = v,
                      activeColor: primaryDark,
                    )),
              ],
            ),
          ),
          Obx(() {
            if (controller.error.value.isEmpty) return const SizedBox();
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(controller.error.value,
                  style: const TextStyle(color: primaryRed, fontSize: 12)),
            );
          }),
        ],
      ),
    );
  }

 Widget _buildImageCard(AddProductController controller) {
  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFEEEEEE)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cardTitle(Icons.photo_outlined, 'Image du produit'),
        const SizedBox(height: 12),
        _imagePlaceholder(),
        const SizedBox(height: 12),
        _buildField('URL de l\'image', controller.imageUrlCtrl,
            hint: 'https://...'),
        const SizedBox(height: 6),
        const Text('Colle l\'URL d\'une image hébergée en ligne',
            style: TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    ),
  );
}

  Widget _imagePlaceholder() {
    return Container(
      height: 160,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFEEF1F8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Center(
        child: Icon(Icons.image_outlined, color: Colors.grey, size: 48),
      ),
    );
  }

  Widget _buildFooter(AddProductController controller) {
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
                  : controller.saveProduct,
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
              label: const Text('Enregistrer le produit',
                  style: TextStyle(color: Colors.white, fontSize: 14)),
            )),
      ],
    );
  }

  Widget _cardTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: primaryRed, size: 16),
        const SizedBox(width: 6),
        Text(title,
            style: const TextStyle(
                color: primaryDark,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _buildField(String label, TextEditingController ctrl,
      {String hint = '', TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 5),
        TextField(
          controller: ctrl,
          keyboardType: keyboardType,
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
          onChanged: (_) {},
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
          maxLines: 4,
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

  Widget _buildCategoryDropdown(AddProductController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Catégorie *',
            style: TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 5),
        Obx(() => DropdownButtonFormField<String>(
              value: controller.selectedCategoryId.value.isEmpty
                  ? null
                  : controller.selectedCategoryId.value,
              hint: const Text('Sélectionner une catégorie',
                  style: TextStyle(fontSize: 13, color: Colors.grey)),
              decoration: InputDecoration(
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
              ),
              items: controller.categories
                  .map((cat) => DropdownMenuItem(
                        value: cat.id,
                        child: Text(cat.name,
                            style: const TextStyle(
                                fontSize: 13, color: primaryDark)),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  controller.selectedCategoryId.value = val;
                }
              },
            )),
      ],
    );
  }
}