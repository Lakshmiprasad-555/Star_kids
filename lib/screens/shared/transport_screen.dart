import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class TransportScreen extends StatefulWidget {
  const TransportScreen({super.key});
  @override
  State<TransportScreen> createState() => _TransportScreenState();
}

class _TransportScreenState extends State<TransportScreen> {
  List _buses = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getTransport();
    if (res['success'] == true) setState(() { _buses = res['data'] ?? []; _loading = false; });
    else setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transport')),
      body: _loading
          ? const LoadingWidget()
          : _buses.isEmpty
              ? const EmptyState(message: 'No buses registered', icon: Icons.directions_bus_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _buses.length,
                    itemBuilder: (_, i) {
                      final b = _buses[i];
                      final students = b['students'] as List? ?? [];
                      return Card(
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.indigo.withOpacity(0.1),
                            child: const Icon(Icons.directions_bus, color: Colors.indigo),
                          ),
                          title: Text('Bus ${b['busNo']}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Route: ${b['route']}'),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  const Icon(Icons.person, size: 16, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Text('Driver: ${b['driverName']}'),
                                ]),
                                Row(children: [
                                  const Icon(Icons.phone, size: 16, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Text(b['driverPhone'] ?? ''),
                                ]),
                                Row(children: [
                                  const Icon(Icons.event_seat, size: 16, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Text('Capacity: ${b['capacity']} • Students: ${students.length}'),
                                ]),
                                if (students.isNotEmpty) ...[
                                  const Divider(),
                                  const Text('Students:', style: TextStyle(fontWeight: FontWeight.bold)),
                                  ...students.map((s) => Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(children: [
                                      const Icon(Icons.person_outline, size: 14, color: Colors.grey),
                                      const SizedBox(width: 6),
                                      Text(s['name'] ?? '', style: const TextStyle(fontSize: 13)),
                                      const SizedBox(width: 6),
                                      Text('Class ${s['class']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ]),
                                  )),
                                ],
                              ]),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
