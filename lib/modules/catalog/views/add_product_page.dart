import 'dart:typed_data';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/add_product_controller.dart';
import 'package:e_boutique_front/core/widgets/main_layout.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({Key? key}) : super(key: key);

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  static const Color primaryDark  = Color(0xFF0D1B3E);
  static const Color primaryRed   = Color(0xFFE30613);

  late final AddProductController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<AddProductController>();
    // Listen aux controllers pour rebuild
    controller.largeurCtrl.addListener(() => setState(() {}));
    controller.longueurCtrl.addListener(() => setState(() {}));
    controller.epaisseurCtrl.addListener(() => setState(() {}));
  }

  
  @override
Widget build(BuildContext context) {
  final w        = MediaQuery.of(context).size.width;
  final isMobile = w < 600;

  return MainLayout(
    title: 'Ajouter un produit',
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: isMobile
          ? Column(
              children: [
                _buildInfoCard(),
                const SizedBox(height: 16),
                _buildPriceCard(),
                const SizedBox(height: 16),
                _buildImageCard(),
                const SizedBox(height: 16),
                Obx(() => controller.isTapisCategory
                    ? Column(children: [
                        _buildDimensionsCard(),
                        const SizedBox(height: 16),
                      ])
                    : const SizedBox()),
                _buildFooter(),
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
                          _buildInfoCard(),
                          const SizedBox(height: 16),
                          _buildPriceCard(),
                          const SizedBox(height: 16),
                          Obx(() => controller.isTapisCategory
                              ? _buildDimensionsCard()
                              : const SizedBox()),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: _buildImageCard()),
                  ],
                ),
                const SizedBox(height: 16),
                _buildFooter(),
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
            child: const Icon(Icons.arrow_back,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text('Ajouter un produit',
                style: TextStyle(
                    color:      Colors.white,
                    fontSize:   20,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: const Color(0xFFEEEEEE)),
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
          _buildCategoryDropdown(),
        ],
      ),
    );
  }

  Widget _buildPriceCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: const Color(0xFFEEEEEE)),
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
                    hint:         '0.00',
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildField('Stock *', controller.stockCtrl,
                    hint:         '0',
                    keyboardType: TextInputType.number),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color:        const Color(0xFFF8F9FB),
              borderRadius: BorderRadius.circular(10),
              border:       Border.all(color: const Color(0xFFE0E0E0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Produit actif',
                    style: TextStyle(
                        fontSize:   13,
                        fontWeight: FontWeight.w500,
                        color:      primaryDark)),
                Obx(() => Switch(
                      value:       controller.isActive.value,
                      onChanged:   (v) => controller.isActive.value = v,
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
                  style: const TextStyle(
                      color: primaryRed, fontSize: 12)),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDimensionsCard() {
    final l  = controller.largeurCtrl.text;
    final lo = controller.longueurCtrl.text;
    final e  = controller.epaisseurCtrl.text;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(Icons.straighten_outlined, 'Dimensions du tapis'),
          const SizedBox(height: 8),

          // ── Upload plan OCR ──────────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color:        const Color(0xFFEEF1F8),
              borderRadius: BorderRadius.circular(10),
              border:       Border.all(color: const Color(0xFFD0D8F0)),
            ),
            child: Column(
              children: [
                const Icon(Icons.upload_file_outlined,
                    color: primaryDark, size: 28),
                const SizedBox(height: 6),
                const Text(
                  'Uploader le plan technique du tapis',
                  style: TextStyle(
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                      color:      primaryDark),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Les dimensions seront détectées automatiquement',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                Obx(() => ElevatedButton.icon(
                  onPressed: controller.isDetectingDimensions.value
                      ? null
                      : _pickAndExtractDimensions,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryDark,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: controller.isDetectingDimensions.value
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.image_search_outlined,
                          color: Colors.white, size: 16),
                  label: Text(
                    controller.isDetectingDimensions.value
                        ? 'Détection en cours...'
                        : 'Choisir le plan',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13),
                  ),
                )),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Champs largeur / longueur ────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: _buildDimensionField(
                    'Largeur (cm)', controller.largeurCtrl),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDimensionField(
                    'Longueur (cm)', controller.longueurCtrl),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _buildDimensionField('Épaisseur (cm)', controller.epaisseurCtrl),
          const SizedBox(height: 12),

          // ── Aperçu client ────────────────────────────────────────────────
          if (l.isNotEmpty || lo.isNotEmpty || e.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:        const Color(0xFFE1F5EE),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFF1D9E75).withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.visibility_outlined,
                      color: Color(0xFF085041), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Aperçu client : '
                      '${controller.largeurPreview} × '
                      '${controller.longueurPreview} × '
                      '${controller.epaisseurPreview}',
                      style: const TextStyle(
                          color:      Color(0xFF085041),
                          fontSize:   12,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDimensionField(
      String label, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 5),
        TextField(
          controller:   ctrl,
          keyboardType: const TextInputType.numberWithOptions(
              decimal: true),
          style: const TextStyle(fontSize: 13, color: primaryDark),
          decoration: InputDecoration(
            hintText:  '0',
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            filled:         true,
            fillColor:      const Color(0xFFF8F9FB),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: primaryDark),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickAndExtractDimensions() async {
    final uploadInput = html.FileUploadInputElement();
    uploadInput.accept = 'image/*';
    uploadInput.click();

    await uploadInput.onChange.first;
    final file = uploadInput.files?.first;
    if (file == null) return;

    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);
    await reader.onLoad.first;

    final bytes    = Uint8List.fromList(
        (reader.result as List).cast<int>());
    final fileName = file.name;

    await controller.extractDimensionsFromPlan(bytes, fileName);
    setState(() {}); // ← force rebuild après détection
  }

Widget _buildImageCard() {
  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color:        Colors.white,
      borderRadius: BorderRadius.circular(14),
      border:       Border.all(color: const Color(0xFFEEEEEE)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cardTitle(Icons.photo_outlined, 'Image du produit'),
        const SizedBox(height: 12),
        Obx(() {
          final bytes = controller.pickedImageBytes.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 160,
                width:  double.infinity,
                decoration: BoxDecoration(
                  color:        const Color(0xFFEEF1F8),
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
                                    color: Colors.black54,
                                    shape: BoxShape.circle),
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
        }),
        const SizedBox(height: 12),
        Obx(() => IgnorePointer(
              ignoring: controller.pickedImageBytes.value != null,
              child: Opacity(
                opacity:
                    controller.pickedImageBytes.value != null ? 0.4 : 1,
                child: _buildField(
                    'URL de l\'image', controller.imageUrlCtrl,
                    hint: 'https://...'),
              ),
            )),
        const SizedBox(height: 6),
        const Text('Colle l\'URL d\'une image hébergée en ligne',
            style: TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    ),
  );
}
  Widget _buildFooter() {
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
                elevation:       0,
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
                  : const Icon(Icons.check,
                      color: Colors.white, size: 18),
              label: const Text('Enregistrer le produit',
                  style: TextStyle(
                      color: Colors.white, fontSize: 14)),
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
                color:      primaryDark,
                fontSize:   13,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _buildField(
    String label,
    TextEditingController ctrl, {
    String        hint          = '',
    TextInputType keyboardType  = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 5),
        TextField(
          controller:   ctrl,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 13, color: primaryDark),
          decoration: InputDecoration(
            hintText:  hint,
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            filled:         true,
            fillColor:      const Color(0xFFF8F9FB),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: primaryDark),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextArea(
    String label,
    TextEditingController ctrl, {
    String hint = '',
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 5),
        TextField(
          controller: ctrl,
          maxLines:   4,
          style: const TextStyle(fontSize: 13, color: primaryDark),
          decoration: InputDecoration(
            hintText:  hint,
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            filled:         true,
            fillColor:      const Color(0xFFF8F9FB),
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:   const BorderSide(color: primaryDark),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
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
                filled:         true,
                fillColor:      const Color(0xFFF8F9FB),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:   const BorderSide(color: Color(0xFFE0E0E0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:   const BorderSide(color: Color(0xFFE0E0E0)),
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