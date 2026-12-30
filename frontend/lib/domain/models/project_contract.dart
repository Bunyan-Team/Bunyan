import 'dart:convert';
import 'dart:typed_data';

/// حالات دورة حياة العقد الإلكتروني الموحّدة مع `chk_contracts_status` في PostgreSQL.
enum ContractStatus {
  pendingBothSignatures,
  awaitingCounterpartySignature,
  active,
  completed,
  mutuallyTerminated,
  disputed,
}

extension ContractStatusX on ContractStatus {
  String get apiValue => switch (this) {
        ContractStatus.pendingBothSignatures => 'pending_both_signatures',
        ContractStatus.awaitingCounterpartySignature =>
          'awaiting_counterparty_signature',
        ContractStatus.active => 'active',
        ContractStatus.completed => 'completed',
        ContractStatus.mutuallyTerminated => 'mutually_terminated',
        ContractStatus.disputed => 'disputed',
      };

  String get label => switch (this) {
        ContractStatus.pendingBothSignatures => 'بانتظار توقيع الطرفين',
        ContractStatus.awaitingCounterpartySignature =>
          'بانتظار توقيع الطرف الثاني',
        ContractStatus.active => 'عقد نشط ومعتمد',
        ContractStatus.completed => 'مكتمل ومغلق',
        ContractStatus.mutuallyTerminated => 'مُنهى باتفاق الطرفين',
        ContractStatus.disputed => 'متوقف لوجود خلاف',
      };

  bool get isPostActivation =>
      this == ContractStatus.active ||
      this == ContractStatus.completed ||
      this == ContractStatus.mutuallyTerminated ||
      this == ContractStatus.disputed;

  static ContractStatus fromApiValue(String? raw) {
    return switch (raw) {
      'pending_both_signatures' || 'pendingBothSignatures' =>
        ContractStatus.pendingBothSignatures,
      'awaiting_counterparty_signature' ||
      'awaitingCounterpartySignature' ||
      'awaiting_owner_signature' ||
      'awaiting_pro_signature' =>
        ContractStatus.awaitingCounterpartySignature,
      'active' => ContractStatus.active,
      'completed' => ContractStatus.completed,
      'mutually_terminated' || 'mutuallyTerminated' =>
        ContractStatus.mutuallyTerminated,
      'disputed' => ContractStatus.disputed,
      _ => ContractStatus.pendingBothSignatures,
    };
  }
}

/// حالات مراحل تنفيذ المشروع الموحّدة مع `chk_stages_status` في PostgreSQL.
enum ProjectStageStatus {
  pending,
  inProgress,
  awaitingHandover,
  correctionRequested,
  accepted,
}

extension ProjectStageStatusX on ProjectStageStatus {
  String get apiValue => switch (this) {
        ProjectStageStatus.pending => 'pending',
        ProjectStageStatus.inProgress => 'in_progress',
        ProjectStageStatus.awaitingHandover => 'awaiting_handover',
        ProjectStageStatus.correctionRequested => 'correction_requested',
        ProjectStageStatus.accepted => 'accepted',
      };

  String get label => switch (this) {
        ProjectStageStatus.pending => 'بانتظار البدء',
        ProjectStageStatus.inProgress => 'قيد التنفيذ',
        ProjectStageStatus.awaitingHandover => 'بانتظار استلام المالك',
        ProjectStageStatus.correctionRequested => 'مطلوب تصحيح',
        ProjectStageStatus.accepted => 'مستلمة ومعتمدة',
      };

  static ProjectStageStatus fromApiValue(String? raw) {
    return switch (raw) {
      'in_progress' || 'inProgress' => ProjectStageStatus.inProgress,
      'awaiting_handover' || 'awaitingHandover' =>
        ProjectStageStatus.awaitingHandover,
      'correction_requested' || 'correctionRequested' =>
        ProjectStageStatus.correctionRequested,
      'accepted' => ProjectStageStatus.accepted,
      _ => ProjectStageStatus.pending,
    };
  }
}

/// أسلوب التوقيع الإلكتروني داخل لوحة التوقيع (`drawn` رسم باللمس أو `typed` كتابة نصية).
enum ContractSignatureMode {
  drawn,
  typed,
}

/// نقطة إحداثيات مُطبَّعة (`0.0 .. 1.0`) لحفظ خطوط التوقيع بشكل مستقل عن مقاس الشاشة.
typedef SignaturePoint = ({double dx, double dy});

/// بيانات توقيع أحد طرفي العقد مع إقرار قراءة الشروط والوقت الرسمي.
class ContractSignatureData {
  const ContractSignatureData({
    required this.signerRole,
    required this.signerName,
    this.identityNumber,
    required this.mode,
    required this.strokes,
    required this.typedText,
    required this.agreedTerms,
    required this.signedAt,
  });

  final String signerRole; // 'owner' | 'provider'
  final String signerName;
  final String? identityNumber;
  final ContractSignatureMode mode;
  final List<List<SignaturePoint>> strokes;
  final String typedText;
  final bool agreedTerms;
  final DateTime signedAt;

  Map<String, dynamic> toJson() => {
        'signerRole': signerRole,
        'signerName': signerName,
        'identityNumber': identityNumber,
        'mode': mode.name,
        'strokes': strokes
            .map(
              (stroke) => stroke
                  .map((p) => <String, double>{'dx': p.dx, 'dy': p.dy})
                  .toList(),
            )
            .toList(),
        'typedText': typedText,
        'agreedTerms': agreedTerms,
        'signedAt': signedAt.toIso8601String(),
      };

  factory ContractSignatureData.fromJson(Map<String, dynamic> json) {
    final rawStrokes = json['strokes'] as List<dynamic>? ?? const [];
    final parsedStrokes = <List<SignaturePoint>>[];
    for (final s in rawStrokes) {
      if (s is List) {
        final pts = <SignaturePoint>[];
        for (final p in s) {
          if (p is Map) {
            pts.add((
              dx: (p['dx'] as num?)?.toDouble() ?? 0.0,
              dy: (p['dy'] as num?)?.toDouble() ?? 0.0,
            ));
          }
        }
        if (pts.isNotEmpty) parsedStrokes.add(pts);
      }
    }

    final modeName = json['mode'] as String? ?? 'drawn';
    return ContractSignatureData(
      signerRole: json['signerRole'] as String? ?? 'owner',
      signerName: json['signerName'] as String? ?? '',
      identityNumber: json['identityNumber'] as String?,
      mode: modeName == 'typed'
          ? ContractSignatureMode.typed
          : ContractSignatureMode.drawn,
      strokes: parsedStrokes,
      typedText: json['typedText'] as String? ?? '',
      agreedTerms: json['agreedTerms'] as bool? ?? true,
      signedAt: DateTime.tryParse(json['signedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// حدث مسجّل في سجل أحداث العقد (`Activity Stream`).
class ContractAuditEvent {
  const ContractAuditEvent({
    required this.id,
    required this.title,
    required this.actorName,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String actorName;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'actorName': actorName,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ContractAuditEvent.fromJson(Map<String, dynamic> json) {
    return ContractAuditEvent(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      actorName: json['actorName'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// نوع تحديث المرحلة التنفيذية المطابق لـ `stage_updates.update_type` في معمارية R2.
enum StageUpdateType {
  progress,
  handoverAccept,
  correctionRequest,
}

extension StageUpdateTypeX on StageUpdateType {
  String get apiValue => switch (this) {
        StageUpdateType.progress => 'progress',
        StageUpdateType.handoverAccept => 'handover_accept',
        StageUpdateType.correctionRequest => 'correction_request',
      };

  String get label => switch (this) {
        StageUpdateType.progress => 'تحديث إنجاز ميداني',
        StageUpdateType.handoverAccept => 'اعتماد استلام المرحلة',
        StageUpdateType.correctionRequest => 'طلب تصحيح وملاحظات',
      };

  static StageUpdateType fromApiValue(String? raw) {
    return switch (raw) {
      'handover_accept' || 'handoverAccept' => StageUpdateType.handoverAccept,
      'correction_request' || 'correctionRequest' =>
        StageUpdateType.correctionRequest,
      _ => StageUpdateType.progress,
    };
  }
}

/// صورة ميدانية مؤرخة مرفقة بتحديث مرحلة (`stage_update_photos`).
class StagePhotoRecord {
  const StagePhotoRecord({
    required this.photoId,
    required this.assetPath,
    required this.caption,
    required this.capturedAt,
  });

  final String photoId;
  final String assetPath;
  final String caption;
  final DateTime capturedAt;

  Map<String, dynamic> toJson() => {
        'photoId': photoId,
        'assetPath': assetPath,
        'caption': caption,
        'capturedAt': capturedAt.toIso8601String(),
      };

  factory StagePhotoRecord.fromJson(Map<String, dynamic> json) {
    return StagePhotoRecord(
      photoId: json['photoId'] as String? ?? '',
      assetPath: json['assetPath'] as String? ?? 'assets/images/cat_contracting.jpg',
      caption: json['caption'] as String? ?? '',
      capturedAt: DateTime.tryParse(json['capturedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// سجل تحديث ميداني أو قرار استلام/تصحيح على مرحلة (`stage_updates`).
class StageUpdateRecord {
  const StageUpdateRecord({
    required this.updateId,
    required this.stageId,
    required this.authorRole,
    required this.authorName,
    required this.updateType,
    required this.progressPercentSnapshot,
    required this.notes,
    this.photos = const <StagePhotoRecord>[],
    required this.createdAt,
  });

  final String updateId;
  final String stageId;
  final String authorRole; // 'owner' | 'pro'
  final String authorName;
  final StageUpdateType updateType;
  final int progressPercentSnapshot;
  final String notes;
  final List<StagePhotoRecord> photos;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'updateId': updateId,
        'stageId': stageId,
        'authorRole': authorRole,
        'authorName': authorName,
        'updateType': updateType.apiValue,
        'progressPercentSnapshot': progressPercentSnapshot,
        'notes': notes,
        'photos': photos.map((p) => p.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory StageUpdateRecord.fromJson(Map<String, dynamic> json) {
    final rawPhotos = json['photos'] as List<dynamic>? ?? const [];
    return StageUpdateRecord(
      updateId: json['updateId'] as String? ?? '',
      stageId: json['stageId'] as String? ?? '',
      authorRole: json['authorRole'] as String? ?? 'pro',
      authorName: json['authorName'] as String? ?? '',
      updateType: StageUpdateTypeX.fromApiValue(json['updateType'] as String?),
      progressPercentSnapshot:
          (json['progressPercentSnapshot'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String? ?? '',
      photos: rawPhotos
          .whereType<Map<String, dynamic>>()
          .map(StagePhotoRecord.fromJson)
          .toList(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// حالات ملحق التغيير بعد توقيع العقد (`change_agreements.status`).
enum ChangeAgreementStatus {
  pendingCounterparty,
  approved,
  rejected,
}

extension ChangeAgreementStatusX on ChangeAgreementStatus {
  String get apiValue => switch (this) {
        ChangeAgreementStatus.pendingCounterparty => 'pending_counterparty',
        ChangeAgreementStatus.approved => 'approved',
        ChangeAgreementStatus.rejected => 'rejected',
      };

  String get label => switch (this) {
        ChangeAgreementStatus.pendingCounterparty => 'بانتظار موافقة الطرف الثاني',
        ChangeAgreementStatus.approved => 'معتمد من الطرفين',
        ChangeAgreementStatus.rejected => 'مرفوض',
      };

  static ChangeAgreementStatus fromApiValue(String? raw) {
    return switch (raw) {
      'approved' => ChangeAgreementStatus.approved,
      'rejected' => ChangeAgreementStatus.rejected,
      _ => ChangeAgreementStatus.pendingCounterparty,
    };
  }
}

/// ملحق تغيير مستقل مرتبط بالعقد النشط دون تعديل العقد الأصلي (`change_agreements`).
class ChangeAgreementRecord {
  const ChangeAgreementRecord({
    required this.id,
    required this.sequenceNumber,
    required this.requestedByRole,
    required this.requestedByName,
    required this.reason,
    required this.scopeDeltaText,
    required this.priceDelta,
    required this.durationDeltaDays,
    this.status = ChangeAgreementStatus.pendingCounterparty,
    this.ownerApprovedAt,
    this.proApprovedAt,
    this.rejectionNote,
    required this.createdAt,
  });

  final String id;
  final int sequenceNumber;
  final String requestedByRole; // 'owner' | 'pro'
  final String requestedByName;
  final String reason;
  final String scopeDeltaText;
  final double priceDelta;
  final int durationDeltaDays;
  final ChangeAgreementStatus status;
  final DateTime? ownerApprovedAt;
  final DateTime? proApprovedAt;
  final String? rejectionNote;
  final DateTime createdAt;

  ChangeAgreementRecord copyWith({
    ChangeAgreementStatus? status,
    DateTime? ownerApprovedAt,
    DateTime? proApprovedAt,
    String? rejectionNote,
  }) {
    return ChangeAgreementRecord(
      id: id,
      sequenceNumber: sequenceNumber,
      requestedByRole: requestedByRole,
      requestedByName: requestedByName,
      reason: reason,
      scopeDeltaText: scopeDeltaText,
      priceDelta: priceDelta,
      durationDeltaDays: durationDeltaDays,
      status: status ?? this.status,
      ownerApprovedAt: ownerApprovedAt ?? this.ownerApprovedAt,
      proApprovedAt: proApprovedAt ?? this.proApprovedAt,
      rejectionNote: rejectionNote ?? this.rejectionNote,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sequenceNumber': sequenceNumber,
        'requestedByRole': requestedByRole,
        'requestedByName': requestedByName,
        'reason': reason,
        'scopeDeltaText': scopeDeltaText,
        'priceDelta': priceDelta,
        'durationDeltaDays': durationDeltaDays,
        'status': status.apiValue,
        'ownerApprovedAt': ownerApprovedAt?.toIso8601String(),
        'proApprovedAt': proApprovedAt?.toIso8601String(),
        'rejectionNote': rejectionNote,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ChangeAgreementRecord.fromJson(Map<String, dynamic> json) {
    return ChangeAgreementRecord(
      id: json['id'] as String? ?? '',
      sequenceNumber: (json['sequenceNumber'] as num?)?.toInt() ?? 1,
      requestedByRole: json['requestedByRole'] as String? ?? 'pro',
      requestedByName: json['requestedByName'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      scopeDeltaText: json['scopeDeltaText'] as String? ?? '',
      priceDelta: (json['priceDelta'] as num?)?.toDouble() ?? 0.0,
      durationDeltaDays: (json['durationDeltaDays'] as num?)?.toInt() ?? 0,
      status: ChangeAgreementStatusX.fromApiValue(json['status'] as String?),
      ownerApprovedAt: json['ownerApprovedAt'] != null
          ? DateTime.tryParse(json['ownerApprovedAt'] as String)
          : null,
      proApprovedAt: json['proApprovedAt'] != null
          ? DateTime.tryParse(json['proApprovedAt'] as String)
          : null,
      rejectionNote: json['rejectionNote'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// طلب إنهاء عقد بالتراضي يحتاج موافقة الطرف المقابل قبل الإغلاق.
class MutualTerminationRequest {
  const MutualTerminationRequest({
    required this.requestedByRole,
    required this.requestedByName,
    required this.reason,
    required this.acceptedStagesSummary,
    required this.requestedAt,
  });

  final String requestedByRole; // 'owner' | 'pro'
  final String requestedByName;
  final String reason;
  final String acceptedStagesSummary;
  final DateTime requestedAt;

  Map<String, dynamic> toJson() => {
        'requestedByRole': requestedByRole,
        'requestedByName': requestedByName,
        'reason': reason,
        'acceptedStagesSummary': acceptedStagesSummary,
        'requestedAt': requestedAt.toIso8601String(),
      };

  factory MutualTerminationRequest.fromJson(Map<String, dynamic> json) {
    return MutualTerminationRequest(
      requestedByRole: json['requestedByRole'] as String? ?? 'owner',
      requestedByName: json['requestedByName'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      acceptedStagesSummary: json['acceptedStagesSummary'] as String? ?? '',
      requestedAt: DateTime.tryParse(json['requestedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// حالات ملف النزاع/الخلاف المرفوع لإدارة بُنيان (`disputes.status`).
enum DisputeStatus {
  open,
  underReview,
  resolved,
}

extension DisputeStatusX on DisputeStatus {
  String get apiValue => switch (this) {
        DisputeStatus.open => 'open',
        DisputeStatus.underReview => 'under_review',
        DisputeStatus.resolved => 'resolved',
      };

  String get label => switch (this) {
        DisputeStatus.open => 'مفتوح وبانتظار المراجعة',
        DisputeStatus.underReview => 'قيد مراجعة الإدارة',
        DisputeStatus.resolved => 'تم الفصل الإداري',
      };

  static DisputeStatus fromApiValue(String? raw) {
    return switch (raw) {
      'under_review' || 'underReview' => DisputeStatus.underReview,
      'resolved' => DisputeStatus.resolved,
      _ => DisputeStatus.open,
    };
  }
}

/// سجل خلاف تعاقدي مُصعَّد لإدارة بُنيان (`disputes`).
class ContractDisputeRecord {
  const ContractDisputeRecord({
    required this.id,
    required this.openedByRole,
    required this.openedByName,
    required this.reason,
    this.evidenceAssetPath,
    this.evidenceCaption,
    this.status = DisputeStatus.open,
    this.adminResolutionNote,
    this.resolvedAt,
    required this.createdAt,
  });

  final String id;
  final String openedByRole; // 'owner' | 'pro'
  final String openedByName;
  final String reason;
  final String? evidenceAssetPath;
  final String? evidenceCaption;
  final DisputeStatus status;
  final String? adminResolutionNote;
  final DateTime? resolvedAt;
  final DateTime createdAt;

  ContractDisputeRecord copyWith({
    DisputeStatus? status,
    String? adminResolutionNote,
    DateTime? resolvedAt,
  }) {
    return ContractDisputeRecord(
      id: id,
      openedByRole: openedByRole,
      openedByName: openedByName,
      reason: reason,
      evidenceAssetPath: evidenceAssetPath,
      evidenceCaption: evidenceCaption,
      status: status ?? this.status,
      adminResolutionNote: adminResolutionNote ?? this.adminResolutionNote,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'openedByRole': openedByRole,
        'openedByName': openedByName,
        'reason': reason,
        'evidenceAssetPath': evidenceAssetPath,
        'evidenceCaption': evidenceCaption,
        'status': status.apiValue,
        'adminResolutionNote': adminResolutionNote,
        'resolvedAt': resolvedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory ContractDisputeRecord.fromJson(Map<String, dynamic> json) {
    return ContractDisputeRecord(
      id: json['id'] as String? ?? '',
      openedByRole: json['openedByRole'] as String? ?? 'owner',
      openedByName: json['openedByName'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      evidenceAssetPath: json['evidenceAssetPath'] as String?,
      evidenceCaption: json['evidenceCaption'] as String?,
      status: DisputeStatusX.fromApiValue(json['status'] as String?),
      adminResolutionNote: json['adminResolutionNote'] as String?,
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.tryParse(json['resolvedAt'] as String)
          : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// تقييم ما بعد العقد مع رد رسمي واحد لمقدّم الخدمة (`reviews`).
class ProjectReviewRecord {
  const ProjectReviewRecord({
    required this.id,
    required this.contractId,
    required this.reviewerName,
    required this.proId,
    required this.rating,
    this.qualityTags = const <String>[],
    required this.comment,
    this.proReply,
    this.proRepliedAt,
    required this.createdAt,
  });

  final String id;
  final String contractId;
  final String reviewerName;
  final String proId;
  final int rating; // 1..5
  final List<String> qualityTags;
  final String comment;
  final String? proReply;
  final DateTime? proRepliedAt;
  final DateTime createdAt;

  ProjectReviewRecord copyWith({
    String? proReply,
    DateTime? proRepliedAt,
  }) {
    return ProjectReviewRecord(
      id: id,
      contractId: contractId,
      reviewerName: reviewerName,
      proId: proId,
      rating: rating,
      qualityTags: qualityTags,
      comment: comment,
      proReply: proReply ?? this.proReply,
      proRepliedAt: proRepliedAt ?? this.proRepliedAt,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'contractId': contractId,
        'reviewerName': reviewerName,
        'proId': proId,
        'rating': rating,
        'qualityTags': qualityTags,
        'comment': comment,
        'proReply': proReply,
        'proRepliedAt': proRepliedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory ProjectReviewRecord.fromJson(Map<String, dynamic> json) {
    final rawTags = json['qualityTags'] as List<dynamic>? ?? const [];
    return ProjectReviewRecord(
      id: json['id'] as String? ?? '',
      contractId: json['contractId'] as String? ?? '',
      reviewerName: json['reviewerName'] as String? ?? '',
      proId: json['proId'] as String? ?? '',
      rating: ((json['rating'] as num?)?.toInt() ?? 5).clamp(1, 5),
      qualityTags: rawTags.map((e) => e.toString()).toList(),
      comment: json['comment'] as String? ?? '',
      proReply: json['proReply'] as String?,
      proRepliedAt: json['proRepliedAt'] != null
          ? DateTime.tryParse(json['proRepliedAt'] as String)
          : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// مرحلة تنفيذية مولّدة آلياً من بنود ومراحل عرض السعر المقبول عند تفعيل العقد.
class ProjectStageRecord {
  const ProjectStageRecord({
    required this.stageId,
    required this.sequenceNo,
    required this.name,
    required this.percentage,
    required this.amount,
    required this.estimatedDays,
    this.deliverableSummary = '',
    this.progress = 0,
    this.status = ProjectStageStatus.pending,
    this.correctionNotes,
    this.updates = const <StageUpdateRecord>[],
    this.acceptedAt,
  });

  final String stageId;
  final int sequenceNo;
  final String name;
  final int percentage;
  final double amount;
  final int estimatedDays;
  final String deliverableSummary;
  final int progress;
  final ProjectStageStatus status;
  final String? correctionNotes;
  final List<StageUpdateRecord> updates;
  final DateTime? acceptedAt;

  List<StagePhotoRecord> get allPhotos =>
      updates.expand((u) => u.photos).toList(growable: false);

  ProjectStageRecord copyWith({
    String? deliverableSummary,
    int? progress,
    ProjectStageStatus? status,
    String? correctionNotes,
    bool clearCorrectionNotes = false,
    List<StageUpdateRecord>? updates,
    DateTime? acceptedAt,
  }) {
    return ProjectStageRecord(
      stageId: stageId,
      sequenceNo: sequenceNo,
      name: name,
      percentage: percentage,
      amount: amount,
      estimatedDays: estimatedDays,
      deliverableSummary: deliverableSummary ?? this.deliverableSummary,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      correctionNotes: clearCorrectionNotes
          ? null
          : (correctionNotes ?? this.correctionNotes),
      updates: updates ?? this.updates,
      acceptedAt: acceptedAt ?? this.acceptedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'stageId': stageId,
        'sequenceNo': sequenceNo,
        'name': name,
        'percentage': percentage,
        'amount': amount,
        'estimatedDays': estimatedDays,
        'deliverableSummary': deliverableSummary,
        'progress': progress,
        'status': status.apiValue,
        'correctionNotes': correctionNotes,
        'updates': updates.map((u) => u.toJson()).toList(),
        'acceptedAt': acceptedAt?.toIso8601String(),
      };

  factory ProjectStageRecord.fromJson(Map<String, dynamic> json) {
    final rawUpdates = json['updates'] as List<dynamic>? ?? const [];
    return ProjectStageRecord(
      stageId: json['stageId'] as String? ?? '',
      sequenceNo: (json['sequenceNo'] as num?)?.toInt() ?? 1,
      name: json['name'] as String? ?? '',
      percentage: (json['percentage'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      estimatedDays: (json['estimatedDays'] as num?)?.toInt() ?? 1,
      deliverableSummary: json['deliverableSummary'] as String? ?? '',
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      status: ProjectStageStatusX.fromApiValue(json['status'] as String?),
      correctionNotes: json['correctionNotes'] as String?,
      updates: rawUpdates
          .whereType<Map<String, dynamic>>()
          .map(StageUpdateRecord.fromJson)
          .toList(),
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.tryParse(json['acceptedAt'] as String)
          : null,
    );
  }
}

/// وثيقة العقد الإلكتروني الموحّدة المرتبطة `1-to-1` بالعرض المقبول (`contracts`).
class ProjectContract {
  const ProjectContract({
    required this.contractId,
    required this.contractNumber,
    required this.requestId,
    required this.offerId,
    required this.status,
    required this.proTemplateFileName,
    this.startDate,
    this.endDate,
    this.closedAt,
    this.ownerIdentityNumber,
    this.ownerSignature,
    this.providerSignature,
    this.mergedPdfFileName,
    this.documentSha256,
    this.stages = const <ProjectStageRecord>[],
    this.events = const <ContractAuditEvent>[],
    this.changeAgreements = const <ChangeAgreementRecord>[],
    this.pendingTermination,
    this.disputes = const <ContractDisputeRecord>[],
    this.review,
    required this.createdAt,
    required this.updatedAt,
  });

  final String contractId;
  final String contractNumber;
  final String requestId;
  final String offerId;
  final ContractStatus status;
  final String proTemplateFileName;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? closedAt;
  final String? ownerIdentityNumber;
  final ContractSignatureData? ownerSignature;
  final ContractSignatureData? providerSignature;
  final String? mergedPdfFileName;
  final String? documentSha256;
  final List<ProjectStageRecord> stages;
  final List<ContractAuditEvent> events;
  final List<ChangeAgreementRecord> changeAgreements;
  final MutualTerminationRequest? pendingTermination;
  final List<ContractDisputeRecord> disputes;
  final ProjectReviewRecord? review;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isSignedByOwner => ownerSignature != null;
  bool get isSignedByProvider => providerSignature != null;
  bool get hasBothSignatures => isSignedByOwner && isSignedByProvider;

  double get approvedPriceDelta {
    var sum = 0.0;
    for (final item in changeAgreements) {
      if (item.status == ChangeAgreementStatus.approved) {
        sum += item.priceDelta;
      }
    }
    return sum;
  }

  int get approvedDurationDeltaDays {
    var sum = 0;
    for (final item in changeAgreements) {
      if (item.status == ChangeAgreementStatus.approved) {
        sum += item.durationDeltaDays;
      }
    }
    return sum;
  }

  int get acceptedStagesCount =>
      stages.where((s) => s.status == ProjectStageStatus.accepted).length;

  bool get allStagesAccepted =>
      stages.isNotEmpty &&
      stages.every((s) => s.status == ProjectStageStatus.accepted);

  int get overallProgressPercent {
    if (stages.isEmpty) return 0;
    final totalWeight = stages.fold<int>(0, (acc, s) => acc + s.percentage);
    if (totalWeight <= 0) {
      final sum = stages.fold<int>(0, (acc, s) => acc + s.progress);
      return (sum / stages.length).round().clamp(0, 100);
    }
    final weighted = stages.fold<double>(
      0.0,
      (acc, s) => acc + (s.progress * (s.percentage / totalWeight)),
    );
    return weighted.round().clamp(0, 100);
  }

  bool get hasOpenDispute =>
      status == ContractStatus.disputed ||
      disputes.any((d) => d.status != DisputeStatus.resolved);

  bool get canOwnerCloseNaturally =>
      status == ContractStatus.active && allStagesAccepted && !hasOpenDispute;

  bool get isEligibleForReview =>
      review == null &&
      (status == ContractStatus.completed ||
          (status == ContractStatus.mutuallyTerminated &&
              acceptedStagesCount >= 1));

  List<({
    StagePhotoRecord photo,
    String stageId,
    int stageSequence,
    String stageName,
    String authorName,
    String notes,
  })> get allSitePhotos {
    final entries = <({
      StagePhotoRecord photo,
      String stageId,
      int stageSequence,
      String stageName,
      String authorName,
      String notes,
    })>[];
    for (final stage in stages) {
      for (final update in stage.updates) {
        for (final photo in update.photos) {
          entries.add((
            photo: photo,
            stageId: stage.stageId,
            stageSequence: stage.sequenceNo,
            stageName: stage.name,
            authorName: update.authorName,
            notes: update.notes,
          ));
        }
      }
    }
    entries.sort((a, b) => b.photo.capturedAt.compareTo(a.photo.capturedAt));
    return entries;
  }

  String statusLabelForViewer({required bool asPro}) {
    if (status == ContractStatus.awaitingCounterpartySignature) {
      final viewerSigned = asPro ? isSignedByProvider : isSignedByOwner;
      return viewerSigned
          ? 'بانتظار توقيع الطرف الثاني'
          : 'بانتظار توقيعك على العقد';
    }
    return status.label;
  }

  ProjectContract copyWith({
    ContractStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? closedAt,
    String? ownerIdentityNumber,
    ContractSignatureData? ownerSignature,
    ContractSignatureData? providerSignature,
    String? mergedPdfFileName,
    String? documentSha256,
    List<ProjectStageRecord>? stages,
    List<ContractAuditEvent>? events,
    List<ChangeAgreementRecord>? changeAgreements,
    MutualTerminationRequest? pendingTermination,
    bool clearPendingTermination = false,
    List<ContractDisputeRecord>? disputes,
    ProjectReviewRecord? review,
    DateTime? updatedAt,
  }) {
    return ProjectContract(
      contractId: contractId,
      contractNumber: contractNumber,
      requestId: requestId,
      offerId: offerId,
      status: status ?? this.status,
      proTemplateFileName: proTemplateFileName,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      closedAt: closedAt ?? this.closedAt,
      ownerIdentityNumber: ownerIdentityNumber ?? this.ownerIdentityNumber,
      ownerSignature: ownerSignature ?? this.ownerSignature,
      providerSignature: providerSignature ?? this.providerSignature,
      mergedPdfFileName: mergedPdfFileName ?? this.mergedPdfFileName,
      documentSha256: documentSha256 ?? this.documentSha256,
      stages: stages ?? this.stages,
      events: events ?? this.events,
      changeAgreements: changeAgreements ?? this.changeAgreements,
      pendingTermination: clearPendingTermination
          ? null
          : (pendingTermination ?? this.pendingTermination),
      disputes: disputes ?? this.disputes,
      review: review ?? this.review,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'contractId': contractId,
        'contractNumber': contractNumber,
        'requestId': requestId,
        'offerId': offerId,
        'status': status.apiValue,
        'proTemplateFileName': proTemplateFileName,
        'startDate': startDate?.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'closedAt': closedAt?.toIso8601String(),
        'ownerIdentityNumber': ownerIdentityNumber,
        'ownerSignature': ownerSignature?.toJson(),
        'providerSignature': providerSignature?.toJson(),
        'mergedPdfFileName': mergedPdfFileName,
        'documentSha256': documentSha256,
        'stages': stages.map((s) => s.toJson()).toList(),
        'events': events.map((e) => e.toJson()).toList(),
        'changeAgreements': changeAgreements.map((c) => c.toJson()).toList(),
        'pendingTermination': pendingTermination?.toJson(),
        'disputes': disputes.map((d) => d.toJson()).toList(),
        'review': review?.toJson(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ProjectContract.fromJson(Map<String, dynamic> json) {
    final rawStages = json['stages'] as List<dynamic>? ?? const [];
    final rawEvents = json['events'] as List<dynamic>? ?? const [];
    final rawAddenda = json['changeAgreements'] as List<dynamic>? ?? const [];
    final rawDisputes = json['disputes'] as List<dynamic>? ?? const [];

    return ProjectContract(
      contractId: json['contractId'] as String? ?? '',
      contractNumber: json['contractNumber'] as String? ?? '',
      requestId: json['requestId'] as String? ?? '',
      offerId: json['offerId'] as String? ?? '',
      status: ContractStatusX.fromApiValue(json['status'] as String?),
      proTemplateFileName: json['proTemplateFileName'] as String? ??
          'صيغة_العقد_العامة_بنيان.pdf',
      startDate: json['startDate'] != null
          ? DateTime.tryParse(json['startDate'] as String)
          : null,
      endDate: json['endDate'] != null
          ? DateTime.tryParse(json['endDate'] as String)
          : null,
      closedAt: json['closedAt'] != null
          ? DateTime.tryParse(json['closedAt'] as String)
          : null,
      ownerIdentityNumber: json['ownerIdentityNumber'] as String?,
      ownerSignature: json['ownerSignature'] is Map<String, dynamic>
          ? ContractSignatureData.fromJson(
              json['ownerSignature'] as Map<String, dynamic>,
            )
          : null,
      providerSignature: json['providerSignature'] is Map<String, dynamic>
          ? ContractSignatureData.fromJson(
              json['providerSignature'] as Map<String, dynamic>,
            )
          : null,
      mergedPdfFileName: json['mergedPdfFileName'] as String?,
      documentSha256: json['documentSha256'] as String?,
      stages: rawStages
          .whereType<Map<String, dynamic>>()
          .map(ProjectStageRecord.fromJson)
          .toList(),
      events: rawEvents
          .whereType<Map<String, dynamic>>()
          .map(ContractAuditEvent.fromJson)
          .toList(),
      changeAgreements: rawAddenda
          .whereType<Map<String, dynamic>>()
          .map(ChangeAgreementRecord.fromJson)
          .toList(),
      pendingTermination: json['pendingTermination'] is Map<String, dynamic>
          ? MutualTerminationRequest.fromJson(
              json['pendingTermination'] as Map<String, dynamic>,
            )
          : null,
      disputes: rawDisputes
          .whereType<Map<String, dynamic>>()
          .map(ContractDisputeRecord.fromJson)
          .toList(),
      review: json['review'] is Map<String, dynamic>
          ? ProjectReviewRecord.fromJson(json['review'] as Map<String, dynamic>)
          : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// دالة حساب بصمة رقمية محلية بطول `64` خانة ستّ عشريّة لمعاينة العقد على الجهاز.
/// عند الربط مع الخادم تُستبدل بالبصمة الرسمية الصادرة عن `Laravel` (`hash_file('sha256', ...)`).
String computeContractSha256(String canonicalPayload) {
  final bytes = utf8.encode(canonicalPayload);
  final lanes = Uint32List.fromList(<int>[
    0x243F6A88,
    0x85A308D3,
    0x13198A2E,
    0x03707344,
    0xA4093822,
    0x299F31D0,
    0x082EFA98,
    0xEC4E6C89,
  ]);

  var total = bytes.length;
  for (var i = 0; i < bytes.length; i++) {
    final b = bytes[i];
    final idx = i & 7;
    final prev = lanes[(idx + 7) & 7];
    final next = lanes[(idx + 1) & 7];
    final mixed = ((lanes[idx] + b + ((i + 1) * 0x9E37)) ^
            ((prev << 7) | (prev >>> 25)) ^
            ((next << 13) | (next >>> 19))) &
        0xFFFFFFFF;
    lanes[idx] = mixed;
    total = (total + b + idx) & 0xFFFFFFFF;
  }

  for (var round = 0; round < 16; round++) {
    for (var i = 0; i < 8; i++) {
      final a = lanes[i];
      final b = lanes[(i + 3) & 7];
      final c = lanes[(i + 5) & 7];
      final rot = ((a << (round % 17 + 1)) | (a >>> (31 - (round % 17)))) &
          0xFFFFFFFF;
      lanes[i] = (rot ^ (b + c + total + (round * 0x1B5))) & 0xFFFFFFFF;
    }
  }

  final buffer = StringBuffer();
  for (final lane in lanes) {
    buffer.write(lane.toRadixString(16).padLeft(8, '0'));
  }
  return buffer.toString();
}

