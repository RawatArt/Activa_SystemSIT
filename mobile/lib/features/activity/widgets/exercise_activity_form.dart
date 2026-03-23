import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/isar_service.dart';
import '../../../core/database/schemas/activity_record.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/date_picker_helper.dart';

/// Exercise types available in the dropdown.
const List<String> _exerciseTypes = [
  'วิ่ง / เดิน',
  'ว่ายน้ำ',
  'ฟุตบอล',
  'บาสเกตบอล',
  'วอลเลย์บอล',
  'แบดมินตัน',
  'เทนนิส',
  'ยิมนาสติก / โยคะ',
  'ปั่นจักรยาน',
  'อื่น ๆ',
];

/// Form for recording an exercise activity.
/// No image upload — only date, hours, and exercise type dropdown.
class ExerciseActivityForm extends StatefulWidget {
  const ExerciseActivityForm({super.key});

  @override
  State<ExerciseActivityForm> createState() => _ExerciseActivityFormState();
}

class _ExerciseActivityFormState extends State<ExerciseActivityForm> {
  final _formKey = GlobalKey<FormState>();
  final _hoursController = TextEditingController();

  DateTime? _selectedDate;
  String? _selectedExerciseType;
  bool _saving = false;

  @override
  void dispose() {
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
    if (_selectedExerciseType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเลือกประเภทการออกกำลังกาย')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final record = ActivityRecord()
        ..clientUuid = const Uuid().v4()
        ..activityTypeId = 3 // Exercise activity type
        ..activityDate =
            '${_selectedDate!.year.toString().padLeft(4, '0')}-'
            '${_selectedDate!.month.toString().padLeft(2, '0')}-'
            '${_selectedDate!.day.toString().padLeft(2, '0')}'
        ..hours = double.parse(_hoursController.text.trim())
        ..extraDataJson = jsonEncode({
          'exercise_type': _selectedExerciseType,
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
          const SnackBar(content: Text('บันทึกกิจกรรมการออกกำลังกายสำเร็จ')),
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
        title: const Text('กิจกรรมการออกกำลังกาย'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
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

            // ประเภทการออกกำลังกาย Dropdown
            DropdownButtonFormField<String>(
              value: _selectedExerciseType,
              decoration: const InputDecoration(
                labelText: 'ประเภทการออกกำลังกาย *',
                border: OutlineInputBorder(),
              ),
              items: _exerciseTypes
                  .map((type) => DropdownMenuItem(
                        value: type,
                        child: Text(type),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedExerciseType = v),
              validator: (v) =>
                  v == null ? 'กรุณาเลือกประเภทการออกกำลังกาย' : null,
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
