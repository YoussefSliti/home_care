class ServiceProvider {
  final String id;
  final String name;
  final String description;
  final double rating;
  final int completedJobs;
  final double hourlyRate;
  final double fixedRate;
  final String imageUrl;
  final List<String> categories;

  ServiceProvider({
    required this.id,
    required this.name,
    required this.description,
    required this.rating,
    required this.completedJobs,
    required this.hourlyRate,
    required this.fixedRate,
    required this.imageUrl,
    required this.categories,
  });

  factory ServiceProvider.fromJson(Map<String, dynamic> json) {
    return ServiceProvider(
      id: json['id']?.toString() ?? '',
      name: json['full_name'] ?? 'Prestataire',
      description: json['description'] ?? 'Service professionnel',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.5,
      completedJobs: json['completed_jobs'] ?? 0,
      hourlyRate: (json['hourly_rate'] as num?)?.toDouble() ?? 0.0,
      fixedRate: (json['fixed_rate'] as num?)?.toDouble() ?? 0.0,
      imageUrl: json['avatar_url'] ?? '',
      categories: List<String>.from(json['service_categories'] ?? []),
    );
  }
}