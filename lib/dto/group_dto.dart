class GroupDto {
  final String name;
  final String url;

  GroupDto({
    required this.name,
    required this.url,
  });

  factory GroupDto.fromJson(Map<String, dynamic> json) {
    return GroupDto(
      name: json['name'],
      url: json['url'],
    );
  }
}