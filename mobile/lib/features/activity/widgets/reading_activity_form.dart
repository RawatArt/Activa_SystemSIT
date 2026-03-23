import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/isar_service.dart';
import '../../../core/database/schemas/activity_record.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/date_picker_helper.dart';

/// Form for recording a reading activity.
/// Supports Thai / Foreign language radio selection.
/// Sets `is_foreign_language = true` in extra_data when "ต่างประเทศ" is chosen.
class ReadingActivityForm extends StatefulWidget {
  const ReadingActivityForm({super.key});

  @override
  State<ReadingActivityForm> createState() => _ReadingActivityFormState();
}

class _ReadingActivityFormState extends State<ReadingActivityForm> {
  final _formKey = GlobalKey<FormState>();
  final _bookTitleController = TextEditingController();
  final _hoursController = TextEditingController();

  DateTime? _selectedDate;
  bool _isForeignLanguage = false;
  bool _saving = false;

  @override
  void dispose() {
    _bookTitleController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await DatePickerHelper.showActivityDatePickerFromContext(
      context,
      initialDate: _selectedDate,
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเลือกวันที่')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final record = ActivityRecord()
        ..clientUuid = const Uuid().v4()
        ..activityTypeId = 2 // Reading activity type
        ..activityDate =
            '${_selectedDate!.year.toString().padLeft(4, '0')}-'
            '${_selectedDate!.month.toString().padLeft(2, '0')}-'
            '${_selectedDate!.day.toString().padLeft(2, '0')}'
        ..hours = double.parse(_hoursController.text.trim())
        ..extraDataJson = jsonEncode({
          'title': _bookTitleController.text.trim(),
          'is_foreign_language': _isForeignLanguage,
        })
        ..syncStatus = 'pending'
        ..createdAt = DateTime.now();

      final isar = IsarService.instance.isar;
      await isar.writeTxn(() async {
        await isar.activityRecords.put(record);
      });

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('บันทึกกิจกรรมการอ่านสำเร็จ')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('กิจกรรมการอ่าน'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ชื่อหนังสือ
            TextFormField(
              controller: _bookTitleController,
              decoration: InputDecoration(
                labelText: 'ชื่อหนังสือ *',
                border: const OutlineInputBorder(),
                hintText: _isForeignLanguage
                    ? 'กรอกชื่อหนังสือภาษาต่างประเทศ (เช่น "The Alchemist")'
                    : null,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อหนังสือ' : null,
            ),
            const SizedBox(height: 16),

            // วันที่
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'วันที่ *',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  _selectedDate == null
                      ? 'เลือกวันที่'
                      : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                  style: TextStyle(
                    color: _selectedDate == null ? Colors.grey : null,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ชั่วโมง
            TextFormField(
              controller: _hoursController,
              decoration: const InputDecoration(
                labelText: 'จำนวนชั่วโมง *',
                border: OutlineInputBorder(),
                suffixText: 'ชั่วโมง',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'กรุณากรอกจำนวนชั่วโมง';
                final n = double.tryParse(v.trim());
                if (n == null || n <= 0) return 'จำนวนชั่วโมงต้องมากกว่า 0';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ภาษา Radio
            Text('ภาษาของหนังสือ',
                style: Theme.of(context).textTheme.bodyMedium),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<bool>(
                    title: const Text('ภาษาไทย'),
                    value: false,
                    groupValue: _isForeignLanguage,
                    activeColor: AppTheme.primary,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (v) =>
                        setState(() => _isForeignLanguage = v ?? false),
                  ),
                ),
                Expanded(
                  child: RadioListTile<bool>(
                    title: const Text('ต่างประเทศ'),
                    value: true,
                    groupValue: _isForeignLanguage,
                    activeColor: AppTheme.primary,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (v) =>
                        setState(() => _isForeignLanguage = v ?? false),
                  ),
                ),
              ],
            ),

            // Hint text when foreign language is selected
            if (_isForeignLanguage)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppTheme.secondary.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppTheme.secondary, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'กรุณากรอกชื่อหนังสือเป็นภาษาต่างประเทศ',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('บันทึกกิจกรรม'),
            ),
          ],
        ),
      ),
    );
  }
}
