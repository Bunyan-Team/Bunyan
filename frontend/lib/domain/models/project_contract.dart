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

  static ContractStatus fromApiValue(String? raw) {
    return switch (raw) {
      'pending_both_signatures' || 'pendingBothSignatures' =>
        ContractStatus.pendingBothSignatures,
      'awaiting_counterparty_signature' || 'awaitingCounterpartySignature' =>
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

/// مرحلة تنفيذية مولّدة آلياً من بنود ومراحل عرض السعر المقبول عند تفعيل العقد.
class ProjectStageRecord {
  const ProjectStageRecord({
    required this.stageId,
    required this.sequenceNo,
    required this.name,
    required this.percentage,
    required this.amount,
    required this.estimatedDays,
    this.progress = 0,
    this.status = ProjectStageStatus.pending,
    this.correctionNotes,
    this.acceptedAt,
  });

  final String stageId;
  final int sequenceNo;
  final String name;
  final int percentage;
  final double amount;
  final int estimatedDays;
  final int progress;
  final ProjectStageStatus status;
  final String? correctionNotes;
  final DateTime? acceptedAt;

  ProjectStageRecord copyWith({
    int? progress,
    ProjectStageStatus? status,
    String? correctionNotes,
    bool clearCorrectionNotes = false,
    DateTime? acceptedAt,
  }) {
    return ProjectStageRecord(
      stageId: stageId,
      sequenceNo: sequenceNo,
      name: name,
      percentage: percentage,
      amount: amount,
      estimatedDays: estimatedDays,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      correctionNotes: clearCorrectionNotes
          ? null
          : (correctionNotes ?? this.correctionNotes),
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
        'progress': progress,
        'status': status.apiValue,
        'correctionNotes': correctionNotes,
        'acceptedAt': acceptedAt?.toIso8601String(),
      };

  factory ProjectStageRecord.fromJson(Map<String, dynamic> json) {
    return ProjectStageRecord(
      stageId: json['stageId'] as String? ?? '',
      sequenceNo: (json['sequenceNo'] as num?)?.toInt() ?? 1,
      name: json['name'] as String? ?? '',
      percentage: (json['percentage'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      estimatedDays: (json['estimatedDays'] as num?)?.toInt() ?? 1,
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      status: ProjectStageStatusX.fromApiValue(json['status'] as String?),
      correctionNotes: json['correctionNotes'] as String?,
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
    this.ownerIdentityNumber,
    this.ownerSignature,
    this.providerSignature,
    this.mergedPdfFileName,
    this.documentSha256,
    this.stages = const <ProjectStageRecord>[],
    this.events = const <ContractAuditEvent>[],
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
  final String? ownerIdentityNumber;
  final ContractSignatureData? ownerSignature;
  final ContractSignatureData? providerSignature;
  final String? mergedPdfFileName;
  final String? documentSha256;
  final List<ProjectStageRecord> stages;
  final List<ContractAuditEvent> events;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isSignedByOwner => ownerSignature != null;
  bool get isSignedByProvider => providerSignature != null;
  bool get hasBothSignatures => isSignedByOwner && isSignedByProvider;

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
    String? ownerIdentityNumber,
    ContractSignatureData? ownerSignature,
    ContractSignatureData? providerSignature,
    String? mergedPdfFileName,
    String? documentSha256,
    List<ProjectStageRecord>? stages,
    List<ContractAuditEvent>? events,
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
      ownerIdentityNumber: ownerIdentityNumber ?? this.ownerIdentityNumber,
      ownerSignature: ownerSignature ?? this.ownerSignature,
      providerSignature: providerSignature ?? this.providerSignature,
      mergedPdfFileName: mergedPdfFileName ?? this.mergedPdfFileName,
      documentSha256: documentSha256 ?? this.documentSha256,
      stages: stages ?? this.stages,
      events: events ?? this.events,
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
        'ownerIdentityNumber': ownerIdentityNumber,
        'ownerSignature': ownerSignature?.toJson(),
        'providerSignature': providerSignature?.toJson(),
        'mergedPdfFileName': mergedPdfFileName,
        'documentSha256': documentSha256,
        'stages': stages.map((s) => s.toJson()).toList(),
        'events': events.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ProjectContract.fromJson(Map<String, dynamic> json) {
    final rawStages = json['stages'] as List<dynamic>? ?? const [];
    final rawEvents = json['events'] as List<dynamic>? ?? const [];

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

