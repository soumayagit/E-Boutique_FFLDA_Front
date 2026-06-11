import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/review_model.dart'; // <-- adapte le chemin selon ton arborescence
import 'zoomable_image.dart'; // <-- adapte le chemin selon ton arborescence

const String kApiBaseUrl = 'http://localhost:3000/api/v1';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({Key? key, required this.product}) : super(key: key);

  /// Doit exposer: id (String), name (String), price (double), imageUrl (String?)
  final dynamic product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const Color primaryDark = Color(0xFF0D1B3E);
  static const Color primaryRed = Color(0xFFE30613);
  static const Color amber = Color(0xFFBA7517);

  List<ReviewModel> _reviews = [];
  double _averageRating = 0;
  int _reviewCount = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> _loadReviews() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final productId = widget.product.id;

      final reviewsResponse = await http.get(
        Uri.parse('$kApiBaseUrl/products/$productId/reviews'),
      );
      final statsResponse = await http.get(
        Uri.parse('$kApiBaseUrl/products/$productId/reviews/stats'),
      );

      if (reviewsResponse.statusCode == 200 &&
          statsResponse.statusCode == 200) {
        final List<dynamic> reviewsJson = jsonDecode(reviewsResponse.body);
        final Map<String, dynamic> statsJson =
            jsonDecode(statsResponse.body);

        setState(() {
          _reviews =
              reviewsJson.map((json) => ReviewModel.fromJson(json)).toList();
          _averageRating =
              double.tryParse(statsJson['averageRating'].toString()) ?? 0;
          _reviewCount = statsJson['reviewCount'] ?? 0;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Impossible de charger les avis.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Erreur de connexion au serveur.';
        _isLoading = false;
      });
    }
  }

  Future<void> _submitReview(double rating, String comment) async {
    final token = await _getToken();
    if (token == null) {
      Get.snackbar('Connexion requise',
          'Vous devez être connecté pour laisser un avis.');
      return;
    }

    final productId = widget.product.id;

    try {
      final response = await http.post(
        Uri.parse('$kApiBaseUrl/products/$productId/reviews'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'rating': rating, 'comment': comment}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        await _loadReviews();
      } else {
        Get.snackbar('Erreur', 'Impossible de publier l\'avis.');
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion au serveur.');
    }
  }

  // Calcule le nombre d'avis par note (1 à 5) pour les barres de distribution
  Map<int, int> get _ratingDistribution {
    final dist = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    for (final review in _reviews) {
      final rounded = review.rating.round().clamp(1, 5);
      dist[rounded] = (dist[rounded] ?? 0) + 1;
    }
    return dist;
  }

  void _showAddReviewSheet() {
    double selectedRating = 0;
    final commentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Laisser un avis',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: primaryDark),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(5, (i) {
                      final filled = i < selectedRating;
                      return GestureDetector(
                        onTap: () =>
                            setSheetState(() => selectedRating = i + 1),
                        child: Icon(
                          filled ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Votre commentaire...',
                      border: OutlineInputBorder(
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
                              _submitReview(
                                selectedRating,
                                commentController.text.trim(),
                              );
                            },
                      child: const Text(
                        'Publier',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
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
            child: Text(
              'Détail produit',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStars(double rating, {double size = 18, Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        IconData icon;
        if (rating >= i + 1) {
          icon = Icons.star;
        } else if (rating > i) {
          icon = Icons.star_half;
        } else {
          icon = Icons.star_border;
        }
        return Icon(icon, color: color ?? amber, size: size);
      }),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date).inDays;
    if (diff == 0) return "Aujourd'hui";
    if (diff == 1) return 'Hier';
    if (diff < 30) return 'Il y a $diff j';
    return '${date.day}/${date.month}/${date.year}';
  }

  // ── Galerie image + miniatures ──
  Widget _buildGallery(double height) {
    final imageUrl = widget.product.imageUrl as String?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: imageUrl != null
              ? ZoomableImage(imageUrl: imageUrl, height: height)
              : Container(
                  height: height,
                  width: double.infinity,
                  color: const Color(0xFFEEF1F8),
                  child: const Center(
                    child: Icon(Icons.inventory_2_outlined,
                        color: primaryDark, size: 64),
                  ),
                ),
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(4, (i) {
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: i < 3 ? 8 : 0),
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFFEEF1F8),
                  border: i == 0
                      ? Border.all(color: const Color(0xFF185FA5), width: 2)
                      : Border.all(color: const Color(0xFFF0F0F0)),
                ),
                child: i == 0 && imageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network(imageUrl, fit: BoxFit.cover),
                      )
                    : Icon(Icons.photo_outlined,
                        color: Colors.grey[400], size: 22),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ── Infos produit (titre, note, prix, boutons, livraison) ──
  Widget _buildProductInfo() {
    final product = widget.product;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.name,
          style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w700, color: primaryDark),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildStars(_averageRating, size: 17),
            const SizedBox(width: 8),
            Text(
              _averageRating.toStringAsFixed(1),
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(width: 6),
            const Text('·', style: TextStyle(color: Colors.grey)),
            const SizedBox(width: 6),
            Text(
              '$_reviewCount avis',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF185FA5),
                decoration: TextDecoration.underline,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          '${product.price.toStringAsFixed(2)} €',
          style: const TextStyle(
              fontSize: 28, fontWeight: FontWeight.w800, color: primaryRed),
        ),
        const SizedBox(height: 6),
        Row(
          children: const [
            Icon(Icons.check_circle_outline,
                color: Color(0xFF3B6D11), size: 16),
            SizedBox(width: 4),
            Text('En stock',
                style: TextStyle(fontSize: 13, color: Color(0xFF3B6D11))),
          ],
        ),
        const SizedBox(height: 24),
        if (product.description != null &&
            (product.description as String).isNotEmpty) ...[
          Text(
            product.description,
            style: const TextStyle(
                fontSize: 14, color: Colors.black87, height: 1.6),
          ),
          const SizedBox(height: 24),
        ],
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {},
                icon: const Icon(Icons.add_shopping_cart,
                    color: Colors.white, size: 18),
                label: const Text(
                  'Ajouter au panier',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE0E0E0)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.favorite_border,
                  color: primaryRed, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 16),
        Row(
          children: const [
            Icon(Icons.local_shipping_outlined,
                color: Colors.grey, size: 18),
            SizedBox(width: 8),
            Text('Livraison 2-4 jours',
                style: TextStyle(fontSize: 13, color: Colors.grey)),
            SizedBox(width: 24),
            Icon(Icons.replay_outlined, color: Colors.grey, size: 18),
            SizedBox(width: 8),
            Text('Retours sous 14 jours',
                style: TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        ),
      ],
    );
  }

  // ── Distribution des notes (barres 5★ → 1★) ──
  Widget _buildRatingDistribution() {
    final dist = _ratingDistribution;
    final total = _reviewCount > 0 ? _reviewCount : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Avis clients',
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w700, color: primaryDark),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              _averageRating.toStringAsFixed(1),
              style: const TextStyle(
                  fontSize: 40, fontWeight: FontWeight.w700, color: amber),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStars(_averageRating, size: 17),
                const SizedBox(height: 4),
                Text(
                  'Basé sur $_reviewCount avis',
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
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
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: (dist[star] ?? 0) / total,
                      minHeight: 5,
                      backgroundColor: const Color(0xFFF0F2F5),
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Color(0xFFFAC775)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 30,
                  child: Text(
                    '${(((dist[star] ?? 0) / total) * 100).round()}%',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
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
              side: const BorderSide(color: Color(0xFFE0E0E0)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.rate_review_outlined,
                color: Color(0xFF185FA5), size: 18),
            label: const Text(
              'Donner mon avis',
              style: TextStyle(color: Color(0xFF185FA5), fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }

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
      key: ValueKey(review.id),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFE6F1FB),
            child: Text(
              initials,
              style: const TextStyle(
                  color: Color(0xFF185FA5),
                  fontSize: 13,
                  fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      review.userName,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: primaryDark),
                    ),
                    Text(
                      _formatDate(review.date),
                      style:
                          const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _buildStars(review.rating, size: 14),
                if (review.comment.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    review.comment,
                    style: const TextStyle(
                        fontSize: 14, color: Colors.black87, height: 1.5),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsList() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(color: primaryRed)),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Text(_error!, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loadReviews,
              child:
                  const Text('Réessayer', style: TextStyle(color: primaryRed)),
            ),
          ],
        ),
      );
    }

    if (_reviews.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('Aucun avis pour le moment.',
              style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return Column(
      children: _reviews.map((r) => _buildReviewCard(r)).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Galerie + infos produit ──
                          if (isDesktop)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildGallery(380),
                                ),
                                const SizedBox(width: 32),
                                Expanded(
                                  child: _buildProductInfo(),
                                ),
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

                          // ── Section avis ──
                          if (isDesktop)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 280,
                                  child: _buildRatingDistribution(),
                                ),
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
            ),
          ],
        ),
      ),
    );
  }
}