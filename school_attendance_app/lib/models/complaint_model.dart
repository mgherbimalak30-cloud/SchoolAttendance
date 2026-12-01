class ComplaintAttachmentModel {
  final int id;
  final String originalFilename;
  final String mimeType;
  final int fileSize;
  final String downloadUrl;

  ComplaintAttachmentModel({
    required this.id,
    required this.originalFilename,
    required this.mimeType,
    required this.fileSize,
    required this.downloadUrl,
  });

  factory ComplaintAttachmentModel.fromJson(Map<String, dynamic> json) {
    return ComplaintAttachmentModel(
      id: json['id'] ?? 0,
      originalFilename: json['original_filename'] ?? 'document',
      mimeType: json['mime_type'] ?? 'application/pdf',
      fileSize: json['file_size'] ?? 0,
      downloadUrl: json['download_url'] ?? '',
    );
  }
}

class ComplaintModel {
  final int id;
  final int attendanceRecordId;
  final String subject;
  final String description;
  final String status; // EN_ATTENTE, ACCEPTEE, REFUSEE
  final String? teacherComment;
  final String? directorDecision;
  final String? resolvedAt;
  final String? createdAt;
  final Map<String, dynamic>? attendanceRecord;
  final Map<String, dynamic>? student;
  final List<ComplaintAttachmentModel> attachments;

  ComplaintModel({
    required this.id,
    required this.attendanceRecordId,
    required this.subject,
    required this.description,
    required this.status,
    this.teacherComment,
    this.directorDecision,
    this.resolvedAt,
    this.createdAt,
    this.attendanceRecord,
    this.student,
    required this.attachments,
  });

  factory ComplaintModel.fromJson(Map<String, dynamic> json) {
    var rawAttachments = json['attachments'] as List? ?? [];
    List<ComplaintAttachmentModel> parsedAttachments = rawAttachments
        .map((item) => ComplaintAttachmentModel.fromJson(item))
        .toList();

    return ComplaintModel(
      id: json['id'] ?? 0,
      attendanceRecordId: json['attendance_record_id'] ?? 0,
      subject: json['subject'] ?? '',
      description: json['description'] ?? '',
      status: json['status'] ?? 'EN_ATTENTE',
      teacherComment: json['teacher_comment'],
      directorDecision: json['director_decision'],
      resolvedAt: json['resolved_at'],
      createdAt: json['created_at'],
      attendanceRecord: json['attendance_record'],
      student: json['student'],
      attachments: parsedAttachments,
    );
  }

  bool get isPending => status == 'EN_ATTENTE';
  bool get isAccepted => status == 'ACCEPTEE';
  bool get isRefused => status == 'REFUSEE';

  String get statusDisplay {
    switch (status) {
      case 'EN_ATTENTE':
        return 'En attente';
      case 'ACCEPTEE':
        return 'Acceptée';
      case 'REFUSEE':
        return 'Rejetée';
      default:
        return status;
    }
  }
}
