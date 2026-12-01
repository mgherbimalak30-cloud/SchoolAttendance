import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../utils/constants.dart';
import '../../utils/date_formatter.dart';
import '../../providers/teacher_provider.dart';
import '../../models/session_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/session_card.dart';
import '../../widgets/session_detail_sheet.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/attendance_report_dialog.dart';

class TeacherSessionsScreen extends StatefulWidget {
  const TeacherSessionsScreen({super.key});

  @override
  State<TeacherSessionsScreen> createState() => _TeacherSessionsScreenState();
}

class _TeacherSessionsScreenState extends State<TeacherSessionsScreen> {
  late DateTime _selectedDay;
  late DateTime _weekStart;
  bool _viewFullWeek = false;
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDay = DateTime(now.year, now.month, now.day);
    _weekStart = _getMonday(_selectedDay);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSessions();
    });
  }

  DateTime _getMonday(DateTime date) {
    return DateTime(date.year, date.month, date.day).subtract(Duration(days: date.weekday - 1));
  }

  String _formatDateParam(DateTime d) {
    return DateFormat('yyyy-MM-dd').format(d);
  }

  void _loadSessions() {
    final endDate = _weekStart.add(const Duration(days: 6));
    context.read<TeacherProvider>().loadSessions(
      startDate: _formatDateParam(_weekStart),
      endDate: _formatDateParam(endDate),
      status: _selectedStatus,
    );
  }

  void _changeWeek(int dayOffset) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: dayOffset));
      _selectedDay = _weekStart;
    });
    _loadSessions();
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _selectedDay = DateTime(now.year, now.month, now.day);
      _weekStart = _getMonday(_selectedDay);
    });
    _loadSessions();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final allSessions = provider.sessions;

    final selectedDayStr = _formatDateParam(_selectedDay);
    final filteredSessions = _viewFullWeek
        ? allSessions
        : allSessions.where((s) => s.date == selectedDayStr).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emploi du temps & Séances'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_for_offline_outlined),
            tooltip: 'Exporter le rapport d\'assiduité (PDF/Excel)',
            onPressed: () => AttendanceReportDialog.show(context, isTeacher: true),
          ),
          TextButton.icon(
            onPressed: _goToToday,
            icon: const Icon(Icons.today, size: 18, color: AppConstants.accentColor),
            label: const Text(
              'Aujourd\'hui',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppConstants.accentColor),
            ),
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && allSessions.isEmpty,
        child: Column(
          children: [
            // Barre de navigation semaine
            _buildWeekHeader(),

            // Sélecteur horizontal de jours (Lun - Sam)
            _buildDaysBar(allSessions),

            // Filtres (Vue semaine & Statut)
            _buildFiltersBar(),

            // Liste des séances
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _loadSessions(),
                child: provider.errorMessage != null && allSessions.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline, size: 48, color: AppConstants.statusAbsent),
                              const SizedBox(height: 12),
                              Text(
                                provider.errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppConstants.textSecondary),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _loadSessions,
                                child: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filteredSessions.isEmpty && !provider.isLoading
                        ? EmptyState(
                            message: _viewFullWeek
                                ? 'Aucune séance programmée cette semaine'
                                : 'Aucune séance le ${DateFormat('EEEE d MMMM', 'fr_FR').format(_selectedDay)}',
                            icon: Icons.calendar_month_outlined,
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: filteredSessions.length,
                            itemBuilder: (ctx, i) {
                              final session = filteredSessions[i];
                              return SessionCard(
                                session: session,
                                onTap: () => SessionDetailSheet.show(
                                  context,
                                  session: session,
                                  isTeacher: true,
                                  onActionCompleted: _loadSessions,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.people_outline, size: 20, color: AppConstants.textSecondary),
                                      tooltip: 'Feuille d\'appel',
                                      onPressed: () => Navigator.of(context).pushNamed(
                                        AppRoutes.teacherRoster,
                                        arguments: session,
                                      ),
                                    ),
                                    if (session.isPlanned)
                                      ElevatedButton(
                                        onPressed: () => Navigator.of(context).pushNamed(
                                          AppRoutes.teacherAttendanceTaking,
                                          arguments: session,
                                        ).then((_) => _loadSessions()),
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          backgroundColor: AppConstants.accentColor,
                                          minimumSize: const Size(70, 30),
                                        ),
                                        child: const Text('Appel', style: TextStyle(fontSize: 11)),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekHeader() {
    final weekEnd = _weekStart.add(const Duration(days: 5));
    final startStr = DateFormat('d MMM', 'fr_FR').format(_weekStart);
    final endStr = DateFormat('d MMM yyyy', 'fr_FR').format(weekEnd);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Semaine précédente',
            onPressed: () => _changeWeek(-7),
          ),
          Row(
            children: [
              const Icon(Icons.calendar_month, size: 18, color: AppConstants.accentColor),
              const SizedBox(width: 8),
              Text(
                'Semaine du $startStr au $endStr',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Semaine suivante',
            onPressed: () => _changeWeek(7),
          ),
        ],
      ),
    );
  }

  Widget _buildDaysBar(List<SessionModel> sessions) {
    final days = List.generate(6, (i) => _weekStart.add(Duration(days: i)));

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: days.map((day) {
          final isSelected = !_viewFullWeek &&
              _selectedDay.year == day.year &&
              _selectedDay.month == day.month &&
              _selectedDay.day == day.day;

          final dayStr = _formatDateParam(day);
          final sessionsCount = sessions.where((s) => s.date == dayStr).length;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedDay = day;
                  _viewFullWeek = false;
                });
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppConstants.accentColor : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppConstants.accentColor : Colors.grey.shade200,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      DateFormatter.formatDayShort(day),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white70 : AppConstants.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      day.day.toString(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : AppConstants.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: sessionsCount > 0
                            ? (isSelected ? Colors.white : AppConstants.accentColor)
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFiltersBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('Toute la semaine'),
            selected: _viewFullWeek,
            onSelected: (val) {
              setState(() => _viewFullWeek = val);
            },
            selectedColor: AppConstants.accentColor.withOpacity(0.15),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _viewFullWeek ? AppConstants.accentColor : AppConstants.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          const VerticalDivider(width: 16),
          _buildStatusChip('Toutes', null),
          _buildStatusChip('Planifiées', 'PLANIFIEE'),
          _buildStatusChip('Effectuées', 'EFFECTUEE'),
          _buildStatusChip('Annulées', 'ANNULEE'),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String label, String? status) {
    final isSelected = _selectedStatus == status;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (val) {
          setState(() => _selectedStatus = status);
          _loadSessions();
        },
        selectedColor: AppConstants.accentColor,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : AppConstants.textPrimary,
        ),
      ),
    );
  }
}
