import 'package:psu_app/dto/group_dto.dart';

class GroupSection {
  final String title;
  final List<GroupDto> groups;

  GroupSection({
    required this.title,
    required this.groups,
  });

  factory GroupSection.fromJson(Map<String, dynamic> json) {
    return GroupSection(
      title: json['title'],
      groups: (json['groups'] as List)
          .map((e) => GroupDto.fromJson(e))
          .toList(),
    );
  }
}

class GroupItem {
  final String name;
  final String url;

  GroupItem({
    required this.name,
    required this.url,
  });

  factory GroupItem.fromJson(Map<String, dynamic> json) {
    return GroupItem(
      name: json['name'] ?? '',
      url: json['url'] ?? '',
    );
  }
}