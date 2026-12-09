import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import 'feed_controller.dart';

class CreateFeedPostSheet extends StatefulWidget {
  final Map<String, dynamic>? initialPost;

  const CreateFeedPostSheet({super.key, this.initialPost});

  static Future<void> show({Map<String, dynamic>? initialPost}) {
    return Get.bottomSheet(
      CreateFeedPostSheet(initialPost: initialPost),
      isScrollControlled: true,
      ignoreSafeArea: false,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<CreateFeedPostSheet> createState() => _CreateFeedPostSheetState();
}

class _CreateFeedPostSheetState extends State<CreateFeedPostSheet> {
  final _formKey = GlobalKey<FormState>();
  final _feedCtrl = Get.find<FeedController>();

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  bool _submitting = false;

  bool get _isEditing => widget.initialPost != null;

  @override
  void initState() {
    super.initState();
    final p = widget.initialPost;
    if (p != null) {
      _titleCtrl.text = (p['title'] ?? '').toString();
      _descCtrl.text = (p['description'] ?? p['content'] ?? '').toString();
      _locationCtrl.text = (p['location'] ?? '').toString();
      if (p['tags'] is List) {
        _tagsCtrl.text = (p['tags'] as List).join(', ');
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final tags = _tagsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final ok = await _feedCtrl.savePost(
      postId: widget.initialPost?['id']?.toString(),
      title: _titleCtrl.text,
      description: _descCtrl.text,
      location: _locationCtrl.text,
      tags: tags,
    );

    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSheetHeight = constraints.maxHeight * 0.95;

        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 640,
              maxHeight: maxSheetHeight,
            ),
            child: Material(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD0D5DD),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isEditing
                                      ? 'Edit Feed Post'
                                      : 'Create Feed Post',
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.dark,
                                  ),
                                ),
                                const Text(
                                  'Share project updates, site milestones or announcements',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Get.back(),
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.dark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormField(
                                controller: _titleCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Headline (Optional)',
                                  hintText:
                                      'e.g. Tower C Foundation Poured Ahead of Schedule',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _descCtrl,
                                maxLines: 5,
                                decoration: const InputDecoration(
                                  labelText: 'Update / Announcement *',
                                  hintText:
                                      'Share project updates, work progress, or requirements...',
                                  alignLabelWithHint: true,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Post content is required'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _locationCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Site / City (Optional)',
                                  hintText: 'e.g. Whitefield, Bengaluru',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _tagsCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Tags (comma separated)',
                                  hintText: 'Civil, Safety, Commercial',
                                ),
                              ),
                              const SizedBox(height: 22),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _submitting ? null : _submit,
                                  child: _submitting
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          _isEditing
                                              ? 'Update Post'
                                              : 'Publish Post',
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
