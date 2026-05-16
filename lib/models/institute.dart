class Institute {
  final String name;
  final String url;

  Institute({
    required this.name,
    required this.url,
  });

  factory Institute.fromJson(Map<String, dynamic> json) {
    return Institute(
      name: json['name'] ?? '',
      url: json['url'] ?? '',
    );
  }
}