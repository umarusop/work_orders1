import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:work_orders1/main.dart';
import 'package:work_orders1/models/department.dart';
import 'package:work_orders1/models/profile.dart';
import 'package:work_orders1/utils/utils.dart'; // Assuming this holds showSnackBar and kVerticalSpace

class CreateWorkOrderScreen extends StatefulWidget {
  const CreateWorkOrderScreen({super.key});

  @override
  State<CreateWorkOrderScreen> createState() => _CreateWorkOrderScreenState();
}

class _CreateWorkOrderScreenState extends State<CreateWorkOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isSubmitting = false;

  // Configuration Data
  List<Department> _departments = [];
  List<Profile> _users = [];
  Profile? _currentProfile;

  // Form selections
  Department? _selectedToDept;
  Profile? _selectedAssignee;
  String _taskDescription = '';
  String _priority = 'Medium';
  int? _slaDays;

  @override
  void initState() {
    super.initState();
    _fetchInitialData();
  }

  // --- Data Fetching ---
  Future<void> _fetchInitialData() async {
    // ... (Data fetching logic is correct and remains unchanged) ...
    try {
      // 1. Fetch Current User Profile to determine `from_department`
      final userId = supabase.auth.currentUser!.id;

      // *** START FIX: Replacing .single() with safe .select() ***
      final List<Map<String, dynamic>> profileDataList = await supabase
          .from('profiles')
          .select()
          .eq('id', userId);

      if (profileDataList.isNotEmpty) {
        // Profile found
        _currentProfile = Profile.fromJson(profileDataList.first);
      } else {
        // No profile found (This prevents PGRST116 crash)
        _currentProfile = null;
        throw Exception(
          "Logged-in user profile not found. Check database RLS or profile insertion.",
        );
      }
      // *** END FIX ***

      // 2. Fetch Departments
      final deptData = await supabase
          .from('departments')
          .select()
          .eq('active', true);
      _departments = deptData.map((json) => Department.fromJson(json)).toList();

      // 3. Fetch Users (Assignees/PICs)
      final userData = await supabase.from('profiles').select();
      _users = userData.map((json) => Profile.fromJson(json)).toList();
    } catch (e) {
      if (mounted) {
        _currentProfile = null;
        // NOTE: If fetching the SINGLE profile fails (e.g., user exists but no profile row),
        // the app might crash here if _currentProfile remains null when accessed later.
        // We ensure _currentProfile is checked.
        showSnackBar(
          context,
          'Error fetching configuration data. Ensure your RLS policies allow SELECT on profiles/departments: $e',
          isError: true,
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // --- Business Logic Helpers ---

  // ... (_generateWoNumber and _calculateDueDate remain unchanged) ...

  // Important: This function handles the atomic increment of the WO number.
  Future<String> _generateWoNumber(String deptCode) async {
    final today = DateFormat('ddMMYYYY').format(DateTime.now());
    final dateKey = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // We attempt to atomically increment the counter.
    final dynamic rawResult = await supabase.rpc(
      'get_next_wo_sequence',
      params: {'p_dept_code': deptCode, 'p_date': dateKey},
    );

    int nextNo;

    // We implement a robust check because Supabase returns can be inconsistent:
    if (rawResult is int) {
      // Case A: Supabase returned the primitive type directly (likely what happened)
      nextNo = rawResult;
    } else if (rawResult is List &&
        rawResult.isNotEmpty &&
        rawResult[0] is int) {
      // Case B: Supabase wrapped the result in a List, and we extract it.
      nextNo = rawResult[0] as int;
    } else {
      // Fallback for unexpected results, preventing a crash.
      throw Exception(
        "Failed to parse WO sequence number from database: Returned type was ${rawResult.runtimeType}",
      );
    }
    // *** END FIX ***

    final runningNo = nextNo.toString().padLeft(3, '0');
    return '$deptCode-$today-$runningNo';
  }

  DateTime _calculateDueDate(int slaDays) {
    return DateTime.now().add(Duration(days: slaDays));
  }

  // --- Submission Handler ---
  Future<void> _submitWorkOrder() async {
    if (!_formKey.currentState!.validate() ||
        _selectedToDept == null ||
        _currentProfile == null) {
      showSnackBar(
        context,
        'Please complete all required fields and ensure user profile loaded.',
        isError: true,
      );
      return;
    }
    _formKey.currentState!.save();

    // --- 1. SAFELY DETERMINE CURRENT DEPT ---
    final currentDeptId = _currentProfile!.departmentId;

    if (currentDeptId == null) {
      showSnackBar(
        context,
        'User is not assigned to a department.',
        isError: true,
      );
      return;
    }

    final List<Department> currentDepartmentList =
        _departments.where((d) => d.id == currentDeptId).toList();

    if (currentDepartmentList.isEmpty) {
      if (mounted) {
        showSnackBar(
          context,
          'User\'s department configuration missing. Cannot submit WO.',
          isError: true,
        );
        setState(() => _isSubmitting = false);
      }
      return;
    }
    final Department currentDept = currentDepartmentList.first;
    // --- END SAFE ACCESS ---

    // HOD Rule Check (Section 5): HODs must assign a PIC
    final isHOD = _currentProfile!.role == 'HOD';
    if (isHOD && _selectedAssignee == null) {
      showSnackBar(
        context,
        'As an HOD, you must assign a PIC at creation (Triage flow).',
        isError: true,
      );
      return;
    }

    // Assignment Rule Check (Section 5): PIC must belong to the receiving department
    if (_selectedAssignee != null &&
        _selectedAssignee!.departmentId != _selectedToDept!.id) {
      showSnackBar(
        context,
        'Assigned PIC must belong to the receiving department.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    String woNumber;
    try {
      // 2. Generate the WO number
      woNumber = await _generateWoNumber(currentDept.code);
    } catch (e) {
      if (mounted)
        showSnackBar(
          context,
          'Failed to generate WO number (Database sequence error, ensure RPC is deployed): $e',
          isError: true,
        );
      setState(() => _isSubmitting = false);
      return;
    }

    // 3. Calculate Due Date & Determine Status
    final DateTime? dueDate =
        _slaDays != null ? _calculateDueDate(_slaDays!) : null;
    String initialStatus =
        (_selectedAssignee != null) ? 'Triage' : 'Submitted'; // Section 5 Rules

    try {
      final workOrderData = {
        'wo_number': woNumber,
        'from_department_id': currentDept.id,
        'to_department_id': _selectedToDept!.id,
        'task_description': _taskDescription,
        'priority': _priority,
        'sla_days': _slaDays,
        'due_at':
            dueDate?.toIso8601String().split('T')[0], // Supabase date format
        'status': initialStatus,
        'assigned_to_id': _selectedAssignee?.id,
        'date_submitted': DateTime.now().toIso8601String(),
        // project_id, monitoring_officer_id omitted
      };

      await supabase.from('work_orders').insert(workOrderData);

      if (mounted) {
        showSnackBar(
          context,
          'Work Order $woNumber created successfully!',
          isError: false,
        );
        // Use standard Flutter navigation to return to the previous screen (HomePage)
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted)
        showSnackBar(
          context,
          'Submission failed (Data insert error, check RLS on work_orders): $e',
          isError: true,
        );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create Work Order')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Crucial Check: If the profile failed to load or has no department, stop rendering
    if (_currentProfile == null || _currentProfile!.departmentId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create Work Order')),
        body: Center(
          child: Text(
            'Error: User profile or department data is missing. Please contact Admin.',
          ),
        ),
      );
    }

    // --- SAFELY DETERMINE REQUESTER DEPT NAME ---
    final List<Department> currentDepartment =
        _departments
            .where((d) => d.id == _currentProfile!.departmentId)
            .toList();

    final String requesterDeptNameDisplay =
        currentDepartment.isNotEmpty
            ? currentDepartment.first.name
            : 'Unknown/Missing Department';
    // --- END SAFE ACCESS ---

    // Filter users based on selected department for PIC (Section 5 rule implementation)
    final filteredAssignees =
        _selectedToDept == null
            ? _users
            : _users
                .where((user) => user.departmentId == _selectedToDept!.id)
                .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Create Work Order')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: kFormPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Requesting Dept: ${_currentProfile?.fullName ?? 'System User'} ($requesterDeptNameDisplay)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              kVerticalSpace,

              // 1. To Department
              DropdownButtonFormField<Department>(
                decoration: const InputDecoration(labelText: 'To Department *'),
                value: _selectedToDept,
                items:
                    _departments.map((dept) {
                      return DropdownMenuItem(
                        value: dept,
                        child: Text(dept.name),
                      );
                    }).toList(),
                onChanged: (dept) {
                  setState(() {
                    _selectedToDept = dept;
                    // Reset assignee if department changes
                    _selectedAssignee = null;
                  });
                },
                validator: (value) => value == null ? 'Required' : null,
              ),
              kVerticalSpace,

              // 2. Task Description
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Task Description *',
                  border: OutlineInputBorder(),
                ),
                maxLines: 4,
                onSaved: (value) => _taskDescription = value!,
                validator: (value) => value!.isEmpty ? 'Required' : null,
              ),
              kVerticalSpace,

              // 3. Priority (Simplified to Radio Buttons)
              const Text(
                'Priority *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Row(
                children:
                    ['Low', 'Medium', 'High']
                        .map(
                          (p) => Expanded(
                            child: RadioListTile<String>(
                              title: Text(p),
                              value: p,
                              groupValue: _priority,
                              onChanged: (val) {
                                setState(() {
                                  _priority = val!;
                                });
                              },
                            ),
                          ),
                        )
                        .toList(),
              ),
              kVerticalSpace,

              // 4. SLA Days
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'SLA Days (Business Days)',
                  hintText: 'e.g., 5',
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  _slaDays = int.tryParse(value ?? '');
                },
                onSaved: (value) {
                  _slaDays = int.tryParse(value ?? '');
                },
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    final days = int.tryParse(value);
                    if (days == null || days <= 0) {
                      return 'Must be a positive number.';
                    }
                  }
                  return null;
                },
              ),
              kVerticalSpace,

              // 5. Assigned To (PIC) - Filtered by receiving department
              DropdownButtonFormField<Profile>(
                decoration: InputDecoration(
                  labelText:
                      'Assigned To (PIC) ${_currentProfile?.role == 'HOD' ? '*' : '(Optional)'}',
                  helperText: 'Filtered by selected receiving department.',
                ),
                value: _selectedAssignee,
                items: [
                  const DropdownMenuItem<Profile>(
                    value: null,
                    child: Text('Unassigned'),
                  ),
                  ...filteredAssignees.map((user) {
                    return DropdownMenuItem(
                      value: user,
                      child: Text(
                        user.fullName ?? 'User ${user.id.substring(0, 4)}',
                      ),
                    );
                  }).toList(),
                ],
                onChanged: (user) {
                  setState(() {
                    _selectedAssignee = user;
                  });
                },
              ),
              kVerticalSpace,

              _isSubmitting
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                    onPressed: _submitWorkOrder,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: const Text(
                      'Submit Work Order',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
