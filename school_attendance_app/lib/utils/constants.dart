import 'package:flutter/material.dart';

class AppConstants {
  // Base API URL
  // Utiliser 10.0.2.2 pour l'émulateur Android, localhost ou 127.0.0.1 pour Windows/Web/iOS
  static const String defaultBaseUrl = 'http://127.0.0.1:8000/api';
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:8000/api';

  // Storage Keys
  static const String tokenKey = 'school_attendance_token';
  static const String userKey = 'school_attendance_user';
  static const String roleKey = 'school_attendance_role';
  static const String baseUrlKey = 'school_attendance_base_url';

  // Rôles
  static const String roleStudent = 'etudiant';
  static const String roleTeacher = 'enseignant';
  static const String roleDirector = 'directeur';

  // Couleurs de l'application
  static const Color primaryColor = Color(0xFF1E3A8A); // Bleu nuit profond / académique
  static const Color primaryLight = Color(0xFF3B82F6); // Bleu vif
  static const Color accentColor = Color(0xFF0D9488); // Sarcelle / Émeraude élégant
  static const Color secondaryColor = Color(0xFF6366F1); // Indigo
  static const Color surfaceColor = Color(0xFFF8FAFC); // Fond gris très clair
  static const Color cardColor = Colors.white;
  static const Color textPrimary = Color(0xFF0F172A); // Texte sombre ardoise
  static const Color textSecondary = Color(0xFF64748B); // Gris neutre
  static const Color dividerColor = Color(0xFFE2E8F0);

  // Couleurs de statut d'assiduité
  static const Color statusPresent = Color(0xFF10B981); // Vert
  static const Color statusAbsent = Color(0xFFEF4444); // Rouge
  static const Color statusLate = Color(0xFFF59E0B); // Orange ambré
  static const Color statusPending = Color(0xFF8B5CF6); // Violet

  // Couleurs de statut de séance
  static const Color sessionPlanned = Color(0xFF3B82F6); // Bleu
  static const Color sessionCompleted = Color(0xFF10B981); // Vert
  static const Color sessionCancelled = Color(0xFF94A3B8); // Gris
}
