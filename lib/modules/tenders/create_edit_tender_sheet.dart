import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import 'tender_controller.dart';

class _RoleEntry {
  final TextEditingController tradeCtrl;
  final TextEditingController workersCtrl;
  final TextEditingController wageCtrl;

  _RoleEntry({
    String trade = '',
    String workers = '10',
    String wage = '750',
  })  : tradeCtrl = TextEditingController(text: trade),
        workersCtrl = TextEditingController(text: workers),
        wageCtrl = TextEditingController(text: wage);

  void dispose() {
    tradeCtrl.dispose();
    workersCtrl.dispose();
    wageCtrl.dispose();
  }
}

class CreateEditTenderSheet extends StatefulWidget {
  final Map<String, dynamic>? initialTender;

  const CreateEditTenderSheet({super.key, this.initialTender});

  static Future<void> show({Map<String, dynamic>? initialTender}) {
    return Get.bottomSheet(
      CreateEditTenderSheet(initialTender: initialTender),
      isScrollControlled: true,
      ignoreSafeArea: false,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<CreateEditTenderSheet> createState() => _CreateEditTenderSheetState();
}

class _CreateEditTenderSheetState extends State<CreateEditTenderSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = Get.find<TenderController>();

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _siteNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _budgetMinCtrl = TextEditingController();
  final _budgetMaxCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();

  DateTime _startDate = DateTime.now().add(const Duration(days: 7));
  DateTime? _endDate;
  DateTime? _deadlineDate;
  final List<_RoleEntry> _roles = [];
  bool _submitting = false;

  bool get _isEditing => widget.initialTender != null;

  static final _dateFmt = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    final t = widget.initialTender;
    if (t != null) {
      _titleCtrl.text = (t['title'] ?? '').toString();
      _descCtrl.text = (t['description'] ?? '').toString();
      final site = t['site'] is Map ? t['site'] as Map : {};
      _siteNameCtrl.text = (site['name'] ?? '').toString();
      _addressCtrl.text = (site['address'] ?? '').toString();
      _cityCtrl.text = (site['city'] ?? '').toString();
      _stateCtrl.text = (site['state'] ?? '').toString();

      if (t['budgetMin'] != null) {
        _budgetMinCtrl.text = (num.tryParse(t['budgetMin'].toString())?.toInt() ?? '').toString();
      }
      if (t['budgetMax'] != null) {
        _budgetMaxCtrl.text = (num.tryParse(t['budgetMax'].toString())?.toInt() ?? '').toString();
      }
      if (t['durationDays'] != null) {
        _durationCtrl.text = t['durationDays'].toString();
      }
      final sd = DateTime.tryParse((t['startDate'] ?? '').toString());
      if (sd != null) _startDate = sd;
      _endDate = DateTime.tryParse((t['endDate'] ?? '').toString());
      _deadlineDate = DateTime.tryParse((t['applicationDeadline'] ?? '').toString());

      final rawRoles = t['roles'];
      if (rawRoles is List && rawRoles.isNotEmpty) {
        for (final r in rawRoles) {
          if (r is Map) {
            _roles.add(
              _RoleEntry(
                trade: (r['trade'] ?? '').toString(),
                workers: (r['workersRequired'] ?? '10').toString(),
                wage: (r['wagePerDay'] ?? '750').toString(),
              ),
            );
          }
        }
      }
    }
    if (_roles.isEmpty) {
      _roles.add(_RoleEntry(trade: 'Mason', workers: '10', wage: '750'));
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _siteNameCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _budgetMinCtrl.dispose();
    _budgetMaxCtrl.dispose();
    _durationCtrl.dispose();
    for (final r in _roles) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => onPicked(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final rolesPayload = _roles
        .where((r) => r.tradeCtrl.text.trim().isNotEmpty)
        .map(
          (r) => {
            'trade': r.tradeCtrl.text.trim(),
            'workersRequired': int.tryParse(r.workersCtrl.text.trim()) ?? 5,
            if ((int.tryParse(r.wageCtrl.text.trim()) ?? 0) > 0)
              'wagePerDay': int.parse(r.wageCtrl.text.trim()),
          },
        )
        .toList();

    if (rolesPayload.isEmpty) {
      Get.snackbar(
        'Trade Required',
        'Please specify at least one required trade role.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() => _submitting = true);

    final bMin = num.tryParse(_budgetMinCtrl.text.trim());
    final bMax = num.tryParse(_budgetMaxCtrl.text.trim());
    final duration = int.tryParse(_durationCtrl.text.trim());

    final payload = <String, dynamic>{
      'title': _titleCtrl.text.trim(),
      if (_descCtrl.text.trim().isNotEmpty) 'description': _descCtrl.text.trim(),
      'site': {
        if (_siteNameCtrl.text.trim().isNotEmpty) 'name': _siteNameCtrl.text.trim(),
        if (_addressCtrl.text.trim().isNotEmpty) 'address': _addressCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        if (_stateCtrl.text.trim().isNotEmpty) 'state': _stateCtrl.text.trim(),
      },
      'roles': rolesPayload,
      'budgetMin': ?bMin,
      'budgetMax': ?bMax,
      'startDate': _dateFmt.format(_startDate),
      if (_endDate != null) 'endDate': _dateFmt.format(_endDate!),
      if (_deadlineDate != null) 'applicationDeadline': _dateFmt.format(_deadlineDate!),
      if (duration != null && duration > 0) 'durationDays': duration,
    };

    final ok = await _controller.saveTender(
      tenderId: widget.initialTender?['id']?.toString(),
      payload: payload,
    );

    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Get.back();
    }
  }

  @override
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
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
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
                                _isEditing ? 'Edit Tender Post' : 'Post Work Package / Tender',
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.dark,
                                ),
                              ),
                              const Text(
                                'Publish site work for verified subcontractors to bid',
                                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Get.back(),
                          icon: const Icon(Icons.close, color: AppColors.dark),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _titleCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Tender Title *',
                                hintText: 'e.g. Tower B Structural Brickwork & Plastering',
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Tender title is required'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _descCtrl,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Work Scope & Specifications',
                                hintText: 'Floor count, square footage, safety and quality guidelines...',
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Site Location',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _siteNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Site / Project Name',
                                hintText: 'e.g. Prestige Tech Park Phase 2',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _cityCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'City *',
                                      hintText: 'Bengaluru',
                                    ),
                                    validator: (v) => (v == null || v.trim().isEmpty)
                                        ? 'City required'
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: _stateCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'State',
                                      hintText: 'Karnataka',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _addressCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Site Address',
                                hintText: 'Outer Ring Road, Marathahalli',
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Trade Requirements *',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                                ),
                                TextButton.icon(
                                  onPressed: () => setState(() => _roles.add(_RoleEntry())),
                                  icon: const Icon(Icons.add, size: 18, color: AppColors.primary),
                                  label: const Text(
                                    'Add Trade',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            ..._roles.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final r = entry.value;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: TextFormField(
                                        controller: r.tradeCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'Trade',
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 2,
                                      child: TextFormField(
                                        controller: r.workersCtrl,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                        decoration: const InputDecoration(
                                          labelText: 'Workers',
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 2,
                                      child: TextFormField(
                                        controller: r.wageCtrl,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                        decoration: const InputDecoration(
                                          labelText: 'Wage ₹',
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                    if (_roles.length > 1)
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: AppColors.error,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            final rem = _roles.removeAt(idx);
                                            rem.dispose();
                                          });
                                        },
                                      ),
                                  ],
                                ),
                              );
                            }),
                            const SizedBox(height: 12),
                            const Text(
                              'Budget & Timeline',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _budgetMinCtrl,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    decoration: const InputDecoration(
                                      labelText: 'Min Budget (₹)',
                                      hintText: '500000',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: _budgetMaxCtrl,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    decoration: const InputDecoration(
                                      labelText: 'Max Budget (₹)',
                                      hintText: '1200000',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _dateTile(
                                    label: 'Start Date *',
                                    date: _startDate,
                                    onTap: () => _pickDate(
                                      initial: _startDate,
                                      onPicked: (d) => _startDate = d,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _dateTile(
                                    label: 'Bid Deadline',
                                    date: _deadlineDate,
                                    onTap: () => _pickDate(
                                      initial: _deadlineDate ?? _startDate,
                                      onPicked: (d) => _deadlineDate = d,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _dateTile(
                                    label: 'End Date',
                                    date: _endDate,
                                    onTap: () => _pickDate(
                                      initial: _endDate ??
                                          _startDate.add(const Duration(days: 60)),
                                      onPicked: (d) => _endDate = d,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: _durationCtrl,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    decoration: const InputDecoration(
                                      labelText: 'Duration (days)',
                                      hintText: '90',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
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
                                    : Text(_isEditing ? 'Save Tender Changes' : 'Publish Tender'),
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

  Widget _dateTile({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
            const SizedBox(height: 3),
            Text(
              date != null ? _dateFmt.format(date) : 'Select date',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: date != null ? AppColors.dark : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
