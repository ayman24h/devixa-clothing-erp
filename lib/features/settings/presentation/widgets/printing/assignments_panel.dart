import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/printing/model/print_assignment.dart';
import '../../../../../core/printing/model/printer_profile.dart';
import '../../../domain/entities/settings_entities.dart';
import '../../providers/printing_providers.dart';
import '../../providers/settings_providers.dart';
import '../settings_common.dart';

const _docTypes = <String>[
  'sales_invoice',
  'installment_receipt',
  'customer_statement',
  'barcode_label',
];

/// لوحة الإسنادات — تربط كل نوع مستند بقالب طباعة وطابعة.
class AssignmentsPanel extends ConsumerWidget {
  const AssignmentsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(printAssignmentsListProvider);
    final templates = ref.watch(printTemplatesProvider);
    final profiles = ref.watch(printerProfilesListProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SettingsSectionHeader(
            title: 'إسنادات الطباعة',
            subtitle: 'اربط كل نوع مستند بقالب الطباعة والطابعة المناسبة',
            icon: Icons.link_outlined,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: (assignments.isLoading ||
                    templates.isLoading ||
                    profiles.isLoading)
                ? const Center(child: CircularProgressIndicator())
                : (assignments.hasError || templates.hasError || profiles.hasError)
                    ? Center(
                        child: Text(
                          'خطأ: ${assignments.error ?? templates.error ?? profiles.error}',
                        ),
                      )
                    : ListView(
                        children: _docTypes.map((docType) {
                          final matches = assignments.value!
                              .where((a) => a.documentType == docType)
                              .toList();
                          final PrintAssignment? existing =
                              matches.isEmpty ? null : matches.first;
                          final typeTemplates = templates.value!
                              .where((t) =>
                                  t.documentType == docType && t.isActive)
                              .toList();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _AssignmentCard(
                              key: ValueKey(docType),
                              documentType: docType,
                              existing: existing,
                              templates: typeTemplates,
                              profiles: profiles.value!,
                            ),
                          );
                        }).toList(),
                      ),
          ),
        ],
      ),
    );
  }
}

class _AssignmentCard extends ConsumerStatefulWidget {
  const _AssignmentCard({
    super.key,
    required this.documentType,
    required this.existing,
    required this.templates,
    required this.profiles,
  });

  final String documentType;
  final PrintAssignment? existing;
  final List<PrintTemplateEntity> templates;
  final List<PrinterProfile> profiles;

  @override
  ConsumerState<_AssignmentCard> createState() => _AssignmentCardState();
}

class _AssignmentCardState extends ConsumerState<_AssignmentCard> {
  int? _templateId;
  int? _printerId;
  late int _copies;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _templateId = widget.existing?.printTemplateId;
    _printerId = widget.existing?.printerProfileId;
    _copies = widget.existing?.copies ?? 1;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final assignment = PrintAssignment(
      id: widget.existing?.id,
      documentType: widget.documentType,
      printTemplateId: _templateId,
      printerProfileId: _printerId,
      copies: _copies < 1 ? 1 : _copies,
    );
    final res =
        await ref.read(printAssignmentsRepoProvider).upsertGlobal(assignment);
    if (!mounted) return;
    setState(() => _saving = false);
    res.when(
      success: (_) {
        ref.invalidate(printAssignmentsListProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'تم حفظ إسناد «${documentTypeLabelAr(widget.documentType)}»'),
            backgroundColor: AppColors.success,
          ),
        );
      },
      failure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Guard against a selected id that is no longer present in the lists.
    final templateIds = widget.templates.map((t) => t.id).toSet();
    final printerIds = widget.profiles.map((p) => p.id).toSet();
    final templateValue =
        templateIds.contains(_templateId) ? _templateId : null;
    final printerValue = printerIds.contains(_printerId) ? _printerId : null;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.article_outlined,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  documentTypeLabelAr(widget.documentType),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth > 560;
                final children = [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      value: templateValue,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'القالب',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                            value: null, child: Text('الافتراضي للنوع')),
                        ...widget.templates.map((t) => DropdownMenuItem<int?>(
                            value: t.id, child: Text(t.name))),
                      ],
                      onChanged: (v) => setState(() => _templateId = v),
                    ),
                  ),
                  SizedBox(width: wide ? 12 : 0, height: wide ? 0 : 12),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      value: printerValue,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'الطابعة',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                            value: null, child: Text('تلقائي (حسب القدرة)')),
                        ...widget.profiles.map((p) => DropdownMenuItem<int?>(
                            value: p.id, child: Text(p.name))),
                      ],
                      onChanged: (v) => setState(() => _printerId = v),
                    ),
                  ),
                ];
                return wide
                    ? Row(children: children)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 120,
                  child: TextFormField(
                    initialValue: _copies.toString(),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'عدد النسخ',
                      isDense: true,
                    ),
                    onChanged: (v) => _copies = int.tryParse(v) ?? 1,
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save, size: 18),
                  label: const Text('حفظ'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
