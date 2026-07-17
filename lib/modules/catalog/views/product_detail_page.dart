import 'dart:convert';
import 'dart:typed_data';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/review_model.dart';
import '../models/product_model.dart';
import 'zoomable_image.dart';
import '../../cart/controllers/cart_controller.dart';
import 'package:e_boutique_front/core/widgets/main_layout.dart';

const String kApiBaseUrl = 'https://api.boutique-fflda.fr/api/v1';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({Key? key, required this.product}) : super(key: key);
  final dynamic product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const Color primaryDark  = Color(0xFF0D1B3E);
  static const Color primaryRed   = Color(0xFFE30613);
  static const Color primaryGreen = Color(0xFF1D9E75);
  static const Color amber        = Color(0xFFBA7517);

  List<ReviewModel> _reviews       = [];
  double            _averageRating = 0;
  int               _reviewCount   = 0;
  bool              _isLoading     = true;
  String?           _error;

  String? _selectedSize;
  int     _quantity = 1;

  // ── US338 Tapis de lutte ──────────────────────────────────────────────────
  bool   _tapisMode         = true; // true = simple, false = complexe
  final  _longueurCtrl      = TextEditingController();
  final  _largeurCtrl       = TextEditingController();
  final  _epaisseurCtrl     = TextEditingController();
  String? _planFileName;
  Uint8List? _planFileBytes;
  String? _tapisError;
  bool   _isAddingToCart    = false;

Map<int, int> get _ratingDistribution {
  final dist = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
  for (final review in _reviews) {
    final r = review.rating.round().clamp(1, 5);
    dist[r] = (dist[r] ?? 0) + 1;
  }
  return dist;
}
  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<CartController>()) {
      Get.put(CartController());
    }
    _loadReviews();
  }

  @override
  void dispose() {
    _longueurCtrl.dispose();
    _largeurCtrl.dispose();
    _epaisseurCtrl.dispose();
    super.dispose();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> _loadReviews() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final productId       = widget.product.id;
      final reviewsResponse = await http.get(
          Uri.parse('$kApiBaseUrl/products/$productId/reviews'));
      final statsResponse   = await http.get(
          Uri.parse('$kApiBaseUrl/products/$productId/reviews/stats'));

      if (reviewsResponse.statusCode == 200 &&
          statsResponse.statusCode == 200) {
        final List<dynamic>        reviewsJson = jsonDecode(reviewsResponse.body);
        final Map<String, dynamic> statsJson   = jsonDecode(statsResponse.body);
        setState(() {
          _reviews       = reviewsJson.map((j) => ReviewModel.fromJson(j)).toList();
          _averageRating = double.tryParse(statsJson['averageRating'].toString()) ?? 0;
          _reviewCount   = statsJson['reviewCount'] ?? 0;
          _isLoading     = false;
        });
      } else {
        setState(() {
          _error     = 'Impossible de charger les avis.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error     = 'Erreur de connexion au serveur.';
        _isLoading = false;
      });
    }
  }

  Future<void> _submitReview(double rating, String comment) async {
    final token = await _getToken();
    if (token == null) {
      Get.snackbar('Connexion requise',
          'Vous devez être connecté pour laisser un avis.',
          snackPosition: SnackPosition.TOP);
      return;
    }
    try {
      final response = await http.post(
        Uri.parse('$kApiBaseUrl/products/${widget.product.id}/reviews'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'rating': rating, 'comment': comment}),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await _loadReviews();
      } else {
        Get.snackbar('Erreur', 'Impossible de publier l\'avis.',
            snackPosition: SnackPosition.TOP);
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion au serveur.',
          snackPosition: SnackPosition.TOP);
    }
  }

  // ── US338 : validation formulaire tapis ───────────────────────────────────

  bool _validateTapisForm() {
    if (_tapisMode) {
      // Surface simple
      if (_longueurCtrl.text.trim().isEmpty ||
          double.tryParse(_longueurCtrl.text) == null ||
          double.parse(_longueurCtrl.text) <= 0) {
        setState(() => _tapisError = 'La longueur est obligatoire et doit être positive');
        return false;
      }
      if (_largeurCtrl.text.trim().isEmpty ||
          double.tryParse(_largeurCtrl.text) == null ||
          double.parse(_largeurCtrl.text) <= 0) {
        setState(() => _tapisError = 'La largeur est obligatoire et doit être positive');
        return false;
      }
    } else {
      // Surface complexe
      if (_planFileBytes == null) {
        setState(() => _tapisError = 'Veuillez uploader le plan de votre surface');
        return false;
      }
    }
    // Épaisseur toujours obligatoire
    if (_epaisseurCtrl.text.trim().isEmpty ||
        double.tryParse(_epaisseurCtrl.text) == null ||
        double.parse(_epaisseurCtrl.text) <= 0) {
      setState(() => _tapisError = 'L\'épaisseur est obligatoire et doit être positive');
      return false;
    }
    setState(() => _tapisError = null);
    return true;
  }

  // ── US338 : upload fichier plan ───────────────────────────────────────────

void _pickPlanFile() {
  final input = html.FileUploadInputElement();
  input.accept = '.pdf,.png,.jpg,.jpeg';
  input.click();

  input.onChange.listen((event) async {
    final file = input.files?.first;
    if (file == null) return;

    // Vérifie format
    final ext = file.name.split('.').last.toLowerCase();
    if (!['pdf', 'png', 'jpg', 'jpeg'].contains(ext)) {
      setState(() => _tapisError =
          'Format non autorisé. Utilisez PDF, PNG, JPEG ou JPG.');
      return;
    }

    // Vérifie taille (max 10 Mo)
    if (file.size == 0) {
      setState(() => _tapisError = 'Le fichier est vide.');
      return;
    }
    if (file.size > 10 * 1024 * 1024) {
      setState(() => _tapisError = 'Fichier trop volumineux (max 10 Mo).');
      return;
    }

    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);

    try {
      await reader.onLoad.first.timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('timeout'),
      );

      if (reader.result == null) {
        throw Exception('Résultat de lecture vide');
      }

      setState(() {
        _planFileBytes = Uint8List.fromList(
            (reader.result as List).cast<int>());
        _planFileName  = file.name;
        _tapisError    = null;
      });
    } catch (e) {
      setState(() {
        _tapisError = 'Échec de l\'envoi du fichier. Réessayez.';
        _planFileBytes = null;
        _planFileName  = null;
      });
    }
  });

  // Écoute explicitement les erreurs de lecture du navigateur
  input.onError.listen((event) {
    setState(() {
      _tapisError = 'Échec de l\'envoi du fichier. Réessayez.';
      _planFileBytes = null;
      _planFileName  = null;
    });
  });
}

  // ── US338 : ajout au panier tapis ─────────────────────────────────────────

  Future<void> _addTapisToCart() async {
    if (!_validateTapisForm()) return;
    if (_isAddingToCart) return;

    setState(() => _isAddingToCart = true);

    try {
      final token = await _getToken();
      if (token == null) {
        Get.snackbar('Connexion requise',
            'Connectez-vous pour ajouter au panier',
            snackPosition: SnackPosition.TOP);
        return;
      }

      http.Response response;

      if (_tapisMode) {
        // Surface simple → JSON
        response = await http.post(
          Uri.parse('$kApiBaseUrl/cart/items'),
          headers: {
            'Content-Type':  'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'productId': widget.product.id,
            'quantity':  _quantity,
            'longueur':  double.parse(_longueurCtrl.text),
            'largeur':   double.parse(_largeurCtrl.text),
            'epaisseur': double.parse(_epaisseurCtrl.text),
          }),
        );
      } else {
        // Surface complexe → multipart
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$kApiBaseUrl/cart/items/upload-plan'),
        );
        request.headers['Authorization'] = 'Bearer $token';
        request.fields['productId'] = widget.product.id;
        request.fields['quantity']  = '$_quantity';
        request.fields['epaisseur'] = _epaisseurCtrl.text;
        request.files.add(http.MultipartFile.fromBytes(
          'file',
          _planFileBytes!,
          filename: _planFileName!,
        ));
        final streamed = await request.send();
        response = await http.Response.fromStream(streamed);
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Rafraîchit le badge panier
        if (Get.isRegistered<CartController>()) {
          await Get.find<CartController>().loadCart();
        }
        Get.snackbar(
          'Panier', 'Tapis ajouté au panier ✅',
          backgroundColor: primaryGreen,
          colorText:       Colors.white,
          snackPosition:   SnackPosition.TOP,
          margin:          const EdgeInsets.all(16),
          duration:        const Duration(seconds: 2),
        );
      } else {
        final data = jsonDecode(response.body);
        setState(() => _tapisError = data['message'] ?? 'Erreur lors de l\'ajout');
      }
    } catch (e) {
      setState(() => _tapisError = 'Erreur de connexion : $e');
    } finally {
      setState(() => _isAddingToCart = false);
    }
  }

  // ── US338 : section tapis de lutte ────────────────────────────────────────

  Widget _buildTapisSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Titre ────────────────────────────────────────────────────────
          const Row(
            children: [
              Icon(Icons.straighten_outlined,
                  color: primaryDark, size: 18),
              SizedBox(width: 8),
              Text('Configuration du tapis',
                  style: TextStyle(
                      fontSize:   14,
                      fontWeight: FontWeight.w700,
                      color:      primaryDark)),
            ],
          ),
          const SizedBox(height: 14),

          // ── Toggle Simple / Complexe ──────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color:        const Color(0xFFF0F2F5),
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                Expanded(child: _buildModeBtn(
                    'Surface simple', Icons.crop_square_outlined, true)),
                Expanded(child: _buildModeBtn(
                    'Plan complexe', Icons.upload_file_outlined, false)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Épaisseur (toujours visible) ──────────────────────────────
          Container(
            padding: const EdgeInsets.all(10),
            margin:  const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color:        const Color(0xFFE6F1FB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline,
                    color: Color(0xFF185FA5), size: 16),
                SizedBox(width: 8),
                Text('L\'épaisseur est toujours obligatoire',
                    style: TextStyle(
                        fontSize: 12, color: Color(0xFF185FA5))),
              ],
            ),
          ),
          _buildTapisField(
              'Épaisseur (cm) *', _epaisseurCtrl, 'ex: 4'),
          const SizedBox(height: 14),

          // ── Surface simple ────────────────────────────────────────────
          if (_tapisMode) ...[
            Row(
              children: [
                Expanded(
                  child: _buildTapisField(
                      'Longueur (cm) *', _longueurCtrl, 'ex: 1200'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTapisField(
                      'Largeur (cm) *', _largeurCtrl, 'ex: 800'),
                ),
              ],
            ),
            // Aperçu en mètres
            if (_longueurCtrl.text.isNotEmpty &&
                _largeurCtrl.text.isNotEmpty &&
                _epaisseurCtrl.text.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:        const Color(0xFFE1F5EE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.visibility_outlined,
                        color: Color(0xFF085041), size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Aperçu : '
                      '${_formatMeter(_longueurCtrl.text)} × '
                      '${_formatMeter(_largeurCtrl.text)} × '
                      '${_epaisseurCtrl.text} cm',
                      style: const TextStyle(
                          fontSize:   12,
                          color:      Color(0xFF085041),
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ],

          // ── Surface complexe ──────────────────────────────────────────
          if (!_tapisMode) ...[
            GestureDetector(
              onTap: _pickPlanFile,
              child: Container(
                width:   double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color:        _planFileBytes != null
                      ? const Color(0xFFE1F5EE)
                      : const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _planFileBytes != null
                        ? const Color(0xFF1D9E75)
                        : const Color(0xFFE0E0E0),
                    style: BorderStyle.solid,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      _planFileBytes != null
                          ? Icons.check_circle_outline
                          : Icons.cloud_upload_outlined,
                      color: _planFileBytes != null
                          ? const Color(0xFF1D9E75)
                          : Colors.grey,
                      size: 36,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _planFileBytes != null
                          ? _planFileName!
                          : 'Déposez votre plan ici',
                      style: TextStyle(
                          fontSize:   13,
                          fontWeight: FontWeight.w600,
                          color:      _planFileBytes != null
                              ? const Color(0xFF085041)
                              : primaryDark),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _planFileBytes != null
                          ? 'Fichier prêt à être envoyé'
                          : 'PDF, PNG, JPEG ou JPG · max 10 Mo',
                      style: TextStyle(
                          fontSize: 11,
                          color:    _planFileBytes != null
                              ? const Color(0xFF1D9E75)
                              : Colors.grey),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color:        primaryDark,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _planFileBytes != null
                            ? 'Changer le fichier'
                            : 'Choisir un fichier',
                        style: const TextStyle(
                            color:    Colors.white,
                            fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // ── Erreur ────────────────────────────────────────────────────
          if (_tapisError != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.error_outline,
                    color: primaryRed, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_tapisError!,
                      style: const TextStyle(
                          color: primaryRed, fontSize: 12)),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),

          // ── Bouton ajouter au panier ──────────────────────────────────
          SizedBox(
            width:  double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _isAddingToCart
                    ? Colors.grey
                    : primaryGreen,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _isAddingToCart ? null : _addTapisToCart,
              icon: _isAddingToCart
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.add_shopping_cart,
                      color: Colors.white, size: 18),
              label: Text(
                _isAddingToCart ? 'Ajout en cours...' : 'Ajouter au panier',
                style: const TextStyle(
                    color:      Colors.white,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeBtn(String label, IconData icon, bool isSimple) {
    final isActive = _tapisMode == isSimple;
    return GestureDetector(
      onTap: () => setState(() {
        _tapisMode   = isSimple;
        _tapisError  = null;
        _planFileBytes = null;
        _planFileName  = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color:        isActive ? primaryDark : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isActive ? Colors.white : Colors.grey,
                size:  16),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize:   12,
                    fontWeight: FontWeight.w600,
                    color:      isActive ? Colors.white : Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildTapisField(
    String label,
    TextEditingController ctrl,
    String hint,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 5),
        TextField(
          controller:   ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged:    (_) => setState(() => _tapisError = null),
          style: const TextStyle(fontSize: 13, color: primaryDark),
          decoration: InputDecoration(
            hintText:  hint,
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            filled:         true,
            fillColor:      const Color(0xFFF8F9FA),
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

  String _formatMeter(String cm) {
    final v = double.tryParse(cm);
    if (v == null) return '—';
    return '${(v / 100).toStringAsFixed(2)} m';
  }

  // ── Étoiles ───────────────────────────────────────────────────────────────

  Widget _buildStars(double rating, {double size = 18, Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        IconData icon;
        if (rating >= i + 1)  icon = Icons.star;
        else if (rating > i)  icon = Icons.star_half;
        else                  icon = Icons.star_border;
        return Icon(icon, color: color ?? amber, size: size);
      }),
    );
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date).inDays;
    if (diff == 0) return "Aujourd'hui";
    if (diff == 1) return 'Hier';
    if (diff < 30) return 'Il y a $diff j';
    return '${date.day}/${date.month}/${date.year}';
  }

  // ── Galerie ───────────────────────────────────────────────────────────────

  Widget _buildGallery(double height) {
    final imageUrl = widget.product.imageUrl as String?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: imageUrl != null
              ? ZoomableImage(imageUrl: imageUrl, height: height)
              : Container(
                  height: height,
                  width:  double.infinity,
                  color:  const Color(0xFFEEF1F8),
                  child: const Center(
                    child: Icon(Icons.inventory_2_outlined,
                        color: primaryDark, size: 64),
                  ),
                ),
        ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(4, (i) => Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i < 3 ? 8 : 0),
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: const Color(0xFFEEF1F8),
                border: i == 0
                    ? Border.all(color: const Color(0xFF185FA5), width: 2)
                    : Border.all(color: const Color(0xFFF0F0F0)),
              ),
              child: i == 0 && imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(imageUrl, fit: BoxFit.cover))
                  : Icon(Icons.photo_outlined,
                      color: Colors.grey[400], size: 22),
            ),
          )),
        ),
      ],
    );
  }

  // ── Sélecteur de taille ───────────────────────────────────────────────────

  Widget _buildSizeSelector(List<ProductVariant> variants) {
    if (variants.isEmpty) return const SizedBox();

    const sizeOrder = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
    final sortedVariants = [...variants]
      ..sort((a, b) {
        final ai = sizeOrder.indexOf(a.size);
        final bi = sizeOrder.indexOf(b.size);
        if (ai == -1 && bi == -1) return a.size.compareTo(b.size);
        if (ai == -1) return 1;
        if (bi == -1) return -1;
        return ai.compareTo(bi);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text('TAILLE',
                    style: TextStyle(
                        fontSize:   13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color:      primaryDark)),
                if (_selectedSize != null) ...[
                  const SizedBox(width: 8),
                  Text('— $_selectedSize',
                      style: const TextStyle(
                          fontSize: 14, color: Colors.grey)),
                ],
              ],
            ),
            GestureDetector(
              onTap: () {},
              child: const Text('Guide des tailles',
                  style: TextStyle(
                      fontSize: 12,
                      color: primaryRed,
                      decoration: TextDecoration.underline)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: sortedVariants.map((v) {
            final isSelected   = _selectedSize == v.size;
            final isOutOfStock = v.stock <= 0;
            return GestureDetector(
              onTap: isOutOfStock
                  ? null
                  : () => setState(() => _selectedSize = v.size),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width:  44,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color:        isSelected ? primaryDark : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected
                        ? primaryDark
                        : isOutOfStock
                            ? const Color(0xFFE0E0E0)
                            : const Color(0xFFCCCCCC),
                    width: 1,
                  ),
                ),
                child: Text(
                  v.size,
                  style: TextStyle(
                    color: isOutOfStock
                        ? Colors.grey[400]
                        : isSelected ? Colors.white : primaryDark,
                    fontSize:   13,
                    fontWeight: FontWeight.w500,
                    decoration: isOutOfStock
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (_selectedSize != null) ...[
          const SizedBox(height: 6),
          Builder(builder: (_) {
            final v = sortedVariants
                .firstWhere((v) => v.size == _selectedSize);
            return Text(
              v.stock < 5
                  ? 'Stock limité (${v.stock} restants)'
                  : 'En stock',
              style: TextStyle(
                fontSize: 12,
                color: v.stock < 5
                    ? const Color(0xFFBA7517)
                    : const Color(0xFF3B6D11),
              ),
            );
          }),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  // ── Sélecteur de quantité ─────────────────────────────────────────────────

  Widget _buildQuantitySelectorWithMax(int maxStock) {
    return Row(
      children: [
        const Text('Quantité',
            style: TextStyle(
                fontSize:   14,
                fontWeight: FontWeight.w700,
                color:      primaryDark)),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            border:       Border.all(color: const Color(0xFFE0E0E0)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
                icon:  const Icon(Icons.remove, size: 18),
                color: primaryDark,
              ),
              SizedBox(
                width: 36,
                child: Text('$_quantity',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize:   16,
                        fontWeight: FontWeight.w700,
                        color:      primaryDark)),
              ),
              IconButton(
                onPressed: _quantity < maxStock
                    ? () => setState(() => _quantity++)
                    : null,
                icon: Icon(Icons.add,
                    size:  18,
                    color: _quantity < maxStock
                        ? primaryDark
                        : Colors.grey[300]),
              ),
            ],
          ),
        ),
        if (maxStock > 0 && maxStock <= 10) ...[
          const SizedBox(width: 8),
          Text('/ $maxStock',
              style: const TextStyle(
                  fontSize: 12, color: Colors.grey)),
        ],
      ],
    );
  }

  // ── Info tile (livraison / retours) ───────────────────────────────────────

  Widget _buildInfoTile(IconData icon, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryDark, size: 20),
          const SizedBox(height: 8),
          Text(title,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: primaryDark)),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ],
      ),
    );
  }

  // ── Liste de caractéristiques (à partir de la description) ────────────────

  List<Widget> _buildFeatureList(String description) {
    final parts = description
        .split(RegExp(r'[,.•\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (parts.length <= 1) {
      return [
        Text(description,
            style: const TextStyle(
                fontSize: 14, color: Colors.black87, height: 1.6)),
      ];
    }

    return parts.map((feature) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check,
              color: primaryDark, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(feature,
                style: const TextStyle(
                    fontSize: 13, color: Colors.black87, height: 1.4)),
          ),
        ],
      ),
    )).toList();
  }

  // ── Infos produit ─────────────────────────────────────────────────────────

  Widget _buildProductInfo() {
    final product  = widget.product;
    final variants = (product is ProductModel)
        ? product.variants
        : <ProductVariant>[];
    final hasVariants = variants.isNotEmpty;

    final categoryName = (product is ProductModel)
        ? (product.categoryName ?? '').toLowerCase()
        : '';

    final isDocument = categoryName.contains('licence') ||
        categoryName.contains('document')  ||
        categoryName.contains('inscription') ||
        categoryName.contains('frais');

    // ← Détecte si c'est un tapis de lutte (US338)
final isTapisLutte = categoryName.contains('tapis') || 
                     ((product is ProductModel) && product.hasDimensions);
    final canAddToCart = product.stock > 0 &&
        (!hasVariants || _selectedSize != null);

    int maxStock = product.stock as int;
    if (hasVariants && _selectedSize != null) {
      final variant = variants.firstWhere(
          (v) => v.size == _selectedSize,
          orElse: () => variants.first);
      maxStock = variant.stock;
    }

    final displayCategoryName = (product is ProductModel)
        ? (product.categoryName ?? '')
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (displayCategoryName.isNotEmpty) ...[
          Text(displayCategoryName.toUpperCase(),
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: primaryRed,
                  letterSpacing: 1)),
          const SizedBox(height: 8),
        ],
        Text(product.name.toString().toUpperCase(),
            style: const TextStyle(
                fontSize:   26,
                fontWeight: FontWeight.w800,
                color:      primaryDark,
                height: 1.15)),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildStars(_averageRating, size: 14, color: primaryRed),
            const SizedBox(width: 6),
            Text(_averageRating.toStringAsFixed(1),
                style: const TextStyle(
                    fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
            const SizedBox(width: 4),
            const Text('·', style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(width: 4),
            Text('$_reviewCount avis',
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 16),
        Text('${product.price.toStringAsFixed(2)} €',
            style: const TextStyle(
                fontSize:   28,
                fontWeight: FontWeight.w800,
                color:      primaryDark)),
        const SizedBox(height: 16),

        if (product.description != null &&
            (product.description as String).isNotEmpty) ...[
          Text(product.description,
              style: const TextStyle(
                  fontSize: 14,
                  color:    Colors.black87,
                  height:   1.6)),
          const SizedBox(height: 20),
        ],

        // ── US338 : section tapis de lutte ────────────────────────────
        if (isTapisLutte && !isDocument) ...[
          _buildTapisSection(),
          const SizedBox(height: 16),
        ],

        // ── Produit normal ────────────────────────────────────────────
        if (!isTapisLutte && !isDocument) ...[
          _buildSizeSelector(variants),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  border:       Border.all(color: const Color(0xFFE0E0E0)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      icon:  const Icon(Icons.remove, size: 18),
                      color: primaryDark,
                    ),
                    SizedBox(
                      width: 36,
                      child: Text('$_quantity',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize:   16,
                              fontWeight: FontWeight.w700,
                              color:      primaryDark)),
                    ),
                    IconButton(
                      onPressed: _quantity < maxStock
                          ? () => setState(() => _quantity++)
                          : null,
                      icon: Icon(Icons.add,
                          size:  18,
                          color: _quantity < maxStock
                              ? primaryDark
                              : Colors.grey[300]),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canAddToCart
                        ? primaryRed
                        : Colors.grey[400],
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: canAddToCart
    ? () async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('access_token');
        if (token == null) {
          Get.toNamed('/login');
          return;
        }

        final cartCtrl = Get.put(CartController());
        String? variantId;
        if (_selectedSize != null) {
          final v = variants.firstWhere(
              (v) => v.size == _selectedSize);
          variantId = v.id;
        }
        await cartCtrl.addItem(
          product.id,
          _quantity,
          variantId: variantId,
        );
      }
    : null,
                  icon: const Icon(Icons.shopping_bag_outlined,
                      color: Colors.white, size: 18),
                  label: Text(
                    product.stock <= 0
                        ? 'INDISPONIBLE'
                        : hasVariants && _selectedSize == null
                            ? 'CHOISIR UNE TAILLE'
                            : 'AJOUTER AU PANIER',
                    style: const TextStyle(
                        color:      Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (product.description != null &&
              (product.description as String).isNotEmpty)
            ..._buildFeatureList(product.description as String),
          const SizedBox(height: 8),
        ],

        // ── Document ──────────────────────────────────────────────────
        if (isDocument) ...[
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF185FA5),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Get.snackbar(
              'Information',
              'Pour vous inscrire, contactez la FFLDA directement.',
              backgroundColor: const Color(0xFF185FA5),
              colorText:       Colors.white,
              snackPosition:   SnackPosition.TOP,
              margin:          const EdgeInsets.all(16),
              duration:        const Duration(seconds: 4),
            ),
            icon: const Icon(Icons.info_outline,
                color: Colors.white, size: 18),
            label: const Text('S\'inscrire / Contacter la FFLDA',
                style: TextStyle(
                    color:      Colors.white,
                    fontWeight: FontWeight.w600)),
          ),
        ],

        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.local_shipping_outlined,
                color: Colors.grey, size: 18),
            const SizedBox(width: 8),
            Text(
              isDocument ? 'Traitement sous 48h' : 'Livraison 2-4 jours',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(width: 24),
            const Icon(Icons.replay_outlined,
                color: Colors.grey, size: 18),
            const SizedBox(width: 8),
            Text(
              isDocument ? 'Non remboursable' : 'Retours sous 14 jours',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
      ],
    );
  }

  // ── Statut stock ──────────────────────────────────────────────────────────

  Widget _buildStockStatus(int stock) {
    if (stock <= 0) {
      return Row(children: const [
        Icon(Icons.cancel_outlined, color: primaryRed, size: 16),
        SizedBox(width: 4),
        Text('Rupture de stock',
            style: TextStyle(fontSize: 13, color: primaryRed)),
      ]);
    }
    if (stock < 5) {
      return Row(children: [
        const Icon(Icons.error_outline,
            color: Color(0xFFBA7517), size: 16),
        const SizedBox(width: 4),
        Text('Stock limité ($stock restants)',
            style: const TextStyle(
                fontSize: 13, color: Color(0xFFBA7517))),
      ]);
    }
    return Row(children: const [
      Icon(Icons.check_circle_outline,
          color: Color(0xFF3B6D11), size: 16),
      SizedBox(width: 4),
      Text('En stock',
          style: TextStyle(fontSize: 13, color: Color(0xFF3B6D11))),
    ]);
  }

  // ── Distribution avis ─────────────────────────────────────────────────────

  Widget _buildRatingDistribution() {
    final dist  = _ratingDistribution;
    final total = _reviewCount > 0 ? _reviewCount : 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Avis clients',
            style: TextStyle(
                fontSize:   18,
                fontWeight: FontWeight.w700,
                color:      primaryDark)),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(_averageRating.toStringAsFixed(1),
                style: const TextStyle(
                    fontSize:   40,
                    fontWeight: FontWeight.w700,
                    color:      amber)),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStars(_averageRating, size: 17),
                const SizedBox(height: 4),
                Text('Basé sur $_reviewCount avis',
                    style: const TextStyle(
                        fontSize: 13, color: Colors.grey)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),
        for (int star = 5; star >= 1; star--)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  child: Text('$star',
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value:      (dist[star] ?? 0) / total,
                      minHeight:  5,
                      backgroundColor: const Color(0xFFF0F2F5),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFFFAC775)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 30,
                  child: Text(
                    '${(((dist[star] ?? 0) / total) * 100).round()}%',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _showAddReviewSheet,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              side:    const BorderSide(color: Color(0xFFE0E0E0)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.rate_review_outlined,
                color: Color(0xFF185FA5), size: 18),
            label: const Text('Donner mon avis',
                style: TextStyle(
                    color: Color(0xFF185FA5), fontSize: 13)),
          ),
        ),
      ],
    );
  }

  // ── Carte avis ────────────────────────────────────────────────────────────

  Widget _buildReviewCard(ReviewModel review) {
    final initials = review.userName.trim().isNotEmpty
        ? review.userName
            .trim()
            .split(RegExp(r'\s+'))
            .map((w) => w[0])
            .take(2)
            .join()
            .toUpperCase()
        : '?';
    return Container(
      key:     ValueKey(review.id),
      margin:  const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius:          18,
            backgroundColor: const Color(0xFFE6F1FB),
            child: Text(initials,
                style: const TextStyle(
                    color:      Color(0xFF185FA5),
                    fontSize:   13,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(review.userName,
                        style: const TextStyle(
                            fontSize:   14,
                            fontWeight: FontWeight.w700,
                            color:      primaryDark)),
                    Text(_formatDate(review.date),
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 6),
                _buildStars(review.rating, size: 14),
                if (review.comment.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(review.comment,
                      style: const TextStyle(
                          fontSize: 14,
                          color:    Colors.black87,
                          height:   1.5)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddReviewSheet() {
    double selectedRating    = 0;
    final  commentController = TextEditingController();
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20,
              MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize:       MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Laisser un avis',
                  style: TextStyle(
                      fontSize:   16,
                      fontWeight: FontWeight.w700,
                      color:      primaryDark)),
              const SizedBox(height: 12),
              Row(
                children: List.generate(5, (i) => GestureDetector(
                  onTap: () => setSheetState(
                      () => selectedRating = (i + 1).toDouble()),
                  child: Icon(
                    i < selectedRating ? Icons.star : Icons.star_border,
                    color: Colors.amber, size: 32,
                  ),
                )),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentController,
                maxLines:   3,
                decoration: InputDecoration(
                  hintText: 'Votre commentaire...',
                  border:   OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryRed,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: selectedRating == 0
                      ? null
                      : () {
                          Navigator.pop(context);
                          _submitReview(selectedRating,
                              commentController.text.trim());
                        },
                  child: const Text('Publier',
                      style: TextStyle(
                          color:      Colors.white,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewsList() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
            child: CircularProgressIndicator(color: primaryRed)),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(children: [
          Text(_error!, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          TextButton(
              onPressed: _loadReviews,
              child: const Text('Réessayer',
                  style: TextStyle(color: primaryRed))),
        ]),
      );
    }
    if (_reviews.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
            child: Text('Aucun avis pour le moment.',
                style: TextStyle(color: Colors.grey))),
      );
    }
    return Column(
        children: _reviews.map((r) => _buildReviewCard(r)).toList());
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final width     = MediaQuery.of(context).size.width;
    final isDesktop = width >= 900;

    return MainLayout(
      title: 'Détail produit',
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chevron_left,
                            color: primaryDark, size: 18),
                        SizedBox(width: 2),
                        Text('RETOUR',
                            style: TextStyle(
                                color: primaryDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildGallery(380)),
                        const SizedBox(width: 32),
                        Expanded(child: _buildProductInfo()),
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGallery(240),
                        const SizedBox(height: 20),
                        _buildProductInfo(),
                      ],
                    ),
                  const SizedBox(height: 32),
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                            width: 280,
                            child: _buildRatingDistribution()),
                        const SizedBox(width: 40),
                        Expanded(child: _buildReviewsList()),
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildRatingDistribution(),
                        const SizedBox(height: 20),
                        _buildReviewsList(),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Wishlist Button ───────────────────────────────────────────────────────────

class _WishlistButton extends StatefulWidget {
  final String productId;
  const _WishlistButton({required this.productId});

  @override
  State<_WishlistButton> createState() => _WishlistButtonState();
}

class _WishlistButtonState extends State<_WishlistButton> {
  static const Color primaryRed = Color(0xFFE30613);
  static const String _apiUrl   = 'https://api.boutique-fflda.fr/api/v1';

  bool _isFav   = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _checkWishlist();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> _checkWishlist() async {
    try {
      final token = await _getToken();
      if (token == null) return;
      final response = await http.get(
        Uri.parse('$_apiUrl/wishlist/${widget.productId}/check'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        setState(() => _isFav = response.body == 'true');
      }
    } catch (_) {}
  }

  Future<void> _toggleWishlist() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final token = await _getToken();
      if (token == null) {
        Get.snackbar('Connexion requise',
            'Connectez-vous pour ajouter aux favoris',
            snackPosition: SnackPosition.TOP,
            margin:        const EdgeInsets.all(16));
        return;
      }
      if (_isFav) {
        await http.delete(
          Uri.parse('$_apiUrl/wishlist/${widget.productId}'),
          headers: {
            'Content-Type':  'application/json',
            'Authorization': 'Bearer $token',
          },
        );
        setState(() => _isFav = false);
        Get.snackbar('Favoris', 'Retiré des favoris',
            snackPosition:   SnackPosition.TOP,
            backgroundColor: const Color(0xFF0D1B3E),
            colorText:       Colors.white,
            margin:          const EdgeInsets.all(16),
            duration:        const Duration(seconds: 2));
      } else {
        await http.post(
          Uri.parse('$_apiUrl/wishlist/${widget.productId}'),
          headers: {
            'Content-Type':  'application/json',
            'Authorization': 'Bearer $token',
          },
        );
        setState(() => _isFav = true);
        Get.snackbar('Favoris', 'Ajouté aux favoris',
            snackPosition:   SnackPosition.TOP,
            backgroundColor: primaryRed,
            colorText:       Colors.white,
            margin:          const EdgeInsets.all(16),
            duration:        const Duration(seconds: 2));
      }
    } catch (_) {
      Get.snackbar('Erreur', 'Impossible de modifier les favoris',
          snackPosition: SnackPosition.TOP,
          margin:        const EdgeInsets.all(16));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggleWishlist,
      child: Container(
        width: 50, height: 50,
        decoration: BoxDecoration(
          border: Border.all(
            color: _isFav ? primaryRed : const Color(0xFFE0E0E0),
          ),
          borderRadius: BorderRadius.circular(10),
          color: _isFav ? const Color(0xFFFCEBEB) : Colors.white,
        ),
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: primaryRed),
              )
            : Icon(
                _isFav ? Icons.favorite : Icons.favorite_border,
                color: primaryRed,
                size:  22,
              ),
      ),
    );
  }
}