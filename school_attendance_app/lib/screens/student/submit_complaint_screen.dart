import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../utils/constants.dart';
import '../../providers/student_provider.dart';
import '../../models/attendance_model.dart';

class SubmitComplaintScreen extends StatefulWidget {
  const SubmitComplaintScreen({super.key});

  @override
  State<SubmitComplaintScreen> createState() => _SubmitComplaintScreenState();
}

class _SubmitComplaintScreenState extends State<SubmitComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _selectedFilePath;
  String? _selectedFileName;
  bool _isSubmitting = false;
  AttendanceModel? _preSelectedRecord;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is AttendanceModel) {
        setState(() => _preSelectedRecord = args);
        // Pré-charger les absences
        context.read<StudentProvider>().loadAttendances(status: 'ABSENT');
      } else {
        context.read<StudentProvider>().loadAttendances(status: 'ABSENT');
      }
    });
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (files.isNotEmpty) {
      setState(() {
        _selectedFilePath = files.first.path;
        _selectedFileName = files.first.name;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<StudentProvider>();
    final records = provider.attendances;

    // Trouver l'enregistrement sélectionné
    AttendanceModel? record = _preSelectedRecord;
    if (record == null && records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun enregistrement d\'absence disponible pour une réclamation.')),
      );
      return;
    }
    if (record == null) record = _selectedAbsenceRecord ?? records.first;

    setState(() => _isSubmitting = true);
    final success = await provider.submitComplaint(
      attendanceRecordId: record.id,
      subject: _subjectCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      filePath: _selectedFilePath,
    );
    setState(() => _isSubmitting = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Réclamation soumise avec succès'),
          backgroundColor: AppConstants.statusPresent,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Erreur lors de la soumission'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
    }
  }

  AttendanceModel? _selectedAbsenceRecord;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudentProvider>();
    final absences = provider.attendances;

    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle réclamation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sélection de l'absence si pas pré-sélectionnée
              if (_preSelectedRecord == null) ...[
                const Text('Absence concernée *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
                if (absences.isEmpty && !provider.isLoading)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppConstants.statusLate.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Aucune absence enregistrée. Vous ne pouvez réclamer que des absences.',
                      style: TextStyle(color: AppConstants.statusLate),
                    ),
                  )
                else
                  DropdownButtonFormField<AttendanceModel>(
                    value: _selectedAbsenceRecord,
                    decoration: const InputDecoration(hintText: 'Choisir une absence'),
                    items: absences.map((r) {
                      final subject = r.session?.subject?.name ?? 'Séance';
                      final date = r.session?.date ?? '';
                      return DropdownMenuItem(
                        value: r,
                        child: Text('$subject - $date', overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedAbsenceRecord = val),
                    validator: (val) => val == null ? 'Sélectionnez une absence' : null,
                  ),
                const SizedBox(height: 20),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryColor.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppConstants.primaryColor),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Réclamation pour : ${_preSelectedRecord!.session?.subject?.name ?? 'Séance'} du ${_preSelectedRecord!.session?.date ?? ''}',
                          style: const TextStyle(color: AppConstants.primaryColor, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Objet
              const Text('Objet de la réclamation *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _subjectCtrl,
                decoration: const InputDecoration(hintText: 'Ex: Erreur d\'enregistrement de présence'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'L\'objet est obligatoire';
                  if (val.trim().length < 5) return 'Minimum 5 caractères';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Description
              const Text('Description *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                maxLines: 5,
                decoration: const InputDecoration(hintText: 'Expliquez en détail votre réclamation...'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'La description est obligatoire';
                  if (val.trim().length < 20) return 'Minimum 20 caractères';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Pièce jointe
              const Text('Justificatif (optionnel)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickFile,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppConstants.dividerColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.attach_file, color: AppConstants.textSecondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedFileName ?? 'Joindre un document (PDF, JPG, PNG)',
                          style: TextStyle(
                            color: _selectedFileName != null
                                ? AppConstants.textPrimary
                                : AppConstants.textSecondary,
                          ),
                        ),
                      ),
                      if (_selectedFileName != null)
                        GestureDetector(
                          onTap: () => setState(() {
                            _selectedFilePath = null;
                            _selectedFileName = null;
                          }),
                          child: const Icon(Icons.close, color: AppConstants.statusAbsent, size: 18),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.send_outlined),
                  label: const Text('Soumettre la réclamation'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
