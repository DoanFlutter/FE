import 'package:flutter/material.dart';
import '../../models/activity_model.dart';
import '../../models/category_model.dart';
import '../../services/activities/activity_service.dart';
import '../../services/admin/admin_activity_service.dart';
import '../auth/session_expired_screen.dart';

class ActivityFormScreen extends StatefulWidget {
  final Activity? activity;
  const ActivityFormScreen({super.key, this.activity});
  @override
  State<ActivityFormScreen> createState() => _ActivityFormScreenState();
}
class _ActivityFormScreenState extends State<ActivityFormScreen> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.activity?.title ?? '');
  late final description = TextEditingController(text: widget.activity?.description ?? '');
  late final content = TextEditingController(text: widget.activity?.content ?? '');
  late final location = TextEditingController(text: widget.activity?.location ?? '');
  late final image = TextEditingController(text: widget.activity?.imageUrl ?? '');
  late final capacity = TextEditingController(text: widget.activity?.maxParticipants.toString() ?? '');
  late DateTime start = widget.activity?.startTime ?? DateTime.now().add(const Duration(days: 2));
  late DateTime end = widget.activity?.endTime ?? start.add(const Duration(hours: 2));
  late DateTime deadline = widget.activity?.registrationDeadline ?? start.subtract(const Duration(days: 1));
  late String? category = widget.activity?.categoryId;
  late String status = widget.activity?.status ?? 'draft';
  List<Category> categories = [];
  bool loading = true, saving = false;
  String? error;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await ActivityService.getCategories();
      if (mounted) setState(() { categories = result; if (!result.any((c) => c.id == category)) category = null; });
    } on SessionExpired { if (mounted) await showExpiredSession(context); }
    catch (_) { if (mounted) setState(() => error = 'Không thể tải danh mục'); }
    finally { if (mounted) setState(() => loading = false); }
  }
  @override
  void dispose() { for (final c in [title, description, content, location, image, capacity]) { c.dispose(); } super.dispose(); }
  String format(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  Future<void> pick(DateTime value, ValueChanged<DateTime> change) async {
    final date = await showDatePicker(context: context, initialDate: value, firstDate: DateTime(1900), lastDate: DateTime(2200));
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(value));
    if (time == null || !mounted) return;
    setState(() => change(DateTime(date.year, date.month, date.day, time.hour, time.minute)));
  }
  void message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    if (!deadline.isBefore(start) || !start.isBefore(end)) { message('Hạn đăng ký phải trước giờ bắt đầu và giờ kết thúc phải sau giờ bắt đầu'); return; }
    setState(() => saving = true);
    try {
      await AdminActivityService.save({
        'title': title.text.trim(), 'description': description.text.trim(), 'content': content.text.trim(),
        'location': location.text.trim(), 'image_url': image.text.trim(), 'category_id': category,
        'max_participants': int.parse(capacity.text.trim()), 'status': status,
        'start_time': start.toUtc().toIso8601String(), 'end_time': end.toUtc().toIso8601String(),
        'registration_deadline': deadline.toUtc().toIso8601String(),
      }, id: widget.activity?.id);
      if (mounted) Navigator.pop(context, true);
    } on SessionExpired { if (mounted) await showExpiredSession(context); }
    catch (e) { if (mounted) message(e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => saving = false); }
  }
  Widget field(TextEditingController c, String label, {bool required = true, int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(controller: c, maxLines: lines, decoration: InputDecoration(labelText: label), validator: (v) => required && (v == null || v.trim().isEmpty) ? 'Vui lòng nhập $label' : null),
  );
  Widget dateField(String label, DateTime value, ValueChanged<DateTime> change) => Card(child: ListTile(title: Text(label), subtitle: Text(format(value)), trailing: const Icon(Icons.calendar_month_outlined), onTap: () => pick(value, change)));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.activity == null ? 'Tạo hoạt động' : 'Chỉnh sửa hoạt động')),
    body: loading ? const Center(child: CircularProgressIndicator()) : error != null ? Center(child: TextButton(onPressed: load, child: Text('$error - Thử lại'))) : Form(key: form, child: ListView(padding: const EdgeInsets.all(16), children: [
      field(title, 'Tên hoạt động'),
      DropdownButtonFormField<String>(initialValue: category, decoration: const InputDecoration(labelText: 'Danh mục'), items: categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(), onChanged: (v) => category = v, validator: (v) => v == null ? 'Chọn danh mục' : null),
      const SizedBox(height: 14),
      if (categories.isEmpty) const Text('Chưa có danh mục. Cần tạo danh mục trong hệ thống trước.'),
      field(description, 'Mô tả ngắn', required: false, lines: 2),
      field(content, 'Nội dung', lines: 5),
      field(location, 'Địa điểm'),
      field(image, 'URL ảnh (Cloudinary)', required: false),
      TextFormField(controller: capacity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Số lượng tối đa'), validator: (v) {
        final n = int.tryParse(v?.trim() ?? '');
        return n == null || n < 1 || n < (widget.activity?.registeredCount ?? 0) ? 'Số lượng không hợp lệ' : null;
      }),
      const SizedBox(height: 14),
      dateField('Hạn đăng ký', deadline, (v) => deadline = v),
      dateField('Bắt đầu', start, (v) => start = v),
      dateField('Kết thúc', end, (v) => end = v),
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(initialValue: status, decoration: const InputDecoration(labelText: 'Trạng thái'), items: const [
        DropdownMenuItem(value: 'draft', child: Text('Bản nháp')),
        DropdownMenuItem(value: 'ongoing', child: Text('Mở đăng ký / Đang diễn ra')),
        DropdownMenuItem(value: 'completed', child: Text('Đã kết thúc')),
        DropdownMenuItem(value: 'cancelled', child: Text('Đã hủy')),
      ], onChanged: (v) => status = v ?? 'draft'),
      const SizedBox(height: 24),
      FilledButton(onPressed: saving ? null : save, child: Text(saving ? 'Đang lưu...' : 'Lưu hoạt động')),
    ])),
  );
}
