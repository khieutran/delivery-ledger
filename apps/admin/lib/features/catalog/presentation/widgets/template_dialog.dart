import 'package:flutter/material.dart';

import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../data/catalog_repository.dart';
import 'template_photos_panel.dart';

/// Cách bày: tối đa 20 bước, mỗi bước tối đa 300 ký tự (specs/013 FR-007).
const maxTemplateSteps = 20;
const maxTemplateStepLength = 300;

/// Thêm hoặc sửa một mẫu bày trí: tên, ảnh, cách bày. Hàng hóa nằm ở gói (specs/013 R1).
/// Trả về true khi đã lưu, hoặc khi ảnh đã đổi trên máy chủ (để trang tải lại).
class TemplateDialog extends StatefulWidget {
  const TemplateDialog({super.key, required this.repository, this.template, this.pickPhoto});

  final CatalogRepository repository;
  final CatalogTemplate? template;

  /// Thay cách chọn ảnh khi test.
  final Future<PickedPhoto?> Function()? pickPhoto;

  @override
  State<TemplateDialog> createState() => _TemplateDialogState();
}

class _TemplateDialogState extends State<TemplateDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.template?.name);
  late final _steps = [
    for (final step in widget.template?.steps ?? const <String>[]) TextEditingController(text: step),
  ];
  late bool _active = widget.template?.isActive ?? true;
  bool _saving = false;
  bool _photosChanged = false;

  /// Con trỏ của từng ô bước, để bước vừa thêm nhận con trỏ ngay.
  final _focus = <TextEditingController, FocusNode>{};

  FocusNode _focusOf(TextEditingController step) => _focus.putIfAbsent(step, FocusNode.new);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    for (final step in _steps) {
      step.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  List<String> get _stepTexts => [
    for (final step in _steps)
      if (step.text.trim().isNotEmpty) step.text.trim(),
  ];

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final existing = widget.template;
      if (existing == null) {
        await widget.repository.createTemplate(_name.text.trim(), steps: _stepTexts);
      } else {
        await widget.repository.updateTemplate(
          existing.id,
          name: _name.text.trim(),
          isActive: _active,
          steps: _stepTexts,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessage(error);
        });
      }
    }
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: AdminColors.line),
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );

  void _addStep() {
    if (_steps.length >= maxTemplateSteps) return;
    final step = TextEditingController();
    setState(() => _steps.add(step));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusOf(step).requestFocus();
    });
  }

  Widget _step(int index, TextEditingController step) => Padding(
    key: ObjectKey(step),
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReorderableDragStartListener(
          index: index,
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Padding(
              padding: const EdgeInsets.only(top: 12, right: 4),
              child: Icon(
                Icons.drag_indicator,
                key: Key('template-step-drag-$index'),
                color: AdminColors.muted,
                size: 20,
                semanticLabel: 'Kéo để đổi thứ tự bước ${index + 1}',
              ),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(top: 10, right: 8),
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AdminColors.lam, shape: BoxShape.circle),
          child: Text(
            '${index + 1}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
        ),
        Expanded(
          child: TextFormField(
            key: Key('template-step-$index'),
            controller: step,
            minLines: 1,
            maxLines: 3,
            maxLength: maxTemplateStepLength,
            focusNode: _focusOf(step),
            // Enter ở bước cuối thêm bước kế tiếp, nhập liền nhiều bước không cần chuột.
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) {
              if (index == _steps.length - 1) _addStep();
            },
            decoration: InputDecoration(hintText: 'Bước ${index + 1}', counterText: '', isDense: true),
            onChanged: (_) => setState(() {}),
          ),
        ),
        IconButton(
          key: Key('template-step-delete-$index'),
          tooltip: 'Xóa bước ${index + 1}',
          icon: const Icon(Icons.close, size: 20),
          onPressed: () => setState(() {
            final removed = _steps.removeAt(index);
            _focus.remove(removed)?.dispose();
            removed.dispose();
          }),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final existing = widget.template;
    final count = _steps.length;
    return AlertDialog(
      title: Text(existing != null ? 'Sửa mẫu' : 'Thêm mẫu'),
      content: SizedBox(
        width: 720,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            // Chừa chỗ cho nhãn nổi của ô Tên mẫu, không bị vùng cuộn cắt mất.
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('template-name'),
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Tên mẫu'),
                  validator: (value) => (value ?? '').trim().isEmpty ? 'Nhập tên mẫu' : null,
                ),
                if (existing != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Đang dùng'),
                    value: _active,
                    onChanged: (value) => setState(() => _active = value),
                  ),
                const SizedBox(height: 12),
                Container(
                  key: const Key('template-items-moved'),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6E2),
                    border: Border.all(color: const Color(0xFFF2D48F)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Danh sách hàng hóa của mẫu đã chuyển sang hàng chuẩn của gói',
                    style: TextStyle(color: Color(0xFF6B4B00)),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Mẫu chỉ còn ảnh và cách bày.', style: TextStyle(fontSize: 12.5, color: AppPalette.muted)),
                const SizedBox(height: 12),
                _card(
                  child: existing == null
                      ? const Text('Lưu mẫu rồi mở lại để thêm ảnh.', style: TextStyle(color: AppPalette.muted))
                      : TemplatePhotosPanel(
                          repository: widget.repository,
                          templateId: existing.id,
                          photos: existing.photos,
                          pickPhoto: widget.pickPhoto ?? TemplatePhotosPanel.pickFromComputer,
                          onChanged: () => _photosChanged = true,
                        ),
                ),
                const SizedBox(height: 12),
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Cách bày ($count/$maxTemplateSteps bước)',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          OutlinedButton.icon(
                            key: const Key('template-step-add'),
                            onPressed: _steps.length >= maxTemplateSteps ? null : _addStep,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Thêm bước'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ReorderableListView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        onReorder: (from, to) => setState(() {
                          final step = _steps.removeAt(from);
                          _steps.insert(to > from ? to - 1 : to, step);
                        }),
                        children: [for (final (index, step) in _steps.indexed) _step(index, step)],
                      ),
                      const Text(
                        'Mỗi bước tối đa 300 ký tự. Nhân viên thấy các bước đánh số theo thứ tự này. Bước trống bị bỏ khi lưu.',
                        style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(_photosChanged),
          child: const Text('Hủy'),
        ),
        FilledButton(key: const Key('template-save'), onPressed: _saving ? null : _save, child: const Text('Lưu')),
      ],
    );
  }
}
