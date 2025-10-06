// lib/models/work_order.dart

class WorkOrder {
  final String id;
  final String woNumber;
  final String fromDepartmentId;
  final String fromDepartmentName; // For joined data
  final String toDepartmentId;
  final String toDepartmentName; // For joined data
  final String? projectId;
  final String taskDescription;
  final String priority;
  final int? slaDays;
  final DateTime? dueDate;
  final String status;
  final DateTime dateSubmitted;
  final DateTime? dateClosed;
  final String? assignedToId;
  final String? assignedToName; // For joined data
  final String? monitoringOfficerId;
  final DateTime? pausedAt;
  final DateTime? resumeAt;
  final String? remarks;
  final DateTime createdAt;

  WorkOrder({
    required this.id,
    required this.woNumber,
    required this.fromDepartmentId,
    this.fromDepartmentName = 'N/A', // Default value
    required this.toDepartmentId,
    this.toDepartmentName = 'N/A', // Default value
    this.projectId,
    required this.taskDescription,
    required this.priority,
    this.slaDays,
    this.dueDate,
    required this.status,
    required this.dateSubmitted,
    this.dateClosed,
    this.assignedToId,
    this.assignedToName = 'N/A', // Default value
    this.monitoringOfficerId,
    this.pausedAt,
    this.resumeAt,
    this.remarks,
    required this.createdAt,
  });

  factory WorkOrder.fromJson(Map<String, dynamic> json) {
    // Handle nested department/profile data from joins
    final fromDept = json['from_department_id'];
    final toDept = json['to_department_id'];
    final assignedTo = json['assigned_to_id'];

    // Helper functions for safe string/map handling
    String safeString(dynamic value, [String fallback = 'N/A']) {
      return (value as String?) ?? fallback;
    }

    // Helper to safely extract joined IDs (handles null FK and nested maps)
    String safeExtractJoinedId(dynamic data) {
      if (data == null) return ''; // Treat null FK as empty ID string
      return data is String ? data : (data as Map)['id'] as String? ?? '';
    }

    // Helper to safely extract assignedTo ID (can be nullable string)
    String? safeExtractAssigneeId(dynamic data) {
      if (data == null) return null;
      return data is String ? data : (data as Map)['id'] as String?;
    }

    return WorkOrder(
      // --- Required Strings (Must use ?? 'Fallback') ---
      id: safeString(json['id'], 'UUID_MISSING'),
      woNumber: safeString(json['wo_number'], 'WO-MISSING'),
      taskDescription: safeString(json['task_description'], 'No Description'),
      priority: safeString(json['priority'], 'Medium'),
      status: safeString(json['status'], 'Unknown'),

      // --- FK and Joined Data Extraction ---
      fromDepartmentId: safeExtractJoinedId(fromDept),
      fromDepartmentName:
          fromDept is Map ? safeString(fromDept['name'], 'N/A') : 'N/A',
      toDepartmentId: safeExtractJoinedId(toDept),
      toDepartmentName:
          toDept is Map ? safeString(toDept['name'], 'N/A') : 'N/A',

      assignedToId: safeExtractAssigneeId(assignedTo),
      assignedToName:
          assignedTo is Map
              ? safeString(assignedTo['full_name'], 'Unassigned')
              : 'N/A',

      // --- Nullable Simple Fields ---
      projectId: json['project_id'] as String?,
      slaDays: json['sla_days'] as int?,
      monitoringOfficerId: json['monitoring_officer_id'] as String?,
      remarks: json['remarks'] as String?,

      // --- Required Dates (Requires existence check if optional in DB) ---
      dateSubmitted: DateTime.parse(
        safeString(json['date_submitted'], DateTime.now().toIso8601String()),
      ),

      // --- Nullable Dates ---
      dueDate:
          json['due_at'] != null && json['due_at'] is String
              ? DateTime.parse(json['due_at'])
              : null,
      dateClosed:
          json['date_closed'] != null && json['date_closed'] is String
              ? DateTime.parse(json['date_closed'])
              : null,
      pausedAt:
          json['paused_at'] != null && json['paused_at'] is String
              ? DateTime.parse(json['paused_at'])
              : null,
      resumeAt:
          json['resume_at'] != null && json['resume_at'] is String
              ? DateTime.parse(json['resume_at'])
              : null,
      createdAt: DateTime.parse(
        safeString(json['created_at'], DateTime.now().toIso8601String()),
      ),
    );
  }

  // To convert WorkOrder object back to JSON for insertion/update
  // No changes needed here, as it only handles serialization.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'wo_number': woNumber,
      'from_department_id': fromDepartmentId,
      'to_department_id': toDepartmentId,
      'project_id': projectId,
      'task_description': taskDescription,
      'priority': priority,
      'sla_days': slaDays,
      'due_at': dueDate?.toIso8601String().split('T')[0], // Date only
      'status': status,
      'date_submitted': dateSubmitted.toIso8601String(),
      'date_closed': dateClosed?.toIso8601String(),
      'assigned_to_id': assignedToId,
      'monitoring_officer_id': monitoringOfficerId,
      'paused_at': pausedAt?.toIso8601String(),
      'resume_at': resumeAt?.toIso8601String(),
      'remarks': remarks,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
