// في models/workerappadmin_item.dart
class WarehouseItem {
  final String id;
  final String name;
  final String description;
  final int quantity;
  final String category;

  WarehouseItem({
    required this.id,
    required this.name,
    required this.description,
    required this.quantity,
    required this.category,
  });

  // أضف هذه الدوال
  factory WarehouseItem.fromJson(Map<String, dynamic> json) {
    return WarehouseItem(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      quantity: json['quantity'] ?? 0,
      category: json['category'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'quantity': quantity,
      'category': category,
    };
  }

  WarehouseItem copyWith({
    String? id,
    String? name,
    String? description,
    int? quantity,
    String? category,
  }) {
    return WarehouseItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
    );
  }
}