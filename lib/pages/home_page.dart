import 'package:flutter/material.dart';
import 'package:work_orders1/auth/auth_service.dart';
import 'package:work_orders1/main.dart'; // Accessing global supabase client
import 'package:work_orders1/models/work_order.dart'; // Assuming your model files are correct
import 'package:work_orders1/utils/utils.dart';
import 'package:work_orders1/work_orders/create_work_order_screen.dart';
import 'package:work_orders1/work_orders/work_order_detail_screen.dart'; // Added utility import

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Renamed to _workOrders for consistency with state variable naming
  List<WorkOrder> _workOrders = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Assuming `work_orders` table and RLS are set up in Supabase
    _fetchWorkOrders();
  }

  Future<void> _fetchWorkOrders() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // NOTE: Ensure your RLS allows authenticated users to SELECT from work_orders
      // and SELECT from departments/profiles via joins.
      final List<Map<String, dynamic>> data = await supabase
          .from('work_orders')
          .select(
            '*, from_department_id(name), to_department_id(name), assigned_to_id(full_name)',
          )
          .order(
            'date_submitted',
            ascending: false,
          ); // Order by submission date

      setState(() {
        _workOrders = data.map((json) => WorkOrder.fromJson(json)).toList();
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to fetch work orders: $e';
          // Using the utility function
          showSnackBar(context, _errorMessage!, isError: true);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _logout() async {
    try {
      await AuthService().signOut();
      if (mounted) {
        // AuthGate handles navigation
        showSnackBar(context, 'Signed out successfully');
      }
    } catch (e) {
      if (mounted) {
        showSnackBar(context, 'Error logging out: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Work Orders Dashboard'),
        actions: [
          IconButton(
            onPressed: _fetchWorkOrders,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _workOrders.isEmpty
              ? const Center(child: Text('No work orders found.'))
              : ListView.builder(
                itemCount: _workOrders.length,
                itemBuilder: (context, index) {
                  final wo = _workOrders[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: ListTile(
                      title: Text(
                        wo.woNumber,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'To: ${wo.toDepartmentName} | PIC: ${wo.assignedToName ?? 'N/A'}',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            wo.status,
                            style: TextStyle(
                              color:
                                  wo.status == 'Completed'
                                      ? Colors.green
                                      : Colors.orange,
                            ),
                          ),
                          Text(
                            'Priority: ${wo.priority}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) =>
                                    WorkOrderDetailScreen(workOrderId: wo.id),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateWorkOrderScreen(),
            ),
          ).then((_) {
            // Refresh list when returning from creation screen
            _fetchWorkOrders();
          });
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
