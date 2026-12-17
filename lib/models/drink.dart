class Drink {
  const Drink({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.pricePaise,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final int pricePaise;
  final String? imageUrl;

  double get price => pricePaise / 100;

  factory Drink.fromJson(Map<String, dynamic> json) {
    return Drink(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      category: json['category'],
      pricePaise: json['price_paise'],
      imageUrl: json['image_url'],
    );
  }
}
