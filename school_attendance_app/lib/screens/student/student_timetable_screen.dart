import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../utils/constants.dart';
import '../../utils/date_formatter.dart';
import '../../providers/student_provider.dart';
import '../../models/session_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/session_card.dart';
import '../../widgets/session_detail_sheet.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';

class StudentTimetableScreen extends StatefulWidget {
  const StudentTimetableScreen({super.key});

  @override
  State<StudentTimetableScreen> createState() => _StudentTimetableScreenState();
}

class _StudentTimetableScreenState extends State<StudentTimetableScreen> {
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
      _loadTimetable();
    });
  }

  DateTime _getMonday(DateTime date) {
    return DateTime(date.year, date.month, date.day).subtract(Duration(days: date.weekday - 1));
  }

  String _formatDateParam(DateTime d) {
    return DateFormat('yyyy-MM-dd').format(d);
  }

  void _loadTimetable() {
    final endDate = _weekStart.add(const Duration(days: 6));
    context.read<StudentProvider>().loadTimetable(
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
    _loadTimetable();
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _selectedDay = DateTime(now.year, now.month, now.day);
      _weekStart = _getMonday(_selectedDay);
    });
    _loadTimetable();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudentProvider>();
    final allSessions = provider.timetable;

    // Calcul des séances par jour pour la semaine sélectionnée
    final selectedDayStr = _formatDateParam(_selectedDay);
    final filteredSessions = _viewFullWeek
        ? allSessions
        : allSessions.where((s) => s.date == selectedDayStr).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emploi du temps'),
        actions: [
          TextButton.icon(
            onPressed: _goToToday,
            icon: const Icon(Icons.today, size: 18, color: AppConstants.primaryColor),
            label: const Text(
              'Aujourd\'hui',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppConstants.primaryColor),
            ),
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && allSessions.isEmpty,
        child: Column(
          children: [
            // Barre de navigation de semaine
            _buildWeekHeader(),

            // Sélecteur horizontal de jours (Lun - Sam)
            _buildDaysBar(allSessions),

            // Barre de filtres (Vue semaine & statuts)
            _buildFiltersBar(),

            // Contenu principal : liste des séances
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _loadTimetable(),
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
                                onPressed: _loadTimetable,
                                child: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filteredSessions.isEmpty && !provider.isLoading
                        ? EmptyState(
                            message: _viewFullWeek
                                ? 'Aucun cours prévu cette semaine'
                                : 'Aucun cours prévu le ${DateFormat('EEEE d MMMM', 'fr_FR').format(_selectedDay)}',
                            icon: Icons.calendar_today_outlined,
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
                                  isStudent: true,
                                  onActionCompleted: _loadTimetable,
                                ),
                                trailing: session.isPlanned
                                    ? Tooltip(
                                        message: 'Déclarer une absence pour ce cours',
                                        child: InkWell(
                                          onTap: () => Navigator.of(context).pushNamed(
                                            AppRoutes.studentDeclareAbsence,
                                            arguments: session,
                                          ).then((_) => _loadTimetable()),
                                          borderRadius: BorderRadius.circular(8),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: AppConstants.statusAbsent.withOpacity(0.08),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: AppConstants.statusAbsent.withOpacity(0.3)),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.event_busy, size: 14, color: AppConstants.statusAbsent),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Absence',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppConstants.statusAbsent,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                    : null,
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
              const Icon(Icons.date_range, size: 18, color: AppConstants.primaryColor),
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
    // 6 jours de Lundi à Samedi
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
                  color: isSelected ? AppConstants.primaryColor : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppConstants.primaryColor : Colors.grey.shade200,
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
                    // Indicateur de présence de cours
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
          // Bouton bascule semaine entière
          ChoiceChip(
            label: const Text('Toute la semaine'),
            selected: _viewFullWeek,
            onSelected: (val) {
              setState(() => _viewFullWeek = val);
            },
            selectedColor: AppConstants.primaryColor.withOpacity(0.15),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _viewFullWeek ? AppConstants.primaryColor : AppConstants.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          const VerticalDivider(width: 16),
          _buildStatusChip('Tous les statuts', null),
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
          _loadTimetable();
        },
        selectedColor: AppConstants.primaryColor,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : AppConstants.textPrimary,
        ),
      ),
    );
  }
}
