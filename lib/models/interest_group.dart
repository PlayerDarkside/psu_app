class InterestGroup {
  final int id;
  final String name;
  final String description;
  final int membersCount;
  final String socialLink;
  final String linkUrl;
  final String avatarUrl;

  const InterestGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.membersCount,
    required this.socialLink,
    required this.linkUrl,
    required this.avatarUrl,
  });

  factory InterestGroup.fromJson(Map<String, dynamic> json) {
    final linkUrl = json['linkUrl']?.toString() ?? '';
    final rawName = json['name']?.toString() ?? '';
    final rawAvatarUrl = json['avatarUrl']?.toString() ?? '';

    return InterestGroup(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: _isVkServiceName(rawName) ? _nameFromLink(linkUrl) : rawName,
      description: json['description']?.toString() ?? '',
      membersCount: json['membersCount'] is int
          ? json['membersCount'] as int
          : int.tryParse(
                  json['membersCount']?.toString() ??
                      json['members']?.toString() ??
                      '',
                ) ??
                0,
      socialLink: json['socialLink']?.toString() ?? '',
      linkUrl: linkUrl,
      avatarUrl: _isBrowserStubAvatar(rawAvatarUrl) ? '' : rawAvatarUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'membersCount': membersCount,
      'socialLink': socialLink,
      'linkUrl': linkUrl,
      'avatarUrl': avatarUrl,
    };
  }

  static bool _isVkServiceName(String value) {
    final name = value.trim().toLowerCase();
    return name == 'вконтакте' ||
        name == 'vk' ||
        name == 'ваш браузер устарел' ||
        name == 'your browser is outdated' ||
        name == 'browser outdated';
  }

  static bool _isBrowserStubAvatar(String value) {
    final avatarUrl = value.trim().toLowerCase();
    return avatarUrl.contains('opera') ||
        avatarUrl.contains('browser') ||
        avatarUrl.contains('unsupported') ||
        avatarUrl.contains('badbrowser');
  }

  static String _nameFromLink(String linkUrl) {
    final uri = Uri.tryParse(
      linkUrl.startsWith(RegExp(r'https?://')) ? linkUrl : 'https://$linkUrl',
    );
    final path = uri?.path.replaceFirst(RegExp(r'^/+'), '').trim() ?? '';
    return path.isEmpty ? 'Группа ВК' : path;
  }
}
