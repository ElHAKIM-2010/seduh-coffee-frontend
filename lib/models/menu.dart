class MenuItem {
  final int id;
  final String name;
  final String? description;
  final double price;
  final String? imageUrl;
  final String category;
  final bool isAvailable;
  final DateTime? createdAt;

  const MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.isAvailable,
    required this.createdAt,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    final rawImage = json['image_url']?.toString().trim();
    final rawDescription = json['description']?.toString().trim();
    final rawCreatedAt = json['created_at']?.toString();

    return MenuItem(
      id: int.parse(json['id'].toString()),
      name: json['name'].toString(),
      description: rawDescription == null || rawDescription.isEmpty
          ? null
          : rawDescription,
      price: double.parse(json['price'].toString()),
      imageUrl: rawImage == null || rawImage.isEmpty ? null : rawImage,
      category: json['category']?.toString() ?? 'Lainnya',
      isAvailable:
          json['is_available'] == true ||
          json['is_available'] == 1 ||
          json['is_available'] == '1' ||
          json['is_available'] == 'true',
      createdAt: rawCreatedAt == null ? null : DateTime.tryParse(rawCreatedAt),
    );
  }
}
