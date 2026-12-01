# SchoolAttendance — Plateforme de Gestion des Absences Scolaires

Plateforme centralisée et traçable de gestion des absences, des classes, des matières, des emplois du temps et des réclamations au sein d'un établissement scolaire.

## Architecture technique

- **Frontend** : Flutter (Dart) — Multiplateforme **Windows Desktop**, **Android** et **Web**, gestion d'état avec `Provider`, client HTTP `Dio`.
- **Backend / API** : **Laravel 12** (PHP), API RESTful sécurisée par **Laravel Sanctum** avec contrôle d'accès par rôle (RBAC : `directeur`, `enseignant`, `etudiant`).
- **Base de données** : **Supabase (PostgreSQL 17)** *(également compatible MySQL)*.
- **Exports** : Génération de rapports d'assiduité en **PDF**, **Excel (`.xlsx`)** et **CSV**.

```text
SchoolAttendance/
├── school_attendance_api/   # Backend API REST Laravel 12 + Migrations + Seeders + Tests PHPUnit
└── school_attendance_app/   # Application Frontend Flutter (Windows Desktop / Android / Web) + Tests Widgets
```

---

## Fonctionnalités principales par rôle

### 1. Espace Directeur
- Tableau de bord global (taux d'assiduité global, par classe et par matière, réclamations en attente).
- Gestion complète des **étudiants** et des **enseignants** (création, modification, recherche, activation/désactivation).
- Gestion complète des **classes** : création, modification, suppression, consultation des étudiants inscrits, **affectation multiple d'étudiants**, **transfert de classe** et retrait (transactions SQL + prévention des doublons).
- Gestion des **matières** et des **affectations pédagogiques** (`teaching_assignments`).
- Gestion de l'**emploi du temps hebdomadaire** (Lundi–Samedi) avec **détection automatique des conflits d'horaires** (classe et enseignant).
- Décision finale sur les **réclamations litigieuses** (consultation des justificatifs PDF/image, approbation → statut `JUSTIFIEE`).
- **Journal d'audit** complet (`audit_logs`) et **exportation PDF / Excel / CSV** des rapports d'assiduité.

### 2. Espace Enseignant
- Consultation de **Mes Classes** (uniquement les classes affectées, avec effectif réel et liste des étudiants).
- Consultation de son **emploi du temps** et de ses **séances**.
- **Prise d'appel** (Présent, Absent, Retard) et correction des présences.
- Examen et validation des **déclarations d'absence** soumises par les étudiants.
- Avis pédagogique sur les **réclamations** de ses étudiants.
- Exportation des rapports d'assiduité pour ses propres classes uniquement.

### 3. Espace Étudiant
- Consultation de son **tableau de bord** et de son **historique d'assiduité**.
- Consultation de l'**emploi du temps** de sa classe uniquement.
- **Déclaration d'absence** à l'avance sur une séance avec motif.
- Soumission de **réclamations** avec dépôt de **justificatif numérique (PDF/image)** et suivi de la décision.

---

## Installation et lancement

### 1. Backend Laravel (`school_attendance_api`)
```bash
cd school_attendance_api
composer install
cp .env.example .env
php artisan key:generate
```

Configurez vos paramètres **Supabase PostgreSQL** (ou MySQL) dans `.env` :
```env
DB_CONNECTION=pgsql
DB_HOST=aws-1-eu-west-1.pooler.supabase.com
DB_PORT=5432
DB_DATABASE=postgres
DB_USERNAME=postgres.<votre-project-ref>
DB_PASSWORD=<votre-mot-de-passe>
DB_SSLMODE=require
```

Exécutez les migrations, le jeu de données initial et lancez le serveur :
```bash
php artisan migrate --seed
php artisan serve --host=0.0.0.0 --port=8000
```

### 2. Frontend Flutter (`school_attendance_app`)
```bash
cd school_attendance_app
flutter pub get

# Lancer sur Windows Desktop
flutter run -d windows

# Ou sur émulateur Android (utilise automatiquement http://10.0.2.2:8000/api)
flutter run -d android

# Compiler l'exécutable Windows Release
flutter build windows --release
```

---

## Comptes de démonstration (`DatabaseSeeder`)

| Rôle | Nom | Email | Mot de passe |
| :--- | :--- | :--- | :--- |
| **Directeur** | Dr. Ahmed Benali | `directeur@schoolattendance.test` | `password` |
| **Enseignant 1** | Prof. Jean Martin | `prof.martin@schoolattendance.test` | `password` |
| **Enseignant 2** | Prof. Sophie Dupont | `prof.dupont@schoolattendance.test` | `password` |
| **Étudiant 1** | Yasmine Idrissi | `yasmine@schoolattendance.test` | `password` |
| **Étudiant 2** | Karim Mansour | `karim@schoolattendance.test` | `password` |

---

## Tests automatisés

- **Backend Laravel** (`php artisan test`) : **114 tests réussis** (authentification Sanctum, RBAC, CRUD classes/matières/étudiants, affectations multiples, détection de conflits d'horaires, workflow réclamations, journal d'audit, exports PDF/Excel/CSV).
- **Frontend Flutter** (`flutter test` & `flutter analyze`) : **25 tests widgets/unitaires réussis**, 0 erreur d'analyse statique.
