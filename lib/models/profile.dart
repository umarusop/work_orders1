class Profile {
  final String id;
  final String? fullName;
  final String role;
  final String? departmentId;

  Profile({
    required this.id,
    this.fullName,
    required this.role,
    this.departmentId,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'],
      // Supabase's auth user email is often used initially if full_name is null
      fullName: json['full_name'],
      role: json['role'] ?? 'Staff',
      departmentId: json['department_id'],
    );
  }
}
