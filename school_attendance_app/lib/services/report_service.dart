import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../models/attendance_report_model.dart';
import 'api_service.dart';

class ReportService {
  final ApiService _api = ApiService();

  /// Récupère l'aperçu JSON du rapport d'assiduité
  Future<AttendanceReportData> getAttendanceReportPreview({
    required bool isTeacher,
    int? classId,
    String? month,
    String? startDate,
    String? endDate,
    int? sessionId,
  }) async {
    final prefix = isTeacher ? '/teacher' : '/director';
    final queryParams = <String, dynamic>{};
    if (classId != null) queryParams['class_id'] = classId;
    if (month != null && month.isNotEmpty) queryParams['month'] = month;
    if (startDate != null && startDate.isNotEmpty) queryParams['start_date'] = startDate;
    if (endDate != null && endDate.isNotEmpty) queryParams['end_date'] = endDate;
    if (sessionId != null) queryParams['session_id'] = sessionId;

    final response = await _api.client.get('$prefix/reports/attendance', queryParameters: queryParams);
    return AttendanceReportData.fromJson(response.data['data']);
  }

  /// Télécharge le fichier binaire du rapport (PDF, Excel ou CSV)
  Future<Uint8List> downloadAttendanceReport({
    required bool isTeacher,
    int? classId,
    String? month,
    String? startDate,
    String? endDate,
    int? sessionId,
    String format = 'pdf',
  }) async {
    final prefix = isTeacher ? '/teacher' : '/director';
    final queryParams = <String, dynamic>{
      'format': format,
    };
    if (classId != null) queryParams['class_id'] = classId;
    if (month != null && month.isNotEmpty) queryParams['month'] = month;
    if (startDate != null && startDate.isNotEmpty) queryParams['start_date'] = startDate;
    if (endDate != null && endDate.isNotEmpty) queryParams['end_date'] = endDate;
    if (sessionId != null) queryParams['session_id'] = sessionId;

    final response = await _api.client.get<List<int>>(
      '$prefix/reports/attendance/export',
      queryParameters: queryParams,
      options: Options(responseType: ResponseType.bytes),
    );

    return Uint8List.fromList(response.data!);
  }

  /// Enregistre le fichier sur l'appareil (Desktop Windows & Mobile)
  Future<String?> saveReportFile(Uint8List bytes, String fileName) async {
    try {
      // Sur Desktop (Windows) ou Mobile avec sélecteur de fichier
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Enregistrer le rapport d\'assiduité',
        fileName: fileName,
        bytes: bytes,
      );

      if (savedUri != null) {
        return savedUri.toFilePath();
      }

      // Si le sélecteur a été annulé mais qu'on a un répertoire par défaut sous Windows
      if (Platform.isWindows) {
        final userProfile = Platform.environment['USERPROFILE'] ?? 'C:\\Users\\Public';
        final defaultDir = Directory('$userProfile\\Downloads');
        final targetPath = defaultDir.existsSync()
            ? '${defaultDir.path}\\$fileName'
            : '$userProfile\\$fileName';
        final file = File(targetPath);
        await file.writeAsBytes(bytes);
        return targetPath;
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de l\'enregistrement du fichier : $e');
      }
      return null;
    }
  }
}
