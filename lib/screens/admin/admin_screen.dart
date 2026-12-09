import 'package:flutter/material.dart';

import '../../models/activity_model.dart';
import '../../services/admin/admin_activity_service.dart';
import '../../services/auth/session_expired.dart';
import '../auth/session_expired_screen.dart';
import '../main/profile_screen.dart';
import 'activity_form_screen.dart';
import 'participants_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Activity> items = [];
  bool loading = true;
  String? error;
  String search = '', status = '';
  int tab = 0;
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
      final result = await AdminActivityService.getAll();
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

  Future<void> openForm([Activity? a]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ActivityFormScreen(activity: a)),
    );
    if (mounted && saved == true) await load();
  }

  @override
  Widget build(BuildContext context) {
    final visible = items
        .where(
          (a) =>
              (status.isEmpty || a.status == status) &&
              a.title.toLowerCase().contains(search.toLowerCase()),
        )
        .toList();
    return Scaffold(
      appBar: tab == 0
          ? AppBar(
              title: const Text('Quản lý hoạt động'),
              actions: [
                IconButton(
                  onPressed: loading ? null : load,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Tải lại',
                ),
              ],
            )
          : null,
      body: tab == 1
          ? const ProfileScreen()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: summary(
                              'Hoạt động',
                              items.length,
                              Icons.event,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: summary(
                              'Lượt đăng ký',
                              items.fold<int>(
                                0,
                                (sum, a) => sum + a.registeredCount,
                              ),
                              Icons.groups_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        onChanged: (v) => setState(() => search = v.trim()),
                        decoration: const InputDecoration(
                          hintText: 'Tìm kiếm hoạt động',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      DropdownButton<String>(
                        isExpanded: true,
                        value: status,
                        onChanged: (v) => setState(() => status = v ?? ''),
                        items: const [
                          DropdownMenuItem(
                            value: '',
                            child: Text('Tất cả trạng thái'),
                          ),
                          DropdownMenuItem(
                            value: 'draft',
                            child: Text('Bản nháp'),
                          ),
                          DropdownMenuItem(
                            value: 'ongoing',
                            child: Text('Đang mở'),
                          ),
                          DropdownMenuItem(
                            value: 'completed',
                            child: Text('Đã kết thúc'),
                          ),
                          DropdownMenuItem(
                            value: 'cancelled',
                            child: Text('Đã hủy'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: loading
                      ? const Center(child: CircularProgressIndicator())
                      : error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(error!),
                              TextButton(
                                onPressed: load,
                                child: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: load,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                            children: [
                              if (visible.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(28),
                                  child: Center(
                                    child: Text('Không có hoạt động phù hợp'),
                                  ),
                                ),
                              for (final a in visible)
                                Card(
                                  color: Colors.white,
                                  elevation: 0,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.network(
                                                a.imageUrl,
                                                width: 76,
                                                height: 76,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const SizedBox(
                                                      width: 76,
                                                      height: 76,
                                                      child: Icon(
                                                        Icons.event,
                                                        size: 32,
                                                      ),
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    a.statusText,
                                                    style: const TextStyle(
                                                      color: Color(0xFF2563EB),
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  Text(
                                                    a.title,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16,
                                                    ),
                                                  ),
                                                  Text(
                                                    a.timeText,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${a.registeredCount}/${a.maxParticipants} lượt đăng ký',
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Divider(),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            TextButton.icon(
                                              onPressed: () => openForm(a),
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                              ),
                                              label: const Text('Chỉnh sửa'),
                                            ),
                                            TextButton.icon(
                                              onPressed: () async {
                                                await Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        ParticipantsScreen(
                                                          activity: a,
                                                        ),
                                                  ),
                                                );
                                                if (mounted) await load();
                                              },
                                              icon: const Icon(
                                                Icons.people_outline,
                                              ),
                                              label: const Text('Sinh viên'),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: () => openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tạo hoạt động'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            label: 'Hoạt động',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Cá nhân',
          ),
        ],
      ),
    );
  }

  Widget summary(String label, int count, IconData icon) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF2FF),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF2563EB)),
        Text(
          '$count',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}
