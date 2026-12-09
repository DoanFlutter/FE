import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_html/flutter_html.dart';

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
  late final description = TextEditingController(
    text: widget.activity?.description ?? '',
  );
  late final originalHtml = widget.activity?.content ?? '';
  late final quill.QuillController content = makeEditor();
  late final String initialDelta = jsonEncode(
    content.document.toDelta().toJson(),
  );
  bool editorFallback = false;
  bool pickingImage = false;
  Uint8List? imageBytes;
  String? imageName;

  quill.QuillController makeEditor() {
    final controller = quill.QuillController.basic();
    if (originalHtml.trim().isEmpty) return controller;
    try {
      final source = RegExp(r'<[a-zA-Z][^>]*>').hasMatch(originalHtml)
          ? originalHtml
          : '<p>${const HtmlEscape().convert(originalHtml).replaceAll('\n', '<br>')}</p>';
      final delta = HtmlToDelta().convert(source, transformTableAsEmbed: false);
      final ops = delta.toJson();
      if (ops.any((op) => op['insert'] is! String)) {
        editorFallback = true;
        return controller;
      }
      controller.document = quill.Document.fromJson(ops);
    } catch (_) {
      editorFallback = true;
    }
    return controller;
  }

  String get savedContent {
    final ops = content.document.toDelta().toJson();
    if (jsonEncode(ops) == initialDelta) return originalHtml;
    return QuillDeltaToHtmlConverter(
      ops.map((e) => Map<String, dynamic>.from(e)).toList(),
    ).convert();
  }

  Future<void> pickImage() async {
    if (saving || pickingImage) return;
    setState(() => pickingImage = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 5 * 1024 * 1024) {
        if (mounted) message('Ảnh phải nhỏ hơn 5 MB');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        imageBytes = bytes;
        imageName = file.name;
      });
    } catch (_) {
      if (mounted) message('Không thể chọn ảnh. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => pickingImage = false);
    }
  }

  bool get validUrl {
    final uri = Uri.tryParse(image.text.trim());
    return uri != null &&
        ['http', 'https'].contains(uri.scheme) &&
        uri.host.isNotEmpty;
  }

  Widget imageField() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Ảnh hoạt động',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 180,
          child: imageBytes != null
              ? Image.memory(
                  imageBytes!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Center(child: Text('Ảnh không hợp lệ')),
                )
              : validUrl
              ? Image.network(
                  image.text.trim(),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Center(child: Text('Không thể tải ảnh từ URL')),
                )
              : Container(
                  color: const Color(0xFFEAF2FF),
                  child: const Icon(
                    Icons.image_outlined,
                    size: 52,
                    color: Color(0xFF2563EB),
                  ),
                ),
        ),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: saving || pickingImage ? null : pickImage,
        icon: const Icon(Icons.photo_library_outlined),
        label: Text(pickingImage ? 'Đang chọn...' : 'Chọn ảnh từ thiết bị'),
      ),
      if (imageBytes != null) ...[
        Text(imageName ?? 'Ảnh đã chọn'),
        const Text('Ảnh sẽ được tải lên Cloudinary khi lưu.'),
        TextButton(
          onPressed: saving
              ? null
              : () => setState(() {
                  imageBytes = null;
                  imageName = null;
                }),
          child: const Text('Bỏ ảnh đã chọn / sử dụng URL'),
        ),
      ],
      const SizedBox(height: 8),
      TextFormField(
        controller: image,
        enabled: !saving && imageBytes == null,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(labelText: 'Hoặc URL ảnh từ web'),
        onChanged: (_) => setState(() {}),
        validator: (_) =>
            imageBytes == null && image.text.trim().isNotEmpty && !validUrl
            ? 'Nhập URL ảnh HTTP hoặc HTTPS hợp lệ'
            : null,
      ),
      const SizedBox(height: 14),
    ],
  );

  Widget contentField() {
    final editor = content;
    // Capture the initial document before user edits.
    final baseline = initialDelta;
    if (editorFallback &&
        jsonEncode(editor.document.toDelta().toJson()) == baseline) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Nội dung (giữ nguyên định dạng gốc)'),
          Html(data: originalHtml),
          const Text(
            'Nội dung có thành phần chưa được trình soạn thảo hỗ trợ.',
          ),
          OutlinedButton(
            onPressed: () => setState(() => editorFallback = false),
            child: const Text('Thay bằng nội dung mới'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Nội dung', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              quill.QuillSimpleToolbar(
                controller: editor,
                config: const quill.QuillSimpleToolbarConfig(
                  showFontFamily: false,
                  showFontSize: false,
                  showSearchButton: false,
                  showCodeBlock: false,
                  showListCheck: false,
                  showSubscript: false,
                  showSuperscript: false,
                  showInlineCode: false,
                  showColorButton: false,
                  showBackgroundColorButton: false,
                ),
              ),
              const Divider(height: 1),
              SizedBox(
                height: 250,
                child: quill.QuillEditor.basic(
                  controller: editor,
                  config: const quill.QuillEditorConfig(
                    padding: EdgeInsets.all(12),
                    placeholder: 'Nhập nội dung hoạt động...',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  late final location = TextEditingController(
    text: widget.activity?.location ?? '',
  );
  late final image = TextEditingController(
    text: widget.activity?.imageUrl ?? '',
  );
  late final capacity = TextEditingController(
    text: widget.activity?.maxParticipants.toString() ?? '',
  );
  late DateTime start =
      widget.activity?.startTime ?? DateTime.now().add(const Duration(days: 2));
  late DateTime end =
      widget.activity?.endTime ?? start.add(const Duration(hours: 2));
  late DateTime deadline =
      widget.activity?.registrationDeadline ??
      start.subtract(const Duration(days: 1));
  late String? category = widget.activity?.categoryId;
  late String status = widget.activity?.status ?? 'draft';
  List<Category> categories = [];
  bool loading = true, saving = false;
  String? error;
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
      final result = await ActivityService.getCategories();
      if (mounted)
        setState(() {
          categories = result;
          if (!result.any((c) => c.id == category)) category = null;
        });
    } on SessionExpired {
      if (mounted) await showExpiredSession(context);
    } catch (_) {
      if (mounted) setState(() => error = 'Không thể tải danh mục');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    for (final c in [title, description, location, image, capacity]) {
      c.dispose();
    }
    content.dispose();
    super.dispose();
  }

  String format(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  Future<void> pick(DateTime value, ValueChanged<DateTime> change) async {
    final date = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value),
    );
    if (time == null || !mounted) return;
    setState(
      () => change(
        DateTime(date.year, date.month, date.day, time.hour, time.minute),
      ),
    );
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> save() async {
    if (saving || pickingImage || !form.currentState!.validate()) return;
    final html = savedContent;
    if ((!editorFallback &&
            content.document.toPlainText().trim().isEmpty &&
            html != originalHtml) ||
        html.trim().isEmpty) {
      message('Vui lòng nhập nội dung');
      return;
    }
    if (!deadline.isBefore(start) || !start.isBefore(end)) {
      message(
        'Hạn đăng ký phải trước giờ bắt đầu và giờ kết thúc phải sau giờ bắt đầu',
      );
      return;
    }
    setState(() => saving = true);
    try {
      await AdminActivityService.save(
        {
          'title': title.text.trim(),
          'description': description.text.trim(),
          'content': html,
          'location': location.text.trim(),
          if (imageBytes == null) 'image_url': image.text.trim(),
          'category_id': category,
          'max_participants': int.parse(capacity.text.trim()),
          'status': status,
          'start_time': start.toUtc().toIso8601String(),
          'end_time': end.toUtc().toIso8601String(),
          'registration_deadline': deadline.toUtc().toIso8601String(),
        },
        id: widget.activity?.id,
        imageBytes: imageBytes,
        imageName: imageName,
      );
      if (mounted) Navigator.pop(context, true);
    } on SessionExpired {
      if (mounted) await showExpiredSession(context);
    } catch (e) {
      if (mounted) message(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget field(
    TextEditingController c,
    String label, {
    bool required = true,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: c,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
      validator: (v) => required && (v == null || v.trim().isEmpty)
          ? 'Vui lòng nhập $label'
          : null,
    ),
  );
  Widget dateField(
    String label,
    DateTime value,
    ValueChanged<DateTime> change,
  ) => Card(
    child: ListTile(
      title: Text(label),
      subtitle: Text(format(value)),
      trailing: const Icon(Icons.calendar_month_outlined),
      onTap: () => pick(value, change),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.activity == null ? 'Tạo hoạt động' : 'Chỉnh sửa hoạt động',
      ),
    ),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? Center(
            child: TextButton(onPressed: load, child: Text('$error - Thử lại')),
          )
        : Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                field(title, 'Tên hoạt động'),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Danh mục'),
                  items: categories
                      .map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: (v) => category = v,
                  validator: (v) => v == null ? 'Chọn danh mục' : null,
                ),
                const SizedBox(height: 14),
                if (categories.isEmpty)
                  const Text(
                    'Chưa có danh mục. Cần tạo danh mục trong hệ thống trước.',
                  ),
                field(description, 'Mô tả ngắn', required: false, lines: 2),
                contentField(),
                field(location, 'Địa điểm'),
                imageField(),
                TextFormField(
                  controller: capacity,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số lượng tối đa',
                  ),
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    return n == null ||
                            n < 1 ||
                            n < (widget.activity?.registeredCount ?? 0)
                        ? 'Số lượng không hợp lệ'
                        : null;
                  },
                ),
                const SizedBox(height: 14),
                dateField('Hạn đăng ký', deadline, (v) => deadline = v),
                dateField('Bắt đầu', start, (v) => start = v),
                dateField('Kết thúc', end, (v) => end = v),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                  items: const [
                    DropdownMenuItem(value: 'draft', child: Text('Bản nháp')),
                    DropdownMenuItem(
                      value: 'ongoing',
                      child: Text('Mở đăng ký / Đang diễn ra'),
                    ),
                    DropdownMenuItem(
                      value: 'completed',
                      child: Text('Đã kết thúc'),
                    ),
                    DropdownMenuItem(value: 'cancelled', child: Text('Đã hủy')),
                  ],
                  onChanged: (v) => status = v ?? 'draft',
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: saving || pickingImage ? null : save,
                  child: Text(saving ? 'Đang lưu...' : 'Lưu hoạt động'),
                ),
              ],
            ),
          ),
  );
}
