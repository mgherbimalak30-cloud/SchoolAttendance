import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/student_provider.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../models/session_model.dart';

class DeclareAbsenceScreen extends StatefulWidget {
  const DeclareAbsenceScreen({super.key});

  @override
  State<DeclareAbsenceScreen> createState() => _DeclareAbsenceScreenState();
}

class _DeclareAbsenceScreenState extends State<DeclareAbsenceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController();
  SessionModel? _selectedSession;
  bool _isSubmitting = false;
  bool _initializedFromArgs = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentProvider>().loadTimetable(status: 'PLANIFIEE');
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedFromArgs) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is SessionModel) {
        _selectedSession = arg;
      }
      _initializedFromArgs = true;
    }
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSession == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une séance')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final success = await context.read<StudentProvider>().declareAbsence(
      _selectedSession!.id,
      _reasonCtrl.text.trim(),
    );
    setState(() => _isSubmitting = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Absence déclarée avec succès'),
          backgroundColor: AppConstants.statusPresent,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<StudentProvider>().errorMessage ?? 'Erreur lors de la déclaration'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudentProvider>();
    final sessions = provider.timetable;

    return Scaffold(
      appBar: AppBar(title: const Text('Déclarer une absence')),
      body: LoadingOverlay(
        isLoading: _isSubmitting,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryColor.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppConstants.primaryColor.withOpacity(0.2)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: AppConstants.primaryColor, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Signalez votre absence avant ou pendant la séance. L\'enseignant pourra la confirmer.',
                          style: TextStyle(fontSize: 13, color: AppConstants.primaryColor),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Sélection séance
                const Text(
                  'Séance concernée *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (ctx) {
                    final dropdownSessions = List<SessionModel>.from(sessions);
                    SessionModel? effectiveValue;
                    if (_selectedSession != null) {
                      final matchIdx = dropdownSessions.indexWhere((s) => s.id == _selectedSession!.id);
                      if (matchIdx != -1) {
                        effectiveValue = dropdownSessions[matchIdx];
                      } else {
                        dropdownSessions.insert(0, _selectedSession!);
                        effectiveValue = _selectedSession;
                      }
                    }

                    if (provider.isLoading && dropdownSessions.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (dropdownSessions.isEmpty) {
                      return const EmptyState(
                        message: 'Aucune séance planifiée disponible',
                        icon: Icons.calendar_today_outlined,
                      );
                    }

                    return DropdownButtonFormField<SessionModel>(
                      value: effectiveValue,
                      isExpanded: true,
                      decoration: const InputDecoration(hintText: 'Choisissez une séance'),
                      items: dropdownSessions.map((s) {
                        return DropdownMenuItem<SessionModel>(
                          value: s,
                          child: Text(
                            '${s.subject?.name ?? 'Séance'} - ${s.date} ${s.startTime}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedSession = val),
                      validator: (val) => val == null ? 'Séance obligatoire' : null,
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Motif
                const Text(
                  'Motif de l\'absence *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _reasonCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Expliquez la raison de votre absence...',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Le motif est obligatoire';
                    if (val.trim().length < 10) return 'Minimum 10 caractères';
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                // Bouton
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Soumettre la déclaration'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
