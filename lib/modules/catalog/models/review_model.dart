class ReviewModel {
  final String id;
  final String userName;
  final double rating; // de 1 à 5
  final String comment;
  final DateTime date;

  ReviewModel({
    required this.id,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.date,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) => ReviewModel(
        id: json['id'].toString(),
        userName: json['userName'] ?? 'Anonyme',
        rating: double.parse(json['rating'].toString()),
        comment: json['comment'] ?? '',
        date: DateTime.parse(json['date']),
      );

  Map<String, dynamic> toJson() => {
        'rating': rating,
        'comment': comment,
      };
}