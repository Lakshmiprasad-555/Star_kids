import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});
  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  List _events = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getEvents();
    if (res['success'] == true) setState(() { _events = res['data'] ?? []; _loading = false; });
    else setState(() => _loading = false);
  }

  void _showAddDialog() {
    final title = TextEditingController();
    final desc = TextEditingController();
    DateTime? date;
    bool isHoliday = false;

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Add Event'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          AppTextField(label: 'Event Title', controller: title, prefixIcon: Icons.event),
          AppTextField(label: 'Description', controller: desc, maxLines: 2, prefixIcon: Icons.notes),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today),
            label: Text(date != null ? DateFormat('dd MMM yyyy').format(date!) : 'Select Event Date'),
            onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: DateTime.now(),
                  firstDate: DateTime.now().subtract(const Duration(days: 30)),
                  lastDate: DateTime.now().add(const Duration(days: 365)));
              if (d != null) setS(() => date = d);
            },
          ),
          CheckboxListTile(
            value: isHoliday,
            title: const Text('Mark as Holiday'),
            onChanged: (v) => setS(() => isHoliday = v!),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () async {
            if (title.text.isEmpty || date == null) return;
            Navigator.pop(context);
            final res = await ApiService.createEvent({
              'title': title.text, 'description': desc.text,
              'eventDate': date!.toIso8601String(), 'isHoliday': isHoliday,
            });
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(res['message'] ?? 'Event created'),
              backgroundColor: AppTheme.success,
            ));
            if (res['success'] == true) _load();
          }, child: const Text('Create')),
        ],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().role;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Events & Holidays'),
        actions: [
          if (role == 'principal')
            IconButton(icon: const Icon(Icons.add), onPressed: _showAddDialog),
        ],
      ),
      body: _loading
          ? const LoadingWidget()
          : _events.isEmpty
              ? const EmptyState(message: 'No events scheduled', icon: Icons.event_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _events.length,
                    itemBuilder: (_, i) {
                      final e = _events[i];
                      final date = DateTime.tryParse(e['eventDate'] ?? '');
                      final isHoliday = e['isHoliday'] == true;
                      final isPast = date != null && date.isBefore(DateTime.now());
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isHoliday
                                ? Colors.orange.withOpacity(0.1)
                                : AppTheme.primary.withOpacity(0.1),
                            child: Icon(
                              isHoliday ? Icons.celebration : Icons.event,
                              color: isHoliday ? Colors.orange : AppTheme.primary,
                            ),
                          ),
                          title: Text(e['title'] ?? '',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isPast ? Colors.grey : Colors.black,
                              )),
                          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if ((e['description'] ?? '').toString().isNotEmpty)
                              Text(e['description'], style: const TextStyle(fontSize: 12)),
                            Row(children: [
                              const Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                date != null ? DateFormat('EEEE, dd MMMM yyyy').format(date) : '-',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ]),
                          ]),
                          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            if (isHoliday) const StatusChip(status: 'holiday'),
                            if (isPast && !isHoliday)
                              const StatusChip(status: 'past'),
                            if (role == 'principal')
                              GestureDetector(
                                onTap: () async {
                                  await ApiService.deleteEvent(e['_id']);
                                  _load();
                                },
                                child: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                              ),
                          ]),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
