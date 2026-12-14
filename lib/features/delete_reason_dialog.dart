import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/app_logger.dart';

/// Confirmation dialog with an optional reason field.
///
/// [showAndRun] shows the dialog, and when the user confirms it runs
/// [onConfirm] while showing a loading state. If [onConfirm] succeeds the
/// dialog closes and returns its result. If it throws, the dialog stays open
/// with an error so the user can retry. Returns null if the user cancels.
///
/// Place at: lib/core/widgets/dialogs/delete_reason_dialog.dart
class DeleteReasonDialog {
  DeleteReasonDialog._();

  static Future<T?> showAndRun<T>(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required Future<T> Function(String? reason) onConfirm,
    String reasonHint = 'Optional reason',
    String deletingLabel = 'Deleting...',
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteReasonView<T>(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        reasonHint: reasonHint,
        deletingLabel: deletingLabel,
        onConfirm: onConfirm,
      ),
    );
  }
}

class _DeleteReasonView<T> extends StatefulWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final String reasonHint;
  final String deletingLabel;
  final Future<T> Function(String? reason) onConfirm;

  const _DeleteReasonView({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.reasonHint,
    required this.deletingLabel,
    required this.onConfirm,
  });

  @override
  State<_DeleteReasonView<T>> createState() => _DeleteReasonViewState<T>();
}

class _DeleteReasonViewState<T> extends State<_DeleteReasonView<T>> {
  static const _tag = 'DELETE_DIALOG';

  final _reasonCtrl = TextEditingController();
  bool _running = false;
  String? _error;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final text = _reasonCtrl.text.trim();
    final reason = text.isEmpty ? null : text;

    setState(() {
      _running = true;
      _error = null;
    });

    try {
      AppLog.d(_tag, 'confirm (reasonLen=${reason?.length ?? 0})');
      final result = await widget.onConfirm(reason);
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      AppLog.e(_tag, 'onConfirm failed: $e');
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_running,
      child: AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          widget.title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
        content: _running ? _loading() : _form(),
        actions: _running
            ? null
            : [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  onPressed: _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    widget.confirmLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
      ),
    );
  }

  Widget _loading() {
    return Row(
      children: [
        const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            widget.deletingLabel,
            style: const TextStyle(fontSize: 14, color: AppColors.dark),
          ),
        ),
      ],
    );
  }

  Widget _form() {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.message,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            minLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: widget.reasonHint,
              hintStyle: const TextStyle(fontSize: 13),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(fontSize: 13, color: AppColors.error),
            ),
          ],
        ],
      ),
    );
  }
}
