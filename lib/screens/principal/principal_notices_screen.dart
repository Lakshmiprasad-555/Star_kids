import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class PrincipalNoticesScreen extends StatefulWidget {
  const PrincipalNoticesScreen({super.key});
  @override
  State<PrincipalNoticesScreen> createState() => _PrincipalNoticesScreenState();
}

class _PrincipalNoticesScreenState extends State<PrincipalNoticesScreen> {
  List _notices = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getNotices();
    if (res['success'] == true)
      setState(() {
        _notices = res['data'] ?? [];
        _loading = false;
      });
    else
      setState(() => _loading = false);
  }

  void _showCreateDialog() {
    final title = TextEditingController();
    final msg = TextEditingController();
    String target = 'all';
    bool urgent = false;

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
              builder: (ctx, setS) => AlertDialog(
                title: const Text('Create Notice'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  AppTextField(
                      label: 'Title',
                      controller: title,
                      prefixIcon: Icons.title),
                  AppTextField(
                      label: 'Message',
                      controller: msg,
                      maxLines: 3,
                      prefixIcon: Icons.message),
                  DropdownButtonFormField<String>(
                    value: target,
                    decoration: const InputDecoration(labelText: 'Send To'),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Everyone')),
                      DropdownMenuItem(
                          value: 'teachers', child: Text('Teachers Only')),
                      DropdownMenuItem(
                          value: 'parents', child: Text('Parents Only')),
                    ],
                    onChanged: (v) => setS(() => target = v!),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: urgent,
                    title: const Text('Mark as Urgent'),
                    onChanged: (v) => setS(() => urgent = v!),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel')),
                  ElevatedButton(
                      onPressed: () async {
                        if (title.text.isEmpty || msg.text.isEmpty) return;
                        Navigator.pop(context);
                        final res = await ApiService.createNotice({
                          'title': title.text,
                          'message': msg.text,
                          'target': target,
                          'isUrgent': urgent,
                        });
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(res['message'] ?? 'Notice created'),
                          backgroundColor: AppTheme.success,
                        ));
                        if (res['success'] == true) _load();
                      },
                      child: const Text('Publish')),
                ],
              ),
            ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notices'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _showCreateDialog)
        ],
      ),
      body: _loading
          ? const LoadingWidget()
          : _notices.isEmpty
              ? const EmptyState(
                  message: 'No notices yet', icon: Icons.notifications_none)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _notices.length,
                    itemBuilder: (_, i) => NoticeCard(
                      notice: _notices[i],
                      onDelete: () async {
                        await ApiService.deleteNotice(_notices[i]['_id']);
                        _load();
                      },
                    ),
                  ),
                ),
    );
  }
}
