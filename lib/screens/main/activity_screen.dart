import 'package:flutter/material.dart';
import '../../models/activity_model.dart';
import '../../services/activities/activity_service.dart';
import '../../widgets/common/load_state.dart';
import '../auth/session_expired_screen.dart';
import 'activity_detail_screen.dart';

class ActivityListScreen extends StatefulWidget {
  final bool registeredOnly;
  const ActivityListScreen({super.key, this.registeredOnly = false});
  @override
  State<ActivityListScreen> createState() => _ActivityListScreenState();
}
class _ActivityListScreenState extends State<ActivityListScreen> {
  List<Activity> activities = [];
  String search = '', category = '';
  bool loading = true, failed = false;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading = true; failed = false; });
    try {
      final result = await ActivityService.getActivities();
      if (!mounted) return;
      setState(() {
        activities = result.where((a) => a.status != 'draft' && (!widget.registeredOnly || a.registered)).toList();
        if (!activities.any((a) => a.categoryName == category)) category = '';
      });
    } on SessionExpired {
      if (mounted) await showExpiredSession(context);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final categories = {for (final a in activities) if (a.categoryName.isNotEmpty) a.categoryName};
    final visible = activities.where((a) => (category.isEmpty || category == a.categoryName) && '${a.title} ${a.description}'.toLowerCase().contains(search.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.registeredOnly ? 'Hoạt động đã đăng ký' : 'Hoạt động')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: TextField(onChanged: (v) => setState(() => search = v.trim()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Tìm kiếm hoạt động...'))),
        SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
          for (final name in ['', ...categories]) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(name.isEmpty ? 'Tất cả' : name), selected: category == name, onSelected: (_) => setState(() => category = name))),
        ])),
        Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : failed ? LoadState(title: 'Đã có lỗi xảy ra', message: 'Không thể tải hoạt động.', icon: Icons.error_outline, onRetry: load) : visible.isEmpty ? LoadState(title: 'Không có dữ liệu', message: 'Chưa có hoạt động phù hợp.', icon: Icons.search_off, onRetry: load) : RefreshIndicator(onRefresh: load, child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(12), itemCount: visible.length,
          itemBuilder: (context, i) {
            final a = visible[i];
            return Card(color: Colors.white, elevation: 0, child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => ActivityDetailScreen(activity: a))); if (mounted) await load(); },
              child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(a.imageUrl, width: 84, height: 100, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 84, height: 100, child: Icon(Icons.image_outlined)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.registered ? 'Đã đăng ký' : a.statusText, style: TextStyle(color: a.status == 'ongoing' ? Colors.green : Colors.grey, fontWeight: FontWeight.w600, fontSize: 12)),
                  Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(a.timeText, style: const TextStyle(fontSize: 12)),
                  Text(a.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                ])), const Icon(Icons.chevron_right),
              ])),
            ));
          },
        ))),
      ]),
    );
  }
}
