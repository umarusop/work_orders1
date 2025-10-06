import 'package:flutter/material.dart';
//import 'package:go_router/go_router.dart';
import 'package:work_orders1/main.dart';
import 'package:work_orders1/models/work_order.dart';
import 'package:work_orders1/utils/utils.dart';

class WorkOrderDetailScreen extends StatefulWidget {
  final String workOrderId;

  const WorkOrderDetailScreen({super.key, required this.workOrderId});

  @override
  State<WorkOrderDetailScreen> createState() => _WorkOrderDetailScreenState();
}

class _WorkOrderDetailScreenState extends State<WorkOrderDetailScreen> {
  WorkOrder? _workOrder;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchWorkOrderDetails();
  }

  Future<void> _fetchWorkOrderDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data =
          await supabase
              .from('work_orders')
              .select(
                '*, from_department_id(name), to_department_id(name), assigned_to_id(full_name)',
              )
              .eq('id', widget.workOrderId)
              .single();

      setState(() {
        _workOrder = WorkOrder.fromJson(data);
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to fetch work order details: $e';
        showSnackBar(context, _errorMessage!, isError: true);
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 16)),
          const Divider(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_workOrder?.woNumber ?? 'Work Order Details')),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _workOrder == null
              ? const Center(child: Text('Work order not found.'))
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Overview',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    _buildDetailRow('WO Number', _workOrder!.woNumber),
                    _buildDetailRow('Description', _workOrder!.taskDescription),
                    _buildDetailRow(
                      'From Department',
                      _workOrder!.fromDepartmentName,
                    ),
                    _buildDetailRow(
                      'To Department',
                      _workOrder!.toDepartmentName,
                    ),
                    _buildDetailRow('Priority', _workOrder!.priority),
                    _buildDetailRow('Status', _workOrder!.status),
                    _buildDetailRow(
                      'Assigned To (PIC)',
                      _workOrder!.assignedToName ?? 'Unassigned',
                    ),
                    if (_workOrder!.dueDate != null)
                      _buildDetailRow(
                        'Due Date',
                        _workOrder!.dueDate!.toIso8601String().split('T')[0],
                      ),
                    _buildDetailRow(
                      'SLA (Days)',
                      _workOrder!.slaDays?.toString() ?? 'N/A',
                    ),
                    _buildDetailRow(
                      'Submitted Date',
                      _workOrder!.dateSubmitted.toIso8601String().split('T')[0],
                    ),

                    // TODO: Integrate Timeline and Comments UI here
                    const SizedBox(height: 30),
                    const Text(
                      'Actions',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    kVerticalSpace,
                    ElevatedButton.icon(
                      onPressed: () {
                        showSnackBar(context, 'Change Status WIP');
                      },
                      icon: const Icon(Icons.sync),
                      label: const Text('Change Status'),
                    ),
                    kVerticalSpace,
                    ElevatedButton.icon(
                      onPressed: () {
                        showSnackBar(context, 'Propose SLA Change WIP');
                      },
                      icon: const Icon(Icons.timer),
                      label: const Text('Propose SLA Change'),
                    ),
                  ],
                ),
              ),
    );
  }
}
