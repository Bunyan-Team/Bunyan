import 'price_offer.dart';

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

/// رسالة محادثة سياقية (`1-to-1`) مرتبطة مباشرة بطلب خدمة محدد.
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

  RequestMessage copyWith({
    String? attachmentName,
    String? offerId,
    bool? isSystemScopeNotice,
    bool? isReadByOwner,
    bool? isReadByPro,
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

  ServiceRequest copyWith({
    ServiceRequestVisibility? visibility,
    ServiceRequestStatus? status,
    List<RequestMessage>? messages,
    List<PriceOffer>? offers,
    String? attachmentName,
    int? scopeVersion,
    List<String>? scopeHistory,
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
      };

  factory ServiceRequest.fromJson(Map<String, dynamic> json) {
    final visName = json['visibility'] as String? ?? 'direct';
    final statusName = json['status'] as String? ?? 'awaitingProReply';
    final rawSpecs = json['quickSpecs'] as List<dynamic>? ?? const [];
    final rawHistory = json['scopeHistory'] as List<dynamic>? ?? const [];
    final rawMsgs = json['messages'] as List<dynamic>? ?? const [];
    final rawOffers = json['offers'] as List<dynamic>? ?? const [];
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
    );
  }
}

