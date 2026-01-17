class ServiceCategory {
  final String id;
  final String name;
  final String icon;
  final String color;

  ServiceCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  factory ServiceCategory.fromJson(Map<String, dynamic> json) {
    return ServiceCategory(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      icon: json['icon'] ?? '🔧',
      color: json['color'] ?? '#0066CC',
    );
  }
}