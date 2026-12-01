import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';

class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key});

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _matriculeCtrl = TextEditingController();
  int? _selectedClassId;
  bool _isEditing = false;
  bool _initialized = false;
  Map<String, dynamic>? _existingStudent;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectorProvider>().loadClasses();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && args['editing'] == true) {
      _isEditing = true;
      _existingStudent = args['student'];
      final user = _existingStudent?['user'] as Map<String, dynamic>? ?? {};
      _nameCtrl.text = _existingStudent?['name'] ?? user['name'] ?? '';
      _emailCtrl.text = _existingStudent?['email'] ?? user['email'] ?? '';
      _phoneCtrl.text = _existingStudent?['phone'] ?? user['phone'] ?? '';
      _matriculeCtrl.text = _existingStudent?['student_number'] ?? _existingStudent?['matricule'] ?? '';
      _selectedClassId = _existingStudent?['current_class']?['id'] as int?;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    _matriculeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final provider = context.read<DirectorProvider>();

    final matricule = _matriculeCtrl.text.trim();
    final data = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      if (!_isEditing || _passwordCtrl.text.isNotEmpty) 'password': _passwordCtrl.text,
      'phone': _phoneCtrl.text.trim(),
      'student_number': matricule,
      'matricule': matricule,
      'class_id': _selectedClassId,
    };

    bool success;
    if (_isEditing) {
      final studentId = (_existingStudent?['id'] ?? _existingStudent?['user']?['id']) as int? ?? 0;
      success = await provider.updateStudent(studentId, data);
    } else {
      success = await provider.createStudent(data);
    }

    setState(() => _isSubmitting = false);
    if (!mounted) return;

    if (success) {
      await provider.loadClasses();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Étudiant mis à jour' : 'Étudiant créé avec succès'),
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
      appBar: AppBar(title: Text(_isEditing ? 'Modifier l\'étudiant' : 'Nouvel étudiant')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildField(_nameCtrl, 'Nom complet *', Icons.person_outline, (v) {
                if (v == null || v.isEmpty) return 'Nom obligatoire';
                return null;
              }),
              const SizedBox(height: 14),
              _buildField(_emailCtrl, 'Email *', Icons.email_outlined, (v) {
                if (v == null || v.isEmpty) return 'Email obligatoire';
                if (!v.contains('@')) return 'Email invalide';
                return null;
              }, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 14),
              _buildField(
                _passwordCtrl,
                _isEditing ? 'Nouveau mot de passe (laisser vide si inchangé)' : 'Mot de passe *',
                Icons.lock_outline,
                (v) {
                  if (!_isEditing && (v == null || v.isEmpty)) return 'Mot de passe obligatoire';
                  if (v != null && v.isNotEmpty && v.length < 6) return 'Minimum 6 caractères';
                  return null;
                },
                obscure: true,
              ),
              const SizedBox(height: 14),
              _buildField(_phoneCtrl, 'Téléphone', Icons.phone_outlined, null, keyboardType: TextInputType.phone),
              const SizedBox(height: 14),
              _buildField(_matriculeCtrl, 'Numéro matricule *', Icons.badge_outlined, (v) {
                if (v == null || v.trim().isEmpty) return 'Matricule obligatoire';
                return null;
              }),
              const SizedBox(height: 14),
              Consumer<DirectorProvider>(
                builder: (context, directorProv, _) {
                  final classes = directorProv.classes;
                  // Vérifier si la classe sélectionnée existe toujours dans la liste
                  final isValidSelection = _selectedClassId == null || classes.any((c) => c.id == _selectedClassId);
                  final effectiveVal = isValidSelection ? _selectedClassId : null;

                  return DropdownButtonFormField<int?>(
                    value: effectiveVal,
                    decoration: const InputDecoration(
                      labelText: 'Affecter à une classe',
                      prefixIcon: Icon(Icons.class_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Aucune classe (Non affecté)'),
                      ),
                      ...classes.map(
                        (c) => DropdownMenuItem<int?>(
                          value: c.id,
                          child: Text('${c.name} (${c.level})'),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedClassId = val);
                    },
                  );
                },
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Icon(_isEditing ? Icons.save_outlined : Icons.person_add_outlined),
                  label: Text(_isEditing ? 'Enregistrer les modifications' : 'Créer l\'étudiant'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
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
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      validator: validator,
    );
  }
}
