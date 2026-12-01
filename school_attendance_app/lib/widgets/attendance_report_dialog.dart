import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/constants.dart';
import '../providers/director_provider.dart';
import '../providers/teacher_provider.dart';
import '../models/attendance_report_model.dart';
import '../services/report_service.dart';

class AttendanceReportDialog extends StatefulWidget {
  final bool isTeacher;
  final int? initialClassId;
  final int? initialSessionId;
  final String? initialClassName;
  final ReportService? reportService;

  const AttendanceReportDialog({
    super.key,
    required this.isTeacher,
    this.initialClassId,
    this.initialSessionId,
    this.initialClassName,
    this.reportService,
  });

  static Future<void> show(
    BuildContext context, {
    required bool isTeacher,
    int? initialClassId,
    int? initialSessionId,
    String? initialClassName,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => AttendanceReportDialog(
        isTeacher: isTeacher,
        initialClassId: initialClassId,
        initialSessionId: initialSessionId,
        initialClassName: initialClassName,
      ),
    );
  }

  @override
  State<AttendanceReportDialog> createState() => _AttendanceReportDialogState();
}

class _AttendanceReportDialogState extends State<AttendanceReportDialog> {
  late final ReportService _reportService = widget.reportService ?? ReportService();

  late int? _selectedClassId;
  String _periodType = 'year'; // 'year', 'month', 'custom'
  late String _selectedMonth;
  DateTime? _startDate;
  DateTime? _endDate;

  bool _isLoadingPreview = false;
  bool _isDownloading = false;
  AttendanceReportData? _previewData;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedClassId = widget.initialClassId;
    final now = DateTime.now();
    _selectedMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.isTeacher) {
        final tp = context.read<TeacherProvider>();
        if (tp.courses.isEmpty) tp.loadCourses();
        if (_selectedClassId == null && tp.teacherClasses.isNotEmpty) {
          setState(() => _selectedClassId = tp.teacherClasses.first.id);
        }
      } else {
        final dp = context.read<DirectorProvider>();
        if (dp.classes.isEmpty) dp.loadClasses();
        if (_selectedClassId == null && dp.classes.isNotEmpty) {
          setState(() => _selectedClassId = dp.classes.first.id);
        }
      }
      _loadPreview();
    });
  }

  Future<void> _loadPreview() async {
    if (_selectedClassId == null) return;

    setState(() {
      _isLoadingPreview = true;
      _errorMessage = null;
    });

    try {
      final data = await _reportService.getAttendanceReportPreview(
        isTeacher: widget.isTeacher,
        classId: _selectedClassId,
        month: _periodType == 'month' ? _selectedMonth : null,
        startDate: _periodType == 'custom' && _startDate != null ? _startDate!.toIso8601String().substring(0, 10) : null,
        endDate: _periodType == 'custom' && _endDate != null ? _endDate!.toIso8601String().substring(0, 10) : null,
        sessionId: widget.initialSessionId,
      );

      if (mounted) {
        setState(() {
          _previewData = data;
          _isLoadingPreview = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoadingPreview = false;
        });
      }
    }
  }

  Future<void> _export(String format) async {
    if (_selectedClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une classe.')),
      );
      return;
    }

    setState(() => _isDownloading = true);

    try {
      final bytes = await _reportService.downloadAttendanceReport(
        isTeacher: widget.isTeacher,
        classId: _selectedClassId,
        month: _periodType == 'month' ? _selectedMonth : null,
        startDate: _periodType == 'custom' && _startDate != null ? _startDate!.toIso8601String().substring(0, 10) : null,
        endDate: _periodType == 'custom' && _endDate != null ? _endDate!.toIso8601String().substring(0, 10) : null,
        sessionId: widget.initialSessionId,
        format: format,
      );

      final extension = format == 'excel' ? 'xls' : format;
      final classLabel = _previewData?.className.replaceAll(' ', '_') ?? 'classe';
      final fileName = 'rapport_assiduite_${classLabel}_${DateTime.now().millisecondsSinceEpoch}.$extension';

      final savedPath = await _reportService.saveReportFile(bytes, fileName);

      if (!mounted) return;
      setState(() => _isDownloading = false);

      if (savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Rapport exporté avec succès !\n$savedPath'),
            backgroundColor: AppConstants.statusPresent,
            duration: const Duration(seconds: 4),
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Téléchargement terminé.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDownloading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'exportation : $e'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> availableClasses = [];
    if (widget.isTeacher) {
      final teacherClasses = context.watch<TeacherProvider>().teacherClasses;
      for (final c in teacherClasses) {
        availableClasses.add({'id': c.id, 'name': '${c.name} (${c.level})'});
      }
    } else {
      final directorClasses = context.watch<DirectorProvider>().classes;
      for (final c in directorClasses) {
        availableClasses.add({'id': c.id, 'name': '${c.name} (${c.level})'});
      }
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 620,
        constraints: const BoxConstraints(maxHeight: 700),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Titre & En-tête
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.download_for_offline_outlined, color: AppConstants.primaryColor, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Exporter le rapport d\'assiduité',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        widget.isTeacher
                            ? 'Rapports de vos classes affectées'
                            : 'Supervision globale de l\'établissement',
                        style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const Divider(height: 24),

            // Contenu défilant
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Sélection de la classe
                    const Text('Classe concernée', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    availableClasses.isEmpty
                        ? const Text('Aucune classe disponible', style: TextStyle(color: AppConstants.textSecondary, fontSize: 13))
                        : Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                isExpanded: true,
                                value: _selectedClassId ?? (availableClasses.isNotEmpty ? availableClasses.first['id'] as int : null),
                                items: availableClasses.map((c) {
                                  return DropdownMenuItem<int>(
                                    value: c['id'] as int,
                                    child: Text(c['name'] as String, style: const TextStyle(fontSize: 13)),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() => _selectedClassId = val);
                                  _loadPreview();
                                },
                              ),
                            ),
                          ),
                    const SizedBox(height: 16),

                    // 2. Filtre de période
                    const Text('Période du rapport', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Année complète', style: TextStyle(fontSize: 12)),
                          selected: _periodType == 'year',
                          onSelected: (val) {
                            if (val) {
                              setState(() => _periodType = 'year');
                              _loadPreview();
                            }
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Mois en cours', style: TextStyle(fontSize: 12)),
                          selected: _periodType == 'month',
                          onSelected: (val) {
                            if (val) {
                              setState(() => _periodType = 'month');
                              _loadPreview();
                            }
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Période spécifique', style: TextStyle(fontSize: 12)),
                          selected: _periodType == 'custom',
                          onSelected: (val) {
                            if (val) {
                              setState(() => _periodType = 'custom');
                            }
                          },
                        ),
                      ],
                    ),

                    if (_periodType == 'custom') ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final d = await showDatePicker(
                                  context: context,
                                  initialDate: _startDate ?? DateTime.now().subtract(const Duration(days: 30)),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2030),
                                );
                                if (d != null) {
                                  setState(() => _startDate = d);
                                  if (_endDate != null) _loadPreview();
                                }
                              },
                              icon: const Icon(Icons.calendar_today, size: 14),
                              label: Text(
                                _startDate != null ? _startDate!.toIso8601String().substring(0, 10) : 'Date début',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final d = await showDatePicker(
                                  context: context,
                                  initialDate: _endDate ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2030),
                                );
                                if (d != null) {
                                  setState(() => _endDate = d);
                                  if (_startDate != null) _loadPreview();
                                }
                              },
                              icon: const Icon(Icons.calendar_today, size: 14),
                              label: Text(
                                _endDate != null ? _endDate!.toIso8601String().substring(0, 10) : 'Date fin',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 20),

                    // 3. Aperçu en direct
                    const Text('Aperçu des données', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    if (_isLoadingPreview)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(color: AppConstants.primaryColor),
                        ),
                      )
                    else if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppConstants.statusAbsent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(_errorMessage!, style: const TextStyle(color: AppConstants.statusAbsent, fontSize: 12)),
                      )
                    else if (_previewData != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppConstants.surfaceColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _previewData!.className,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppConstants.statusPresent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Taux : ${_previewData!.summary.globalAttendanceRate}%',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppConstants.statusPresent,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${_previewData!.summary.totalStudents} étudiants • ${_previewData!.summary.totalSessions} séances',
                                  style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                                ),
                                Text(
                                  '${_previewData!.summary.totalPresents}P / ${_previewData!.summary.totalAbsences}A / ${_previewData!.summary.totalLates}R',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const Divider(height: 24),

            // Boutons d'exportation
            if (_isDownloading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 12),
                      Text('Génération et téléchargement du rapport en cours...'),
                    ],
                  ),
                ),
              )
            else
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Fermer'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _export('csv'),
                    icon: const Icon(Icons.table_rows_outlined, size: 16),
                    label: const Text('CSV'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _export('excel'),
                    icon: const Icon(Icons.table_chart, size: 16, color: Colors.white),
                    label: const Text('Excel (.xls)', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF107C41), // Vert Excel
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _export('pdf'),
                    icon: const Icon(Icons.picture_as_pdf, size: 16, color: Colors.white),
                    label: const Text('PDF', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626), // Rouge PDF
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
