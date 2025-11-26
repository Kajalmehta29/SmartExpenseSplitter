class Group {
  final int id;
  final String name;
  final String inviteCode; // <--- NEW

  Group({required this.id, required this.name, required this.inviteCode});

  factory Group.fromJson(Map<String, dynamic> json) {
    return Group(
      id: json['id'],
      name: json['name'],
      // Handle case where old groups might have null code
      inviteCode: json['inviteCode'] ?? 'UNKNOWN', 
    );
  }
}