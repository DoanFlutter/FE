import 'package:flutter/material.dart';

import '../../models/activity_model.dart';
import '../../services/admin/admin_activity_service.dart';
import '../../services/auth/session_expired.dart';
import '../auth/session_expired_screen.dart';

class ParticipantsScreen extends StatefulWidget {
  final Activity activity;
  const ParticipantsScreen({super.key, required this.activity});
  @override
  State<ParticipantsScreen> createState() => _ParticipantsScreenState();
}

class _ParticipantsScreenState extends State<ParticipantsScreen> {
  List<Participant> items = [];
  bool loading = true;
  String? error;
  String search = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await AdminActivityService.participants(
        widget.activity.id,
      );
      if (mounted) setState(() => items = result);
    } on SessionExpired {
      if (mounted) await showExpiredSession(context);
    } catch (e) {
      if (mounted)
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = items
        .where(
          (p) => '${p.student.fullName} ${p.student.studentCode}'
              .toLowerCase()
              .contains(search.toLowerCase()),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Sinh viên đăng ký')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.activity.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  loading
                      ? 'Đang tải danh sách...'
                      : '${items.length}/${widget.activity.maxParticipants} sinh viên',
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => search = v.trim()),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Tìm tên hoặc mã sinh viên',
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? Center(
                    child: TextButton(
                      onPressed: load,
                      child: Text('$error - Thử lại'),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (visible.isEmpty)
                          const Center(
                            child: Text('Không có sinh viên phù hợp'),
                          ),
                        for (final p in visible)
                          Card(
                            color: Colors.white,
                            elevation: 0,
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person_outline),
                              ),
                              title: Text(p.student.fullName),
                              subtitle: Text(
                                'MSSV: ${p.student.studentCode}\n${p.student.email}\n${p.student.phone}\nĐăng ký: ${p.registeredAt.day}/${p.registeredAt.month}/${p.registeredAt.year}',
                              ),
                              isThreeLine: true,
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
