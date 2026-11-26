import 'package:flutter/material.dart';
import '../../models/notification_model.dart';
import '../../services/notifications/local_notification_service.dart';
import '../../widgets/common/load_state.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});
  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}
class _NotificationScreenState extends State<NotificationScreen> {
  List<NotificationModel> items = [];
  String filter = 'Tất cả';
  bool loading = true, failed = false, saving = false;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      final result = await LocalNotificationService.getAll();
      if (mounted) setState(() { items = result; loading = false; failed = false; });
    } catch (_) {
      if (mounted) setState(() { failed = true; loading = false; });
    }
  }
  Future<void> markRead(String? id) async {
    if (saving) return;
    setState(() => saving = true);
    final updated = items.map((n) => id == null || n.id == id ? NotificationModel(id: n.id, title: n.title, message: n.message, type: n.type, createdAt: n.createdAt, isRead: true) : n).toList();
    try { await LocalNotificationService.save(updated); if (mounted) setState(() => items = updated); }
    catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không thể lưu trạng thái thông báo'))); }
    finally { if (mounted) setState(() => saving = false); }
  }
  @override
  Widget build(BuildContext context) {
    final visible = items.where((n) => filter == 'Tất cả' || (filter == 'Hoạt động' && [NotificationType.activity, NotificationType.success, NotificationType.reminder].contains(n.type)) || (filter == 'Hệ thống' && n.type == NotificationType.system) || (filter == 'Khác' && [NotificationType.other, NotificationType.error].contains(n.type))).toList();
    return Scaffold(appBar: AppBar(title: const Text('Thông báo'), actions: [IconButton(tooltip: 'Đọc tất cả', onPressed: loading || saving || failed ? null : () => markRead(null), icon: const Icon(Icons.done_all))]), body: Column(children: [
      SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
        for (final f in ['Tất cả', 'Hệ thống', 'Hoạt động', 'Khác']) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(f), selected: f == filter, onSelected: (_) => setState(() => filter = f))),
      ])),
      Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : failed ? LoadState(title: 'Đã có lỗi xảy ra', message: 'Không thể tải thông báo.', icon: Icons.error_outline, onRetry: load) : visible.isEmpty ? const LoadState(title: 'Không có thông báo', message: 'Thông báo đăng ký của bạn sẽ xuất hiện ở đây.', icon: Icons.notifications_none) : RefreshIndicator(onRefresh: load, child: ListView.builder(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(12), itemCount: visible.length, itemBuilder: (context, i) {
        final n = visible[i];
        final d = n.createdAt.toLocal();
        return Card(color: n.isRead ? Colors.white : const Color(0xFFEAF2FF), elevation: 0, child: ListTile(
          leading: CircleAvatar(backgroundColor: const Color(0xFFD1FAE5), child: Icon(n.type == NotificationType.success ? Icons.check_circle : Icons.notifications, color: Colors.green)),
          title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${n.message}\n${d.day}/${d.month}/${d.year}  ${d.hour}:${d.minute.toString().padLeft(2, "0")}'),
          onTap: () => markRead(n.id),
        ));
      }))),
    ]));
  }
}
