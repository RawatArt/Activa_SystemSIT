import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/isar_service.dart';
import '../../../core/database/schemas/activity_record.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/date_picker_helper.dart';
import '../services/image_picker_service.dart';

/// Form for recording a general activity.
/// Saves an [ActivityRecord] to Isar with syncStatus = "pending".
class GeneralActivityForm extends StatefulWidget {
  const GeneralActivityForm({super.key});

  @override
  State<GeneralActivityForm> createState() => _GeneralActivityFormState();
}

class _GeneralActivityFormState extends State<GeneralActivityForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _hoursController = TextEditingController();

  DateTime? _selectedDate;
  File? _imageFile;
  bool _saving = false;

  final _imagePicker = const ImagePickerService();
  final _picker = ImagePicker();

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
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

  Future<void> _pickImage() async {
    final xFile = await _picker.pickImage(source: ImageSource.gallery);
    if (xFile == null) return;
    try {
      final compressed = await _imagePicker.compressAndSave(File(xFile.path));
      setState(() => _imageFile = File(compressed));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ไม่สามารถบีบอัดรูปภาพได้: $e')),
        );
      }
    }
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
        ..activityTypeId = 1 // General activity type
        ..activityDate =
            '${_selectedDate!.year.toString().padLeft(4, '0')}-'
            '${_selectedDate!.month.toString().padLeft(2, '0')}-'
            '${_selectedDate!.day.toString().padLeft(2, '0')}'
        ..hours = double.parse(_hoursController.text.trim())
        ..localImagePath = _imageFile?.path
        ..extraDataJson = jsonEncode({
          'title': _titleController.text.trim(),
          'location': _locationController.text.trim(),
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
          const SnackBar(content: Text('บันทึกกิจกรรมสำเร็จ')),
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
        title: const Text('กิจกรรมทั่วไป'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ชื่อกิจกรรม
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'ชื่อกิจกรรม *',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อกิจกรรม' : null,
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

            // สถานที่
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'สถานที่',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // รูปภาพ
            _ImagePickerField(
              imageFile: _imageFile,
              onTap: _pickImage,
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

class _ImagePickerField extends StatelessWidget {
  final File? imageFile;
  final VoidCallback onTap;

  const _ImagePickerField({required this.imageFile, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('รูปภาพหลักฐาน',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 160,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey.shade50,
            ),
            child: imageFile != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(imageFile!, fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                          size: 40, color: AppTheme.primary.withOpacity(0.6)),
                      const SizedBox(height: 8),
                      Text('แตะเพื่อเลือกรูปภาพ',
                          style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
