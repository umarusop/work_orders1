class Department {
  final String id;
  final String code;
  final String name;

  Department({required this.id, required this.code, required this.name});

  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(id: json['id'], code: json['code'], name: json['name']);
  }
}
