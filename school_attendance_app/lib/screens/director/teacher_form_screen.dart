import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';

class TeacherFormScreen extends StatefulWidget {
  const TeacherFormScreen({super.key});

  @override
  State<TeacherFormScreen> createState() => _TeacherFormScreenState();
}

class _TeacherFormScreenState extends State<TeacherFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  final _teacherNumberCtrl = TextEditingController();
  bool _isEditing = false;
  Map<String, dynamic>? _existingTeacher;
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && args['editing'] == true) {
      _isEditing = true;
      _existingTeacher = args['teacher'];
      final user = _existingTeacher?['user'] as Map<String, dynamic>? ?? {};
      _nameCtrl.text = _existingTeacher?['name'] ?? user['name'] ?? '';
      _emailCtrl.text = _existingTeacher?['email'] ?? user['email'] ?? '';
      _phoneCtrl.text = _existingTeacher?['phone'] ?? user['phone'] ?? '';
      _deptCtrl.text = _existingTeacher?['specialty'] ?? _existingTeacher?['department'] ?? '';
      _teacherNumberCtrl.text = _existingTeacher?['teacher_number'] ?? _existingTeacher?['matricule'] ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    _deptCtrl.dispose();
    _teacherNumberCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final provider = context.read<DirectorProvider>();

    final matricule = _teacherNumberCtrl.text.trim();
    final specialty = _deptCtrl.text.trim();
    final data = {
      'name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      if (!_isEditing || _passwordCtrl.text.isNotEmpty) 'password': _passwordCtrl.text,
      'phone': _phoneCtrl.text.trim(),
      'teacher_number': matricule,
      'specialty': specialty,
      'department': specialty,
    };

    bool success;
    if (_isEditing) {
      final teacherId = (_existingTeacher?['id'] ?? _existingTeacher?['user']?['id']) as int? ?? 0;
      success = await provider.updateTeacher(teacherId, data);
    } else {
      success = await provider.createTeacher(data);
    }

    setState(() => _isSubmitting = false);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Enseignant mis à jour' : 'Enseignant créé avec succès'),
          backgroundColor: AppConstants.statusPresent,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Erreur'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Modifier l\'enseignant' : 'Nouvel enseignant')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _field(_nameCtrl, 'Nom complet *', Icons.person_outline, (v) => v!.isEmpty ? 'Obligatoire' : null),
              const SizedBox(height: 14),
              _field(_emailCtrl, 'Email *', Icons.email_outlined, (v) {
                if (v!.isEmpty) return 'Obligatoire';
                if (!v.contains('@')) return 'Email invalide';
                return null;
              }, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 14),
              _field(
                _passwordCtrl,
                _isEditing ? 'Nouveau mot de passe (optionnel)' : 'Mot de passe *',
                Icons.lock_outline,
                (v) {
                  if (!_isEditing && v!.isEmpty) return 'Obligatoire';
                  if (v!.isNotEmpty && v.length < 6) return 'Min 6 caractères';
                  return null;
                },
                obscure: true,
              ),
              const SizedBox(height: 14),
              _field(_phoneCtrl, 'Téléphone', Icons.phone_outlined, null, keyboardType: TextInputType.phone),
              const SizedBox(height: 14),
              _field(_teacherNumberCtrl, 'Numéro matricule *', Icons.badge_outlined, (v) => v == null || v.trim().isEmpty ? 'Matricule obligatoire' : null),
              const SizedBox(height: 14),
              _field(_deptCtrl, 'Spécialité / Département', Icons.business_outlined, null),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Icon(_isEditing ? Icons.save_outlined : Icons.person_add_outlined),
                  label: Text(_isEditing ? 'Enregistrer' : 'Créer l\'enseignant'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon,
    String? Function(String?)? validator, {
    TextInputType keyboardType = TextInputType.text,
    bool obscure = false,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      obscureText: obscure,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: validator,
    );
  }
}
