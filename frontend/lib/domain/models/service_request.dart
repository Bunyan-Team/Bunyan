import 'price_offer.dart';
import 'project_contract.dart';

/// نوع توجيه طلب الخدمة في الشاشة (08): مباشر لمهني واحد أو منشور للمؤهلين.
enum ServiceRequestVisibility {
  direct,
  published,
}

/// حالة طلب الخدمة عبر المراحل (من الرد والمحادثة إلى عروض الأسعار وقبول العرض).
enum ServiceRequestStatus {
  awaitingProReply,
  replied,
  offersReceived,
  offerAccepted,
}

/// مرحلة متابعة الفرصة الداخلية لدى المهني (مستوحاة من Houzz Pro M14 Leads Pipeline).
enum ProLeadStage {
  newLead,
  contacted,
  siteVisitScheduled,
  estimateSent,
  won,
  archived,
}

extension ProLeadStageX on ProLeadStage {
  String get label => switch (this) {
        ProLeadStage.newLead => 'فرصة جديدة',
        ProLeadStage.contacted => 'تم التواصل',
        ProLeadStage.siteVisitScheduled => 'موعد معاينة ميدانية',
        ProLeadStage.estimateSent => 'تم إرسال عرض',
        ProLeadStage.won => 'تم التعاقد',
        ProLeadStage.archived => 'مؤرشفة',
      };
}

/// رسالة محادثة سياقية (`1-to-1`) مرتبطة مباشرة بطلب خدمة محدد وطرف مهني محدد.
class RequestMessage {
  const RequestMessage({
    required this.id,
    required this.senderEmail,
    required this.senderName,
    required this.isFromPro,
    required this.text,
    required this.createdAt,
    this.attachmentName,
    this.offerId,
    this.isSystemScopeNotice = false,
    this.isReadByOwner = false,
    this.isReadByPro = false,
    this.proParticipantId,
    this.proParticipantName,
  });

  final String id;
  final String senderEmail;
  final String senderName;
  final bool isFromPro;
  final String text;
  final DateTime createdAt;
  final String? attachmentName;
  final String? offerId;
  final bool isSystemScopeNotice;
  final bool isReadByOwner;
  final bool isReadByPro;
  final String? proParticipantId;
  final String? proParticipantName;

  RequestMessage copyWith({
    String? attachmentName,
    String? offerId,
    bool? isSystemScopeNotice,
    bool? isReadByOwner,
    bool? isReadByPro,
    String? proParticipantId,
    String? proParticipantName,
  }) {
    return RequestMessage(
      id: id,
      senderEmail: senderEmail,
      senderName: senderName,
      isFromPro: isFromPro,
      text: text,
      createdAt: createdAt,
      attachmentName: attachmentName ?? this.attachmentName,
      offerId: offerId ?? this.offerId,
      isSystemScopeNotice: isSystemScopeNotice ?? this.isSystemScopeNotice,
      isReadByOwner: isReadByOwner ?? this.isReadByOwner,
      isReadByPro: isReadByPro ?? this.isReadByPro,
      proParticipantId: proParticipantId ?? this.proParticipantId,
      proParticipantName: proParticipantName ?? this.proParticipantName,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderEmail': senderEmail,
        'senderName': senderName,
        'isFromPro': isFromPro,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'attachmentName': attachmentName,
        'offerId': offerId,
        'isSystemScopeNotice': isSystemScopeNotice,
        'isReadByOwner': isReadByOwner,
        'isReadByPro': isReadByPro,
        'proParticipantId': proParticipantId,
        'proParticipantName': proParticipantName,
      };

  factory RequestMessage.fromJson(Map<String, dynamic> json) {
    return RequestMessage(
      id: json['id'] as String? ?? '',
      senderEmail: json['senderEmail'] as String? ?? '',
      senderName: json['senderName'] as String? ?? '',
      isFromPro: json['isFromPro'] as bool? ?? false,
      text: json['text'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      attachmentName: json['attachmentName'] as String?,
      offerId: json['offerId'] as String?,
      isSystemScopeNotice: json['isSystemScopeNotice'] as bool? ?? false,
      isReadByOwner: json['isReadByOwner'] as bool? ?? false,
      isReadByPro: json['isReadByPro'] as bool? ?? false,
      proParticipantId: json['proParticipantId'] as String?,
      proParticipantName: json['proParticipantName'] as String?,
    );
  }
}

/// كيان طلب الخدمة الموحّد بين المالك والمهني (الشاشة 08 ← مشاريعي / أعمالي / الرسائل).
class ServiceRequest {
  const ServiceRequest({
    required this.id,
    required this.ownerEmail,
    required this.ownerName,
    this.ownerPhone = '',
    required this.projectTitle,
    required this.categoryId,
    required this.categoryTitle,
    required this.workType,
    required this.governorateId,
    required this.governorateName,
    this.directorateId,
    this.directorateName,
    this.neighborhoodNote = '',
    this.quickSpecs = const <String>[],
    required this.description,
    this.attachmentName,
    this.scopeVersion = 1,
    this.scopeHistory = const <String>[],
    required this.visibility,
    this.targetProId,
    this.targetProName,
    required this.createdAt,
    this.status = ServiceRequestStatus.awaitingProReply,
    this.messages = const <RequestMessage>[],
    this.offers = const <PriceOffer>[],
    this.proStages = const <String, ProLeadStage>{},
    this.proPrivateNotes = const <String, List<String>>{},
    this.proSharedFiles = const <String, List<String>>{},
    this.contract,
  });

  final String id;
  final String ownerEmail;
  final String ownerName;
  final String ownerPhone;
  final String projectTitle;
  final String categoryId;
  final String categoryTitle;
  final String workType;
  final String governorateId;
  final String governorateName;
  final String? directorateId;
  final String? directorateName;
  final String neighborhoodNote;
  final List<String> quickSpecs;
  final String description;
  final String? attachmentName;
  final int scopeVersion;
  final List<String> scopeHistory;
  final ServiceRequestVisibility visibility;
  final String? targetProId;
  final String? targetProName;
  final DateTime createdAt;
  final ServiceRequestStatus status;
  final List<RequestMessage> messages;
  final List<PriceOffer> offers;
  final Map<String, ProLeadStage> proStages;
  final Map<String, List<String>> proPrivateNotes;
  final Map<String, List<String>> proSharedFiles;
  final ProjectContract? contract;

  String get locationLabel {
    if (directorateName != null && directorateName!.isNotEmpty) {
      return '$governorateName — $directorateName';
    }
    return governorateName;
  }

  String get statusLabel => switch (status) {
        ServiceRequestStatus.awaitingProReply => 'بانتظار رد المهني',
        ServiceRequestStatus.replied => 'تم الرد من المهني',
        ServiceRequestStatus.offersReceived => 'وصلت عروض أسعار',
        ServiceRequestStatus.offerAccepted => 'تم قبول عرض — بانتظار العقد',
      };

  List<PriceOffer> get visibleOffersForOwner =>
      offers.where((o) => o.status != PriceOfferStatus.draft).toList();

  PriceOffer? get acceptedOffer {
    for (final offer in offers) {
      if (offer.status == PriceOfferStatus.accepted) return offer;
    }
    return null;
  }

  PriceOffer? findOfferById(String offerId) {
    for (final offer in offers) {
      if (offer.id == offerId) return offer;
    }
    return null;
  }

  PriceOffer? findOfferForPro(String? proId) {
    if (proId == null) return null;
    for (final offer in offers) {
      if (offer.proId == proId) return offer;
    }
    return null;
  }

  /// استرجاع رسائل المحادثة السرية (`1-to-1`) بين المالك ومهني محدد.
  /// تشمل الرسائل الموجهة لـ `proId` والرسائل المرجعية العامة للطلب (`proParticipantId == null`).
  List<RequestMessage> messagesForProThread(String? proId) {
    if (proId == null || proId.isEmpty) {
      return messages;
    }
    return messages
        .where((m) => m.proParticipantId == null || m.proParticipantId == proId)
        .toList();
  }

  /// قائمة المهنيين الذين لديهم محادثة أو عرض سعر فعلي على هذا الطلب بالترتيب.
  List<({String proId, String proName})> activeProThreads() {
    final map = <String, String>{};
    if (targetProId != null && targetProId!.isNotEmpty) {
      map[targetProId!] = targetProName ?? 'المهني';
    }
    for (final m in messages) {
      if (m.proParticipantId != null && m.proParticipantId!.isNotEmpty) {
        map.putIfAbsent(
          m.proParticipantId!,
          () => (m.proParticipantName?.trim().isNotEmpty ?? false)
              ? m.proParticipantName!.trim()
              : m.senderName,
        );
      }
    }
    for (final o in offers) {
      if (o.status != PriceOfferStatus.draft && o.proId.isNotEmpty) {
        map.putIfAbsent(o.proId, () => o.proName);
      }
    }
    return [
      for (final e in map.entries) (proId: e.key, proName: e.value),
    ];
  }

  /// مرحلة المتابعة الداخلية للمهني (`Houzz Pro Lead Stage`).
  ProLeadStage stageForPro(String proId) {
    final explicit = proStages[proId];
    if (explicit != null) return explicit;
    final offer = findOfferForPro(proId);
    if (offer != null) {
      if (offer.status == PriceOfferStatus.accepted) return ProLeadStage.won;
      if (offer.status != PriceOfferStatus.draft) {
        return ProLeadStage.estimateSent;
      }
    }
    final hasProReplied = messagesForProThread(proId)
        .any((m) => m.isFromPro && !m.isSystemScopeNotice);
    return hasProReplied ? ProLeadStage.contacted : ProLeadStage.newLead;
  }

  /// جمع كل المرفقات وملفات الموقع ضمن سياق محادثة `1-to-1` محددة.
  List<String> allFilesForProThread(String? proId) {
    final seen = <String>{};
    final result = <String>[];
    void addIfValid(String? name) {
      final clean = name?.trim();
      if (clean != null && clean.isNotEmpty && seen.add(clean)) {
        result.add(clean);
      }
    }

    addIfValid(attachmentName);
    for (final msg in messagesForProThread(proId)) {
      addIfValid(msg.attachmentName);
    }
    if (proId != null && proSharedFiles[proId] != null) {
      for (final f in proSharedFiles[proId]!) {
        addIfValid(f);
      }
    }
    return result;
  }

  ServiceRequest copyWith({
    ServiceRequestVisibility? visibility,
    ServiceRequestStatus? status,
    List<RequestMessage>? messages,
    List<PriceOffer>? offers,
    String? attachmentName,
    int? scopeVersion,
    List<String>? scopeHistory,
    Map<String, ProLeadStage>? proStages,
    Map<String, List<String>>? proPrivateNotes,
    Map<String, List<String>>? proSharedFiles,
    ProjectContract? contract,
  }) {
    return ServiceRequest(
      id: id,
      ownerEmail: ownerEmail,
      ownerName: ownerName,
      ownerPhone: ownerPhone,
      projectTitle: projectTitle,
      categoryId: categoryId,
      categoryTitle: categoryTitle,
      workType: workType,
      governorateId: governorateId,
      governorateName: governorateName,
      directorateId: directorateId,
      directorateName: directorateName,
      neighborhoodNote: neighborhoodNote,
      quickSpecs: quickSpecs,
      description: description,
      attachmentName: attachmentName ?? this.attachmentName,
      scopeVersion: scopeVersion ?? this.scopeVersion,
      scopeHistory: scopeHistory ?? this.scopeHistory,
      visibility: visibility ?? this.visibility,
      targetProId: targetProId,
      targetProName: targetProName,
      createdAt: createdAt,
      status: status ?? this.status,
      messages: messages ?? this.messages,
      offers: offers ?? this.offers,
      proStages: proStages ?? this.proStages,
      proPrivateNotes: proPrivateNotes ?? this.proPrivateNotes,
      proSharedFiles: proSharedFiles ?? this.proSharedFiles,
      contract: contract ?? this.contract,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerEmail': ownerEmail,
        'ownerName': ownerName,
        'ownerPhone': ownerPhone,
        'projectTitle': projectTitle,
        'categoryId': categoryId,
        'categoryTitle': categoryTitle,
        'workType': workType,
        'governorateId': governorateId,
        'governorateName': governorateName,
        'directorateId': directorateId,
        'directorateName': directorateName,
        'neighborhoodNote': neighborhoodNote,
        'quickSpecs': quickSpecs,
        'description': description,
        'attachmentName': attachmentName,
        'scopeVersion': scopeVersion,
        'scopeHistory': scopeHistory,
        'visibility': visibility.name,
        'targetProId': targetProId,
        'targetProName': targetProName,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'messages': messages.map((m) => m.toJson()).toList(),
        'offers': offers.map((o) => o.toJson()).toList(),
        'proStages': proStages.map((k, v) => MapEntry(k, v.name)),
        'proPrivateNotes': proPrivateNotes,
        'proSharedFiles': proSharedFiles,
        'contract': contract?.toJson(),
      };

  factory ServiceRequest.fromJson(Map<String, dynamic> json) {
    final visName = json['visibility'] as String? ?? 'direct';
    final statusName = json['status'] as String? ?? 'awaitingProReply';
    final rawSpecs = json['quickSpecs'] as List<dynamic>? ?? const [];
    final rawHistory = json['scopeHistory'] as List<dynamic>? ?? const [];
    final rawMsgs = json['messages'] as List<dynamic>? ?? const [];
    final rawOffers = json['offers'] as List<dynamic>? ?? const [];

    final rawStages = json['proStages'] as Map<String, dynamic>? ?? const {};
    final stagesMap = <String, ProLeadStage>{};
    for (final e in rawStages.entries) {
      stagesMap[e.key] = ProLeadStage.values.firstWhere(
        (s) => s.name == e.value.toString(),
        orElse: () => ProLeadStage.newLead,
      );
    }

    final rawNotes =
        json['proPrivateNotes'] as Map<String, dynamic>? ?? const {};
    final notesMap = <String, List<String>>{};
    for (final e in rawNotes.entries) {
      if (e.value is List<dynamic>) {
        notesMap[e.key] =
            (e.value as List<dynamic>).map((x) => x.toString()).toList();
      }
    }

    final rawFiles =
        json['proSharedFiles'] as Map<String, dynamic>? ?? const {};
    final filesMap = <String, List<String>>{};
    for (final e in rawFiles.entries) {
      if (e.value is List<dynamic>) {
        filesMap[e.key] =
            (e.value as List<dynamic>).map((x) => x.toString()).toList();
      }
    }

    return ServiceRequest(
      id: json['id'] as String? ?? '',
      ownerEmail: json['ownerEmail'] as String? ?? '',
      ownerName: json['ownerName'] as String? ?? '',
      ownerPhone: json['ownerPhone'] as String? ?? '',
      projectTitle: json['projectTitle'] as String? ?? '',
      categoryId: json['categoryId'] as String? ?? '',
      categoryTitle: json['categoryTitle'] as String? ?? '',
      workType: json['workType'] as String? ?? '',
      governorateId: json['governorateId'] as String? ?? '',
      governorateName: json['governorateName'] as String? ?? '',
      directorateId: json['directorateId'] as String?,
      directorateName: json['directorateName'] as String?,
      neighborhoodNote: json['neighborhoodNote'] as String? ?? '',
      quickSpecs: rawSpecs.map((e) => e.toString()).toList(),
      description: json['description'] as String? ?? '',
      attachmentName: json['attachmentName'] as String?,
      scopeVersion: (json['scopeVersion'] as num?)?.toInt() ?? 1,
      scopeHistory: rawHistory.map((e) => e.toString()).toList(),
      visibility: ServiceRequestVisibility.values.firstWhere(
        (v) => v.name == visName,
        orElse: () => ServiceRequestVisibility.direct,
      ),
      targetProId: json['targetProId'] as String?,
      targetProName: json['targetProName'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      status: ServiceRequestStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => ServiceRequestStatus.awaitingProReply,
      ),
      messages: rawMsgs
          .whereType<Map<String, dynamic>>()
          .map(RequestMessage.fromJson)
          .toList(),
      offers: rawOffers
          .whereType<Map<String, dynamic>>()
          .map(PriceOffer.fromJson)
          .toList(),
      proStages: stagesMap,
      proPrivateNotes: notesMap,
      proSharedFiles: filesMap,
      contract: json['contract'] is Map<String, dynamic>
          ? ProjectContract.fromJson(json['contract'] as Map<String, dynamic>)
          : null,
    );
  }
}

