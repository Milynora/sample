// Model: data only. Matches stations/{stationId}/products/{productId}.

class Product {
  final String id;
  final String name;
  final double price;
  final bool isAvailable;
  final String imageUrl; // optional photo (Cloudinary link)
  final String category; // optional, set by the owner (e.g. Refill)

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.isAvailable,
    this.imageUrl = '',
    this.category = '',
  });

  factory Product.fromMap(String id, Map<String, dynamic> map) {
    return Product(
      id: id,
      name: (map['name'] ?? '') as String,
      price: ((map['price'] ?? 0) as num).toDouble(),
      // Old documents may lack this field: treat missing as available
      isAvailable: (map['isAvailable'] ?? true) as bool,
      imageUrl: (map['imageUrl'] ?? '') as String,
      category: (map['category'] ?? '') as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'isAvailable': isAvailable,
      'imageUrl': imageUrl,
      'category': category,
    };
  }
}
