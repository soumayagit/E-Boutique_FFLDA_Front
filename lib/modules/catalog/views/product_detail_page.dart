import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/review_model.dart'; // <-- adapte le chemin selon ton arborescence

// Adapte cette URL à celle de ton backend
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

  // Récupère le token JWT stocké après connexion (clé utilisée dans AuthController).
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
        await _loadReviews(); // recharge la liste + stats
      } else {
        Get.snackbar('Erreur', 'Impossible de publier l\'avis.');
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur de connexion au serveur.');
    }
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
          GestureDetector(
            onTap: () {},
            child: const Icon(Icons.favorite_outline,
                color: Colors.white, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildStars(double rating, {double size = 18}) {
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
        return Icon(icon, color: Colors.amber, size: size);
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

  Widget _buildReviewCard(ReviewModel review) {
    return Container(
      key: ValueKey(review.id),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                review.userName,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: primaryDark),
              ),
              Text(
                _formatDate(review.date),
                style: const TextStyle(fontSize: 11, color: Colors.grey),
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
                  fontSize: 13, color: Colors.black87, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReviewsSection() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(color: primaryRed),
        ),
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
              child: const Text('Réessayer',
                  style: TextStyle(color: primaryRed)),
            ),
          ],
        ),
      );
    }

    if (_reviews.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Aucun avis pour le moment.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Column(
      children: _reviews.map((review) => _buildReviewCard(review)).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 220,
                      color: const Color(0xFFEEF1F8),
                      child: product.imageUrl != null
                          ? Image.network(
                              product.imageUrl!,
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(Icons.inventory_2_outlined,
                                    color: primaryDark, size: 64),
                              ),
                            )
                          : const Center(
                              child: Icon(Icons.inventory_2_outlined,
                                  color: primaryDark, size: 64),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: primaryDark),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _buildStars(_averageRating, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                '${_averageRating.toStringAsFixed(1)} ($_reviewCount avis)',
                                style: const TextStyle(
                                    fontSize: 13, color: Colors.grey),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            '${product.price.toStringAsFixed(2)} €',
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: primaryRed),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryDark,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () {},
                              icon: const Icon(Icons.add_shopping_cart,
                                  color: Colors.white, size: 18),
                              label: const Text(
                                'Ajouter au panier',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          const Divider(),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Avis clients',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: primaryDark),
                              ),
                              TextButton.icon(
                                onPressed: _showAddReviewSheet,
                                icon: const Icon(Icons.rate_review_outlined,
                                    color: primaryRed, size: 18),
                                label: const Text(
                                  'Laisser un avis',
                                  style: TextStyle(
                                      color: primaryRed,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _buildReviewsSection(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}