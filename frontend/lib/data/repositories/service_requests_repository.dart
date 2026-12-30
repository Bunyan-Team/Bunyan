import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../domain/models/directory_pro_profile.dart';
import '../../domain/models/price_offer.dart';
import '../../domain/models/project_contract.dart';
import '../../domain/models/service_request.dart';
import 'pro_directory_repository.dart';

/// مستودع طلبات الخدمة والمحادثات السياقية (الشاشة 08 ← مشاريعي / أعمالي / الرسائل).
/// يحفظ الطلبات محلياً إذا مُرّر مسار ملف (`storageFilePath`) ويبقى معزولاً في الذاكرة أثناء الاختبارات.
class ServiceRequestsRepository extends ChangeNotifier {
  ServiceRequestsRepository({
    this.storageFilePath,
    ProDirectoryRepository? directoryRepository,
  }) : _directoryRepository =
            directoryRepository ?? const ProDirectoryRepository() {
    _loadFromDisk();
  }

  final String? storageFilePath;
  final ProDirectoryRepository _directoryRepository;
  final List<ServiceRequest> _requests = <ServiceRequest>[];
  int _idSeed = 100;

  List<ServiceRequest> get allRequests => List.unmodifiable(_requests);

  void _loadFromDisk() {
    if (storageFilePath == null || kIsWeb) return;
    try {
      final file = File(storageFilePath!);
      if (!file.existsSync()) return;
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is List<dynamic>) {
        _requests
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(ServiceRequest.fromJson),
          );
        _idSeed = 100 + _requests.length;
      }
    } catch (_) {
      // تجاهل أخطاء القراءة الفاسدة في بيئة التطوير مع الحفاظ على التطبيق سليماً
    }
  }

  void _saveToDisk() {
    if (storageFilePath == null || kIsWeb) return;
    try {
      final file = File(storageFilePath!);
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(
        jsonEncode(_requests.map((r) => r.toJson()).toList()),
      );
    } catch (_) {
      // الحفظ المحلي اختياري ولا يعطّل تجربة المستخدم إن تعذر القرص
    }
  }

  ServiceRequest? findById(String id) {
    for (final r in _requests) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// إنشاء طلب خدمة جديد (مباشر لمهني أو منشور للمهنيين الموثقين المؤهلين).
  ServiceRequest createRequest({
    required String ownerEmail,
    required String ownerName,
    String ownerPhone = '',
    required String projectTitle,
    required String categoryId,
    required String categoryTitle,
    required String workType,
    required String governorateId,
    required String governorateName,
    String? directorateId,
    String? directorateName,
    String neighborhoodNote = '',
    List<String> quickSpecs = const <String>[],
    required String description,
    String? attachmentName,
    required ServiceRequestVisibility visibility,
    String? targetProId,
    String? targetProName,
  }) {
    _idSeed++;
    final now = DateTime.now();
    final reqId = 'req_$_idSeed';

    final initialMessage = RequestMessage(
      id: 'msg_${_idSeed}_1',
      senderEmail: ownerEmail,
      senderName: ownerName,
      isFromPro: false,
      text: description.trim(),
      createdAt: now,
      isReadByOwner: true,
      isReadByPro: false,
      proParticipantId: visibility == ServiceRequestVisibility.direct
          ? targetProId
          : null,
      proParticipantName: visibility == ServiceRequestVisibility.direct
          ? targetProName
          : null,
    );

    final created = ServiceRequest(
      id: reqId,
      ownerEmail: ownerEmail.trim().toLowerCase(),
      ownerName: ownerName.trim(),
      ownerPhone: ownerPhone.trim(),
      projectTitle: projectTitle.trim(),
      categoryId: categoryId,
      categoryTitle: categoryTitle,
      workType: workType,
      governorateId: governorateId,
      governorateName: governorateName,
      directorateId: directorateId,
      directorateName: directorateName,
      neighborhoodNote: neighborhoodNote.trim(),
      quickSpecs: List.unmodifiable(quickSpecs),
      description: description.trim(),
      attachmentName: attachmentName,
      visibility: visibility,
      targetProId: targetProId,
      targetProName: targetProName,
      createdAt: now,
      status: ServiceRequestStatus.awaitingProReply,
      messages: [initialMessage],
    );

    _requests.insert(0, created);
    _saveToDisk();
    notifyListeners();
    return created;
  }

  /// ترقية طلب مباشر نفسه إلى منشور للمؤهلين مع الاحتفاظ بسجله ومرفقاته ورسائله (الإصدار 03).
  void promoteToPublished(String requestId) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    if (current.visibility == ServiceRequestVisibility.published) return;
    _requests[idx] = current.copyWith(
      visibility: ServiceRequestVisibility.published,
    );
    _saveToDisk();
    notifyListeners();
  }

  /// إرسال رسالة جديدة في محادثة `1-to-1` معزولة للطلب والمهني المعني وتحديث حالته عند رد المهني.
  void sendMessage({
    required String requestId,
    required String senderEmail,
    required String senderName,
    required bool isFromPro,
    required String text,
    String? attachmentName,
    String? proParticipantId,
    String? proParticipantName,
  }) {
    final trimmed = text.trim();
    final cleanAttachment =
        (attachmentName != null && attachmentName.trim().isNotEmpty)
            ? attachmentName.trim()
            : null;
    if (trimmed.isEmpty && cleanAttachment == null) return;
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;

    final current = _requests[idx];
    final effectiveProId =
        (proParticipantId != null && proParticipantId.trim().isNotEmpty)
            ? proParticipantId.trim()
            : current.targetProId;
    final effectiveProName =
        (proParticipantName != null && proParticipantName.trim().isNotEmpty)
            ? proParticipantName.trim()
            : (current.targetProName ?? (isFromPro ? senderName.trim() : null));

    final nextMsg = RequestMessage(
      id: 'msg_${requestId}_${current.messages.length + 1}',
      senderEmail: senderEmail.trim().toLowerCase(),
      senderName: senderName.trim(),
      isFromPro: isFromPro,
      text: trimmed.isNotEmpty ? trimmed : 'مرفق: $cleanAttachment',
      createdAt: DateTime.now(),
      attachmentName: cleanAttachment,
      isReadByOwner: !isFromPro,
      isReadByPro: isFromPro,
      proParticipantId: effectiveProId,
      proParticipantName: effectiveProName,
    );

    final nextStatus =
        (isFromPro && current.status == ServiceRequestStatus.awaitingProReply)
            ? ServiceRequestStatus.replied
            : current.status;

    var nextStages = current.proStages;
    if (isFromPro && effectiveProId != null) {
      final prevStage = current.proStages[effectiveProId];
      if (prevStage == null || prevStage == ProLeadStage.newLead) {
        nextStages = Map<String, ProLeadStage>.from(current.proStages)
          ..[effectiveProId] = ProLeadStage.contacted;
      }
    }

    _requests[idx] = current.copyWith(
      status: nextStatus,
      messages: [...current.messages, nextMsg],
      proStages: nextStages,
    );
    _saveToDisk();
    notifyListeners();
  }

  /// توسيع وتحديث نطاق الطلب من طرف المالك (يزيد scopeVersion ويقفل العروض السابقة حتى تأكيدها).
  void updateRequestScope({
    required String requestId,
    required String ownerEmail,
    required String ownerName,
    required String clarificationNote,
    String? newAttachmentName,
  }) {
    final cleanNote = clarificationNote.trim();
    if (cleanNote.isEmpty) return;
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;

    final current = _requests[idx];
    final nextVersion = current.scopeVersion + 1;
    final cleanAttachment =
        (newAttachmentName != null && newAttachmentName.trim().isNotEmpty)
            ? newAttachmentName.trim()
            : null;

    final updatedOffers = current.offers.map((offer) {
      if (offer.status == PriceOfferStatus.sent) {
        return offer.copyWith(
          status: PriceOfferStatus.needsReconfirmation,
          updatedAt: DateTime.now(),
        );
      }
      return offer;
    }).toList();

    final systemMsg = RequestMessage(
      id: 'msg_${requestId}_scope_$nextVersion',
      senderEmail: ownerEmail.trim().toLowerCase(),
      senderName: ownerName.trim(),
      isFromPro: false,
      text: 'تم تحديث نطاق الطلب إلى الإصدار #$nextVersion: $cleanNote',
      createdAt: DateTime.now(),
      attachmentName: cleanAttachment,
      isSystemScopeNotice: true,
      isReadByOwner: true,
      isReadByPro: false,
    );

    _requests[idx] = current.copyWith(
      scopeVersion: nextVersion,
      scopeHistory: [...current.scopeHistory, cleanNote],
      attachmentName: cleanAttachment ?? current.attachmentName,
      offers: updatedOffers,
      messages: [...current.messages, systemMsg],
    );
    _saveToDisk();
    notifyListeners();
  }

  /// إرسال عرض سعر جديد، تحديثه، أو حفظه كمسودة غير مرئية للمالك حتى الإرسال.
  PriceOffer submitOrUpdateOffer({
    required String requestId,
    required DirectoryProProfile pro,
    String? proContractTemplateName,
    required OfferCurrency currency,
    required OfferCoverageType coverageType,
    required OfferPricingMode pricingMode,
    double lumpSumAmount = 0,
    double discountAmount = 0,
    int validityDays = 15,
    bool showUnitBreakdownToOwner = true,
    bool asDraft = false,
    List<OfferLineItem> lineItems = const <OfferLineItem>[],
    required String includedScope,
    String excludedScope = '',
    required int durationDays,
    required List<OfferMilestone> milestones,
    String senderEmail = '',
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      throw StateError('ServiceRequest $requestId not found');
    }

    final current = _requests[idx];
    final now = DateTime.now();
    final existingIdx = current.offers.indexWhere(
      (o) =>
          o.proId == pro.id &&
          o.status != PriceOfferStatus.accepted &&
          o.status != PriceOfferStatus.declined,
    );

    final bool isUpdate = existingIdx != -1;
    final bool wasDraft =
        isUpdate && current.offers[existingIdx].status == PriceOfferStatus.draft;
    final offerId = isUpdate
        ? current.offers[existingIdx].id
        : 'off_${++_idSeed}';

    final savedOffer = PriceOffer(
      id: offerId,
      requestId: current.id,
      projectTitle: current.projectTitle,
      workType: current.workType,
      locationLabel: current.locationLabel,
      ownerEmail: current.ownerEmail,
      ownerName: current.ownerName,
      proId: pro.id,
      proName: pro.name,
      proCategoryTitle: pro.categoryTitle,
      proYearsExperience: pro.yearsExperience,
      proCompletedProjects: pro.completedProjectsCount,
      proRating: pro.rating,
      proContractTemplateName: proContractTemplateName,
      scopeVersionAtSubmit: current.scopeVersion,
      currency: currency,
      coverageType: coverageType,
      pricingMode: pricingMode,
      lumpSumAmount: lumpSumAmount,
      discountAmount: discountAmount,
      validityDays: validityDays,
      showUnitBreakdownToOwner: showUnitBreakdownToOwner,
      lineItems: List<OfferLineItem>.unmodifiable(lineItems),
      includedScope: includedScope.trim(),
      excludedScope: excludedScope.trim(),
      durationDays: durationDays,
      milestones: List<OfferMilestone>.unmodifiable(milestones),
      status: asDraft ? PriceOfferStatus.draft : PriceOfferStatus.sent,
      createdAt: isUpdate ? current.offers[existingIdx].createdAt : now,
      updatedAt: now,
    );

    final nextOffers = List<PriceOffer>.from(current.offers);
    if (isUpdate) {
      nextOffers[existingIdx] = savedOffer;
    } else {
      nextOffers.insert(0, savedOffer);
    }

    if (asDraft) {
      _requests[idx] = current.copyWith(offers: nextOffers);
      _saveToDisk();
      notifyListeners();
      return savedOffer;
    }

    final actionVerb = (isUpdate && !wasDraft) ? 'تحديث وتأكيد' : 'إرسال';
    final offerMsg = RequestMessage(
      id: 'msg_${requestId}_offer_${current.messages.length + 1}',
      senderEmail: senderEmail.trim().isNotEmpty
          ? senderEmail.trim().toLowerCase()
          : '${pro.id}@bunyan.ye',
      senderName: pro.name,
      isFromPro: true,
      text:
          'تم $actionVerb عرض السعر (${savedOffer.code}) بقيمة ${savedOffer.formattedTotal} على النطاق #${current.scopeVersion}.',
      createdAt: now,
      offerId: savedOffer.id,
      isReadByOwner: false,
      isReadByPro: true,
      proParticipantId: pro.id,
      proParticipantName: pro.name,
    );

    final nextReqStatus = current.status == ServiceRequestStatus.offerAccepted
        ? ServiceRequestStatus.offerAccepted
        : ServiceRequestStatus.offersReceived;

    final nextStages = Map<String, ProLeadStage>.from(current.proStages)
      ..[pro.id] = ProLeadStage.estimateSent;

    _requests[idx] = current.copyWith(
      status: nextReqStatus,
      offers: nextOffers,
      messages: [...current.messages, offerMsg],
      proStages: nextStages,
    );
    _saveToDisk();
    notifyListeners();
    return savedOffer;
  }

  /// قبول المالك لأحد العروض الصالحة والمطابقة لآخر إصدار نطاق.
  bool acceptOffer({
    required String requestId,
    required String offerId,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return false;
    final current = _requests[idx];
    final target = current.findOfferById(offerId);
    if (target == null || target.status == PriceOfferStatus.draft) return false;
    if (target.isOutdatedForScope(current.scopeVersion)) return false;

    final now = DateTime.now();
    final updatedOffers = current.offers.map((offer) {
      if (offer.id == offerId) {
        return offer.copyWith(
          status: PriceOfferStatus.accepted,
          updatedAt: now,
        );
      }
      if (offer.status == PriceOfferStatus.draft) return offer;
      return offer.copyWith(
        status: PriceOfferStatus.declined,
        updatedAt: now,
      );
    }).toList();

    final acceptMsg = RequestMessage(
      id: 'msg_${requestId}_accept_${current.messages.length + 1}',
      senderEmail: current.ownerEmail,
      senderName: current.ownerName,
      isFromPro: false,
      text:
          'تم قبول عرض السعر (${target.code}) من ${target.proName} بقيمة ${target.formattedTotal} — جاهز لمراجعة العقد والتوقيع.',
      createdAt: now,
      offerId: target.id,
      isSystemScopeNotice: true,
      isReadByOwner: true,
      isReadByPro: false,
      proParticipantId: target.proId,
      proParticipantName: target.proName,
    );

    final nextStages = Map<String, ProLeadStage>.from(current.proStages)
      ..[target.proId] = ProLeadStage.won;

    // إنشاء وثيقة العقد آلياً مرة واحدة فقط (Idempotent 1-to-1)
    final templateFile = (target.proContractTemplateName?.trim().isNotEmpty ??
            false)
        ? target.proContractTemplateName!.trim()
        : 'صيغة_العقد_العامة_بنيان.pdf';
    final createdContract = current.contract ??
        ProjectContract(
          contractId: 'con_${requestId}_${target.id}',
          contractNumber: 'CON-2026-${100 + idx + 1}',
          requestId: current.id,
          offerId: target.id,
          status: ContractStatus.pendingBothSignatures,
          proTemplateFileName: templateFile,
          events: <ContractAuditEvent>[
            ContractAuditEvent(
              id: 'ev_${requestId}_created',
              title:
                  'تم إنشاء وثيقة العقد تلقائياً من عرض السعر المقبول (${target.code})',
              actorName: current.ownerName,
              createdAt: now,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        );

    _requests[idx] = current.copyWith(
      status: ServiceRequestStatus.offerAccepted,
      offers: updatedOffers,
      messages: [...current.messages, acceptMsg],
      proStages: nextStages,
      contract: createdContract,
    );
    _saveToDisk();
    notifyListeners();
    return true;
  }

  /// ضمان وجود كائن عقد مرتبط بأي طلب وصل إلى حالة `offerAccepted` (حماية بيانات سابقة).
  ProjectContract? ensureContractForAcceptedRequest(String requestId) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    if (current.contract != null) return current.contract;
    final accepted = current.acceptedOffer;
    if (accepted == null) return null;

    final now = DateTime.now();
    final templateFile = (accepted.proContractTemplateName?.trim().isNotEmpty ??
            false)
        ? accepted.proContractTemplateName!.trim()
        : 'صيغة_العقد_العامة_بنيان.pdf';
    final contract = ProjectContract(
      contractId: 'con_${requestId}_${accepted.id}',
      contractNumber: 'CON-2026-${100 + idx + 1}',
      requestId: current.id,
      offerId: accepted.id,
      status: ContractStatus.pendingBothSignatures,
      proTemplateFileName: templateFile,
      events: <ContractAuditEvent>[
        ContractAuditEvent(
          id: 'ev_${requestId}_created',
          title:
              'تم إنشاء وثيقة العقد تلقائياً من عرض السعر المقبول (${accepted.code})',
          actorName: current.ownerName,
          createdAt: now,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );
    _requests[idx] = current.copyWith(contract: contract);
    _saveToDisk();
    notifyListeners();
    return contract;
  }

  /// تسجيل حدث اطلاع الطرف على وثيقة العقد مرة واحدة لكل دور في `Activity Stream`.
  void recordContractViewed({
    required String requestId,
    required String viewerName,
    required bool asPro,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    final contract = current.contract;
    if (contract == null) return;

    final eventId = 'ev_${contract.contractId}_viewed_${asPro ? 'pro' : 'owner'}';
    if (contract.events.any((e) => e.id == eventId)) return;

    final roleLabel = asPro ? 'مقدّم الخدمة' : 'صاحب المشروع';
    final now = DateTime.now();
    final nextEvents = <ContractAuditEvent>[
      ...contract.events,
      ContractAuditEvent(
        id: eventId,
        title: 'اطّلع $roleLabel على وثيقة العقد والمرفقات',
        actorName: viewerName,
        createdAt: now,
      ),
    ];
    _requests[idx] = current.copyWith(
      contract: contract.copyWith(events: nextEvents, updatedAt: now),
    );
    _saveToDisk();
    notifyListeners();
  }

  /// توقيع العقد إلكترونياً باللمس أو النص مع حماية `Idempotency` وتوليد البصمة والمراحل تلقائياً.
  ProjectContract? signContract({
    required String requestId,
    required bool asPro,
    required String signerName,
    String? ownerIdentityNumber,
    required ContractSignatureMode mode,
    required List<List<SignaturePoint>> strokes,
    required String typedText,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract ?? ensureContractForAcceptedRequest(requestId);
    final accepted = current.acceptedOffer;
    if (contract == null || accepted == null) return null;

    // حماية تكرار التوقيع عند ضعف الشبكة (Idempotent)
    if (asPro && contract.isSignedByProvider) return contract;
    if (!asPro && contract.isSignedByOwner) return contract;
    if (contract.status != ContractStatus.pendingBothSignatures &&
        contract.status != ContractStatus.awaitingCounterpartySignature) {
      return contract;
    }

    final now = DateTime.now();
    final cleanId = ownerIdentityNumber?.trim();
    final effectiveOwnerId = (!asPro && (cleanId?.isNotEmpty ?? false))
        ? cleanId
        : contract.ownerIdentityNumber;

    final sig = ContractSignatureData(
      signerRole: asPro ? 'provider' : 'owner',
      signerName: signerName.trim().isNotEmpty
          ? signerName.trim()
          : (asPro ? accepted.proName : current.ownerName),
      identityNumber: asPro ? null : effectiveOwnerId,
      mode: mode,
      strokes: strokes,
      typedText: typedText.trim(),
      agreedTerms: true,
      signedAt: now,
    );

    final roleTitle = asPro ? 'مقدّم الخدمة' : 'صاحب المشروع';
    final nextEvents = <ContractAuditEvent>[
      ...contract.events,
      ContractAuditEvent(
        id: 'ev_${contract.contractId}_signed_${sig.signerRole}',
        title: 'تم توقيع العقد إلكترونياً من قِبل $roleTitle',
        actorName: sig.signerName,
        createdAt: now,
      ),
    ];

    var updatedContract = contract.copyWith(
      ownerIdentityNumber: effectiveOwnerId,
      ownerSignature: asPro ? contract.ownerSignature : sig,
      providerSignature: asPro ? sig : contract.providerSignature,
      events: nextEvents,
      updatedAt: now,
    );

    final nowBothSigned = updatedContract.hasBothSignatures;
    final RequestMessage noticeMsg;

    if (nowBothSigned) {
      final generatedStages = <ProjectStageRecord>[
        for (var i = 0; i < accepted.milestones.length; i++)
          ProjectStageRecord(
            stageId: 'stg_${updatedContract.contractId}_${i + 1}',
            sequenceNo: i + 1,
            name: accepted.milestones[i].title,
            percentage: accepted.milestones[i].percentage,
            amount: accepted.totalAmount *
                (accepted.milestones[i].percentage / 100.0),
            estimatedDays: accepted.milestones[i].estimatedDays,
            progress: 0,
            status: i == 0
                ? ProjectStageStatus.inProgress
                : ProjectStageStatus.pending,
          ),
      ];

      final canonical = [
        updatedContract.contractId,
        updatedContract.contractNumber,
        accepted.id,
        accepted.scopeVersionAtSubmit.toString(),
        accepted.currency.name,
        accepted.totalAmount.toStringAsFixed(2),
        generatedStages.map((s) => '${s.sequenceNo}:${s.name}:${s.percentage}').join('|'),
        updatedContract.ownerSignature!.signedAt.toIso8601String(),
        updatedContract.providerSignature!.signedAt.toIso8601String(),
      ].join('::');

      final digest = computeContractSha256(canonical);
      final pdfName = 'Signed_${updatedContract.contractNumber}.pdf';

      updatedContract = updatedContract.copyWith(
        status: ContractStatus.active,
        startDate: now,
        endDate: now.add(Duration(days: accepted.durationDays)),
        mergedPdfFileName: pdfName,
        documentSha256: digest,
        stages: generatedStages,
        events: <ContractAuditEvent>[
          ...updatedContract.events,
          ContractAuditEvent(
            id: 'ev_${updatedContract.contractId}_activated',
            title:
                'اكتمل توقيع الطرفين وتفعّل العقد رسمياً وتولّدت مراحل التنفيذ (${generatedStages.length} مراحل)',
            actorName: 'نظام بُنيان',
            createdAt: now,
          ),
        ],
        updatedAt: now,
      );

      noticeMsg = RequestMessage(
        id: 'msg_${requestId}_con_active_${current.messages.length + 1}',
        senderEmail: asPro ? accepted.proName : current.ownerEmail,
        senderName: sig.signerName,
        isFromPro: asPro,
        text:
            'اكتمل التوقيع المزدوج على العقد (${updatedContract.contractNumber}) وأصبح نشطاً — تم توليد ${generatedStages.length} مراحل تنفيذية.',
        createdAt: now,
        offerId: accepted.id,
        isSystemScopeNotice: true,
        isReadByOwner: !asPro,
        isReadByPro: asPro,
        proParticipantId: accepted.proId,
        proParticipantName: accepted.proName,
      );
    } else {
      updatedContract = updatedContract.copyWith(
        status: ContractStatus.awaitingCounterpartySignature,
      );
      noticeMsg = RequestMessage(
        id: 'msg_${requestId}_con_sign_${current.messages.length + 1}',
        senderEmail: asPro ? accepted.proName : current.ownerEmail,
        senderName: sig.signerName,
        isFromPro: asPro,
        text:
            'وقّع $roleTitle (${sig.signerName}) على العقد (${updatedContract.contractNumber}) — بانتظار توقيع الطرف الثاني لتفعيله.',
        createdAt: now,
        offerId: accepted.id,
        isSystemScopeNotice: true,
        isReadByOwner: !asPro,
        isReadByPro: asPro,
        proParticipantId: accepted.proId,
        proParticipantName: accepted.proName,
      );
    }

    _requests[idx] = current.copyWith(
      contract: updatedContract,
      messages: [...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return updatedContract;
  }

  /// إرسال تحديث تقدم ميداني وصور مؤرخة لمرحلة تنفيذية من طرف مقدّم الخدمة (الشاشات `12–13`).
  ProjectContract? submitStageProgressUpdate({
    required String requestId,
    required String stageId,
    required String proName,
    required int progressPercent,
    required String notes,
    List<StagePhotoRecord> photos = const <StagePhotoRecord>[],
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    if (contract == null ||
        accepted == null ||
        contract.status != ContractStatus.active) {
      return null;
    }

    final stageIdx = contract.stages.indexWhere((s) => s.stageId == stageId);
    if (stageIdx == -1) return null;
    final stage = contract.stages[stageIdx];

    final hasEarlierUnaccepted = contract.stages.any(
      (s) =>
          s.sequenceNo < stage.sequenceNo &&
          s.status != ProjectStageStatus.accepted,
    );
    if (stage.status == ProjectStageStatus.accepted ||
        (stage.status == ProjectStageStatus.pending && hasEarlierUnaccepted)) {
      return null;
    }

    final clamped = progressPercent.clamp(0, 100);
    final now = DateTime.now();
    final cleanNotes = notes.trim().isNotEmpty
        ? notes.trim()
        : (clamped >= 100
            ? 'اكتملت أعمال المرحلة بنسبة 100% وجاهزة للمعاينة والاستلام.'
            : 'تم تحديث نسبة الإنجاز الميداني إلى $clamped%.');

    final update = StageUpdateRecord(
      updateId: 'upd_${stageId}_${stage.updates.length + 1}_${now.microsecondsSinceEpoch}',
      stageId: stageId,
      authorRole: 'pro',
      authorName: proName.trim().isNotEmpty ? proName.trim() : accepted.proName,
      updateType: StageUpdateType.progress,
      progressPercentSnapshot: clamped,
      notes: cleanNotes,
      photos: List<StagePhotoRecord>.unmodifiable(photos),
      createdAt: now,
    );

    final nextStageStatus = clamped >= 100
        ? ProjectStageStatus.awaitingHandover
        : ProjectStageStatus.inProgress;

    final nextStages = List<ProjectStageRecord>.from(contract.stages);
    nextStages[stageIdx] = stage.copyWith(
      progress: clamped,
      status: nextStageStatus,
      clearCorrectionNotes: clamped >= 100,
      updates: <StageUpdateRecord>[...stage.updates, update],
    );

    final eventTitle = clamped >= 100
        ? 'أنهى مقدّم الخدمة المرحلة ${stage.sequenceNo} (${stage.name}) وطلب الاستلام'
        : 'تحديث تقدم المرحلة ${stage.sequenceNo} (${stage.name}) إلى $clamped%';

    final nextContract = contract.copyWith(
      stages: nextStages,
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_upd_${contract.events.length + 1}',
          title: eventTitle,
          actorName: update.authorName,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_stg_${current.messages.length + 1}',
      senderEmail: accepted.proName,
      senderName: update.authorName,
      isFromPro: true,
      text: clamped >= 100
          ? 'المرحلة ${stage.sequenceNo} «${stage.name}» اكتملت بنسبة 100% وبانتظار استلامك.'
          : 'تحديث ميداني للمرحلة ${stage.sequenceNo} «${stage.name}» ($clamped%): $cleanNotes',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: false,
      isReadByPro: true,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// قرار صاحب المشروع على المرحلة الجاهزة للاستلام (`استلمت المرحلة` أو `أطلب تصحيحاً`).
  ProjectContract? respondToStageHandover({
    required String requestId,
    required String stageId,
    required String ownerName,
    required bool accept,
    String notes = '',
    StagePhotoRecord? defectPhoto,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    if (contract == null ||
        accepted == null ||
        contract.status != ContractStatus.active) {
      return null;
    }

    final stageIdx = contract.stages.indexWhere((s) => s.stageId == stageId);
    if (stageIdx == -1) return null;
    final stage = contract.stages[stageIdx];
    if (stage.status != ProjectStageStatus.awaitingHandover) return null;

    final cleanNotes = notes.trim();
    if (!accept && cleanNotes.isEmpty) return null;

    final now = DateTime.now();
    final actor =
        ownerName.trim().isNotEmpty ? ownerName.trim() : current.ownerName;

    final update = StageUpdateRecord(
      updateId: 'upd_${stageId}_${stage.updates.length + 1}_${now.microsecondsSinceEpoch}',
      stageId: stageId,
      authorRole: 'owner',
      authorName: actor,
      updateType: accept
          ? StageUpdateType.handoverAccept
          : StageUpdateType.correctionRequest,
      progressPercentSnapshot: accept ? 100 : 85,
      notes: accept
          ? (cleanNotes.isNotEmpty
              ? cleanNotes
              : 'تمت معاينة الأعمال واستلام المرحلة وفق المتفق عليه.')
          : cleanNotes,
      photos: (!accept && defectPhoto != null)
          ? <StagePhotoRecord>[defectPhoto]
          : const <StagePhotoRecord>[],
      createdAt: now,
    );

    final nextStages = List<ProjectStageRecord>.from(contract.stages);
    if (accept) {
      nextStages[stageIdx] = stage.copyWith(
        progress: 100,
        status: ProjectStageStatus.accepted,
        clearCorrectionNotes: true,
        acceptedAt: now,
        updates: <StageUpdateRecord>[...stage.updates, update],
      );

      // فتح المرحلة التالية المعلّقة تلقائياً
      final nextPendingIdx = nextStages.indexWhere(
        (s) =>
            s.sequenceNo > stage.sequenceNo &&
            s.status == ProjectStageStatus.pending,
      );
      if (nextPendingIdx != -1) {
        nextStages[nextPendingIdx] = nextStages[nextPendingIdx].copyWith(
          status: ProjectStageStatus.inProgress,
        );
      }
    } else {
      nextStages[stageIdx] = stage.copyWith(
        progress: 85,
        status: ProjectStageStatus.correctionRequested,
        correctionNotes: cleanNotes,
        updates: <StageUpdateRecord>[...stage.updates, update],
      );
    }

    final eventTitle = accept
        ? 'استلم صاحب المشروع المرحلة ${stage.sequenceNo} (${stage.name}) واعتمدها'
        : 'طلب صاحب المشروع تصحيحاً على المرحلة ${stage.sequenceNo} (${stage.name})';

    final nextContract = contract.copyWith(
      stages: nextStages,
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_ho_${contract.events.length + 1}',
          title: eventTitle,
          actorName: actor,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_ho_${current.messages.length + 1}',
      senderEmail: current.ownerEmail,
      senderName: actor,
      isFromPro: false,
      text: accept
          ? 'تم استلام المرحلة ${stage.sequenceNo} «${stage.name}» بنجاح.'
          : 'مطلوب تصحيح في المرحلة ${stage.sequenceNo} «${stage.name}»: $cleanNotes',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: true,
      isReadByPro: false,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// إنشاء طلب ملحق تغيير مستقل (`change_agreements`) دون المساس ببنود العقد الأصلي.
  ProjectContract? requestChangeAgreement({
    required String requestId,
    required bool asPro,
    required String requesterName,
    required String reason,
    required String scopeDeltaText,
    required double priceDelta,
    required int durationDeltaDays,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    if (contract == null ||
        accepted == null ||
        contract.status != ContractStatus.active) {
      return null;
    }

    final cleanReason = reason.trim();
    final cleanScope = scopeDeltaText.trim();
    if (cleanReason.isEmpty || cleanScope.isEmpty) return null;

    final now = DateTime.now();
    final seq = contract.changeAgreements.length + 1;
    final role = asPro ? 'pro' : 'owner';
    final actor = requesterName.trim().isNotEmpty
        ? requesterName.trim()
        : (asPro ? accepted.proName : current.ownerName);

    final addendum = ChangeAgreementRecord(
      id: 'chg_${contract.contractId}_$seq',
      sequenceNumber: seq,
      requestedByRole: role,
      requestedByName: actor,
      reason: cleanReason,
      scopeDeltaText: cleanScope,
      priceDelta: priceDelta,
      durationDeltaDays: durationDeltaDays,
      status: ChangeAgreementStatus.pendingCounterparty,
      ownerApprovedAt: asPro ? null : now,
      proApprovedAt: asPro ? now : null,
      createdAt: now,
    );

    final nextContract = contract.copyWith(
      changeAgreements: <ChangeAgreementRecord>[
        ...contract.changeAgreements,
        addendum,
      ],
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_chg_req_$seq',
          title: 'تم تقديم طلب ملحق تغيير رقم #$seq: $cleanReason',
          actorName: actor,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_chg_$seq',
      senderEmail: asPro ? accepted.proName : current.ownerEmail,
      senderName: actor,
      isFromPro: asPro,
      text:
          'تم تقديم ملحق تغيير #$seq ($cleanReason) — بانتظار موافقة الطرف الثاني.',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: !asPro,
      isReadByPro: asPro,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// اعتماد أو رفض ملحق التغيير من الطرف المقابل فقط (يمنع الاعتماد الذاتي).
  ProjectContract? respondToChangeAgreement({
    required String requestId,
    required String changeId,
    required bool asPro,
    required String responderName,
    required bool approve,
    String rejectionNote = '',
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    if (contract == null ||
        accepted == null ||
        contract.status != ContractStatus.active) {
      return null;
    }

    final cIdx = contract.changeAgreements.indexWhere((c) => c.id == changeId);
    if (cIdx == -1) return null;
    final target = contract.changeAgreements[cIdx];
    final responderRole = asPro ? 'pro' : 'owner';
    if (target.status != ChangeAgreementStatus.pendingCounterparty ||
        target.requestedByRole == responderRole) {
      return null;
    }

    final now = DateTime.now();
    final actor = responderName.trim().isNotEmpty
        ? responderName.trim()
        : (asPro ? accepted.proName : current.ownerName);

    final updatedItem = target.copyWith(
      status: approve
          ? ChangeAgreementStatus.approved
          : ChangeAgreementStatus.rejected,
      ownerApprovedAt: (approve && !asPro) ? now : target.ownerApprovedAt,
      proApprovedAt: (approve && asPro) ? now : target.proApprovedAt,
      rejectionNote: (!approve && rejectionNote.trim().isNotEmpty)
          ? rejectionNote.trim()
          : null,
    );

    final nextList = List<ChangeAgreementRecord>.from(contract.changeAgreements);
    nextList[cIdx] = updatedItem;

    final nextEndDate = (approve && contract.endDate != null)
        ? contract.endDate!.add(Duration(days: target.durationDeltaDays))
        : contract.endDate;

    final nextContract = contract.copyWith(
      endDate: nextEndDate,
      changeAgreements: nextList,
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_chg_res_${target.sequenceNumber}',
          title: approve
              ? 'تم اعتماد ملحق التغيير #${target.sequenceNumber} من الطرفين'
              : 'تم رفض ملحق التغيير #${target.sequenceNumber} وبقي العقد الأصلي سارياً',
          actorName: actor,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_chg_res_${current.messages.length + 1}',
      senderEmail: asPro ? accepted.proName : current.ownerEmail,
      senderName: actor,
      isFromPro: asPro,
      text: approve
          ? 'تم اعتماد ملحق التغيير #${target.sequenceNumber} وتحديث القيمة والمدة المعتمدة للعقد.'
          : 'تم رفض ملحق التغيير #${target.sequenceNumber} وبقي العقد الأصلي دون تغيير.',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: !asPro,
      isReadByPro: asPro,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// الإغلاق الطبيعي للمشروع بعد استلام جميع المراحل بنسبة 100%.
  ProjectContract? closeCompletedContract({
    required String requestId,
    required String ownerName,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    if (contract == null || accepted == null || !contract.canOwnerCloseNaturally) {
      return null;
    }

    final now = DateTime.now();
    final actor =
        ownerName.trim().isNotEmpty ? ownerName.trim() : current.ownerName;

    final nextContract = contract.copyWith(
      status: ContractStatus.completed,
      closedAt: now,
      clearPendingTermination: true,
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_completed',
          title: 'تم إغلاق العقد والمشروع رسمياً كمكتمل بعد استلام جميع المراحل',
          actorName: actor,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_closed_${current.messages.length + 1}',
      senderEmail: current.ownerEmail,
      senderName: actor,
      isFromPro: false,
      text:
          'تم إغلاق المشروع والعقد (${contract.contractNumber}) بنجاح كمكتمل.',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: true,
      isReadByPro: false,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// تقديم طلب إنهاء توافقي للعقد يتطلب تأكيد الطرف الثاني.
  ProjectContract? requestMutualTermination({
    required String requestId,
    required bool asPro,
    required String requesterName,
    required String reason,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    if (contract == null ||
        accepted == null ||
        contract.status != ContractStatus.active ||
        contract.pendingTermination != null) {
      return null;
    }

    final cleanReason = reason.trim();
    if (cleanReason.isEmpty) return null;
    final now = DateTime.now();
    final actor = requesterName.trim().isNotEmpty
        ? requesterName.trim()
        : (asPro ? accepted.proName : current.ownerName);

    final summary =
        'المراحل المستلمة: ${contract.acceptedStagesCount} من ${contract.stages.length}';

    final nextContract = contract.copyWith(
      pendingTermination: MutualTerminationRequest(
        requestedByRole: asPro ? 'pro' : 'owner',
        requestedByName: actor,
        reason: cleanReason,
        acceptedStagesSummary: summary,
        requestedAt: now,
      ),
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_term_req_${contract.events.length + 1}',
          title: 'طلب إنهاء العقد بالتراضي (بانتظار تأكيد الطرف الثاني)',
          actorName: actor,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_term_req_${current.messages.length + 1}',
      senderEmail: asPro ? accepted.proName : current.ownerEmail,
      senderName: actor,
      isFromPro: asPro,
      text:
          'قدّم $actor طلباً لإنهاء العقد بالتراضي ($cleanReason) — بانتظار قرار الطرف الثاني.',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: !asPro,
      isReadByPro: asPro,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// اعتماد أو رفض طلب الإنهاء التوافقي من الطرف المقابل.
  ProjectContract? respondToMutualTermination({
    required String requestId,
    required bool asPro,
    required String responderName,
    required bool approve,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    final pending = contract?.pendingTermination;
    if (contract == null ||
        accepted == null ||
        pending == null ||
        contract.status != ContractStatus.active) {
      return null;
    }

    final responderRole = asPro ? 'pro' : 'owner';
    if (pending.requestedByRole == responderRole) return null;

    final now = DateTime.now();
    final actor = responderName.trim().isNotEmpty
        ? responderName.trim()
        : (asPro ? accepted.proName : current.ownerName);

    final nextContract = contract.copyWith(
      status: approve ? ContractStatus.mutuallyTerminated : ContractStatus.active,
      closedAt: approve ? now : null,
      clearPendingTermination: true,
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_term_res_${contract.events.length + 1}',
          title: approve
              ? 'تم تأكيد إنهاء العقد بالتراضي من الطرفين وحفظ السجل التاريخي'
              : 'رُفض طلب الإنهاء التوافقي واستمر العقد في حالته النشطة',
          actorName: actor,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_term_res_${current.messages.length + 1}',
      senderEmail: asPro ? accepted.proName : current.ownerEmail,
      senderName: actor,
      isFromPro: asPro,
      text: approve
          ? 'تم إنهاء العقد (${contract.contractNumber}) بالتراضي بين الطرفين مع حفظ كامل السجل.'
          : 'تم رفض طلب الإنهاء التوافقي واستمر العمل بالعقد النشط.',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: !asPro,
      isReadByPro: asPro,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// تصعيد خلاف تعاقدي لإدارة بُنيان وتجميد إجراءات الإغلاق (`disputes`).
  ProjectContract? openContractDispute({
    required String requestId,
    required bool asPro,
    required String openerName,
    required String reason,
    String? evidenceAssetPath,
    String? evidenceCaption,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    if (contract == null ||
        accepted == null ||
        contract.status != ContractStatus.active) {
      return null;
    }

    final cleanReason = reason.trim();
    if (cleanReason.isEmpty) return null;

    final now = DateTime.now();
    final actor = openerName.trim().isNotEmpty
        ? openerName.trim()
        : (asPro ? accepted.proName : current.ownerName);

    final dispute = ContractDisputeRecord(
      id: 'dsp_${contract.contractId}_${contract.disputes.length + 1}',
      openedByRole: asPro ? 'pro' : 'owner',
      openedByName: actor,
      reason: cleanReason,
      evidenceAssetPath: evidenceAssetPath,
      evidenceCaption: evidenceCaption,
      status: DisputeStatus.open,
      createdAt: now,
    );

    final nextContract = contract.copyWith(
      status: ContractStatus.disputed,
      clearPendingTermination: true,
      disputes: <ContractDisputeRecord>[...contract.disputes, dispute],
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_dispute_${contract.disputes.length + 1}',
          title: 'تم رفع خلاف تعاقدي لإدارة بُنيان وتجميد إغلاق العقد مؤقتاً',
          actorName: actor,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_dsp_${current.messages.length + 1}',
      senderEmail: asPro ? accepted.proName : current.ownerEmail,
      senderName: actor,
      isFromPro: asPro,
      text:
          'تم رفع خلاف على العقد (${contract.contractNumber}) لإدارة بُنيان: $cleanReason',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: !asPro,
      isReadByPro: asPro,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// فصل إداري لملف النزاع (جاهز لربط لوحة الإدارة في الدفعة 4).
  ProjectContract? resolveContractDispute({
    required String requestId,
    required String disputeId,
    required String adminName,
    required String resolutionNote,
    required bool restoreToActive,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    if (contract == null) return null;
    final dIdx = contract.disputes.indexWhere((d) => d.id == disputeId);
    if (dIdx == -1) return null;
    final cleanNote = resolutionNote.trim();
    if (cleanNote.isEmpty) return null;

    final now = DateTime.now();
    final nextDisputes = List<ContractDisputeRecord>.from(contract.disputes);
    nextDisputes[dIdx] = nextDisputes[dIdx].copyWith(
      status: DisputeStatus.resolved,
      adminResolutionNote: cleanNote,
      resolvedAt: now,
    );

    final nextContract = contract.copyWith(
      status: restoreToActive
          ? ContractStatus.active
          : ContractStatus.mutuallyTerminated,
      closedAt: restoreToActive ? null : now,
      disputes: nextDisputes,
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_dsp_resolved_${dIdx + 1}',
          title: 'تم الفصل الإداري في الخلاف وتحديث حالة العقد',
          actorName: adminName,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    _requests[idx] = current.copyWith(contract: nextContract);
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// إرسال تقييم واحد نهائي بعد إغلاق العقد (`reviews`).
  ProjectContract? submitContractReview({
    required String requestId,
    required String reviewerName,
    required int rating,
    List<String> qualityTags = const <String>[],
    required String comment,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final accepted = current.acceptedOffer;
    if (contract == null || accepted == null || !contract.isEligibleForReview) {
      return null;
    }

    final cleanComment = comment.trim();
    if (cleanComment.isEmpty || rating < 1 || rating > 5) return null;

    final now = DateTime.now();
    final actor =
        reviewerName.trim().isNotEmpty ? reviewerName.trim() : current.ownerName;

    final review = ProjectReviewRecord(
      id: 'rev_${contract.contractId}',
      contractId: contract.contractId,
      reviewerName: actor,
      proId: accepted.proId,
      rating: rating,
      qualityTags: List<String>.unmodifiable(qualityTags),
      comment: cleanComment,
      createdAt: now,
    );

    final nextContract = contract.copyWith(
      review: review,
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_review_submitted',
          title: 'أضاف صاحب المشروع تقييماً رسمياً للعقد ($rating من 5 نجوم)',
          actorName: actor,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    final noticeMsg = RequestMessage(
      id: 'msg_${requestId}_rev_${current.messages.length + 1}',
      senderEmail: current.ownerEmail,
      senderName: actor,
      isFromPro: false,
      text: 'تم نشر تقييم المشروع ($rating/5): $cleanComment',
      createdAt: now,
      offerId: accepted.id,
      isSystemScopeNotice: true,
      isReadByOwner: true,
      isReadByPro: false,
      proParticipantId: accepted.proId,
      proParticipantName: accepted.proName,
    );

    _requests[idx] = current.copyWith(
      contract: nextContract,
      messages: <RequestMessage>[...current.messages, noticeMsg],
    );
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// ردّ رسمي واحد من مقدّم الخدمة على تقييم صاحب المشروع (`reviews.pro_reply`).
  ProjectContract? replyToContractReview({
    required String requestId,
    required String proName,
    required String reply,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final current = _requests[idx];
    final contract = current.contract;
    final existingReview = contract?.review;
    if (contract == null ||
        existingReview == null ||
        existingReview.proReply != null) {
      return null;
    }

    final cleanReply = reply.trim();
    if (cleanReply.isEmpty) return null;

    final now = DateTime.now();
    final updatedReview = existingReview.copyWith(
      proReply: cleanReply,
      proRepliedAt: now,
    );

    final nextContract = contract.copyWith(
      review: updatedReview,
      events: <ContractAuditEvent>[
        ...contract.events,
        ContractAuditEvent(
          id: 'ev_${contract.contractId}_review_replied',
          title: 'أضاف مقدّم الخدمة رداً رسمياً على تقييم المشروع',
          actorName: proName,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    _requests[idx] = current.copyWith(contract: nextContract);
    _saveToDisk();
    notifyListeners();
    return nextContract;
  }

  /// إثراء ملف المهني العام بنتائج العقود المكتملة وتقييمات العملاء الفعلية عبر بُنيان.
  DirectoryProProfile enrichProProfileWithContractStats(
    DirectoryProProfile base,
  ) {
    var addedCompleted = 0;
    final newReviews = <ProClientReview>[];
    var addedRatingSum = 0.0;

    for (final req in _requests) {
      final contract = req.contract;
      final accepted = req.acceptedOffer;
      if (contract == null || accepted == null || accepted.proId != base.id) {
        continue;
      }
      if (contract.status == ContractStatus.completed) {
        addedCompleted++;
      }
      final rev = contract.review;
      if (rev != null) {
        final dateStr =
            '${rev.createdAt.year}/${rev.createdAt.month.toString().padLeft(2, '0')}';
        final replyDateStr = rev.proRepliedAt != null
            ? '${rev.proRepliedAt!.year}/${rev.proRepliedAt!.month.toString().padLeft(2, '0')}'
            : null;
        newReviews.add(
          ProClientReview(
            id: rev.id,
            clientName: rev.reviewerName,
            projectContext: '${req.workType} • ${req.locationLabel}',
            rating: rev.rating.toDouble(),
            dateLabel: dateStr,
            comment: rev.comment,
            proReply: rev.proReply,
            proReplyDate: replyDateStr,
          ),
        );
        addedRatingSum += rev.rating;
      }
    }

    if (addedCompleted == 0 && newReviews.isEmpty) {
      return base;
    }

    final totalReviewsCount = base.reviewCount + newReviews.length;
    final baseRatingSum = (base.rating ?? 0.0) * base.reviewCount;
    final updatedRating = totalReviewsCount > 0
        ? double.parse(
            ((baseRatingSum + addedRatingSum) / totalReviewsCount)
                .toStringAsFixed(1),
          )
        : base.rating;

    return DirectoryProProfile(
      id: base.id,
      name: base.name,
      categoryId: base.categoryId,
      categoryTitle: base.categoryTitle,
      servicesProvided: base.servicesProvided,
      headquarters: base.headquarters,
      coverages: base.coverages,
      portfolioAssets: base.portfolioAssets,
      yearsExperience: base.yearsExperience,
      completedProjectsCount: base.completedProjectsCount + addedCompleted,
      bio: base.bio,
      foundedYear: base.foundedYear,
      albums: base.albums,
      reviews: <ProClientReview>[...newReviews, ...base.reviews],
      isVerified: base.isVerified,
      rating: updatedRating,
      reviewCount: totalReviewsCount,
    );
  }

  /// اعتذار المالك أو رفض عرض معيّن مع توضيح السبب في سلسلة المهني المعني (`L18`).
  bool declineOffer({
    required String requestId,
    required String offerId,
    required String reason,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return false;
    final current = _requests[idx];
    final target = current.findOfferById(offerId);
    if (target == null || target.status == PriceOfferStatus.accepted) {
      return false;
    }

    final cleanReason = reason.trim().isNotEmpty
        ? reason.trim()
        : 'تم اختيار عرض أنسب لمتطلبات المشروع.';
    final now = DateTime.now();

    final updatedOffers = current.offers.map((offer) {
      if (offer.id != offerId) return offer;
      return offer.copyWith(
        status: PriceOfferStatus.declined,
        declineReason: cleanReason,
        updatedAt: now,
      );
    }).toList();

    final declineMsg = RequestMessage(
      id: 'msg_${requestId}_decline_${current.messages.length + 1}',
      senderEmail: current.ownerEmail,
      senderName: current.ownerName,
      isFromPro: false,
      text:
          'اعتذر المالك عن عرض السعر (${target.code}): $cleanReason',
      createdAt: now,
      offerId: target.id,
      isSystemScopeNotice: true,
      isReadByOwner: true,
      isReadByPro: false,
      proParticipantId: target.proId,
      proParticipantName: target.proName,
    );

    _requests[idx] = current.copyWith(
      offers: updatedOffers,
      messages: [...current.messages, declineMsg],
    );
    _saveToDisk();
    notifyListeners();
    return true;
  }

  /// توثيق لحظة اطلاع المالك على العروض المرسلة (`M12 Read Receipt`).
  void markOffersViewedByOwner(String requestId) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    final now = DateTime.now();
    var changed = false;
    final updatedOffers = current.offers.map((o) {
      if (o.status != PriceOfferStatus.draft && o.viewedByOwnerAt == null) {
        changed = true;
        return o.copyWith(viewedByOwnerAt: now);
      }
      return o;
    }).toList();
    if (!changed) return;
    _requests[idx] = current.copyWith(offers: updatedOffers);
    _saveToDisk();
    notifyListeners();
  }

  /// تحديث مرحلة متابعة الفرصة لدى المهني (`Houzz Pro Lead Stage`).
  void updateProLeadStage({
    required String requestId,
    required String proId,
    required ProLeadStage stage,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    final nextStages = Map<String, ProLeadStage>.from(current.proStages)
      ..[proId] = stage;
    _requests[idx] = current.copyWith(proStages: nextStages);
    _saveToDisk();
    notifyListeners();
  }

  /// إضافة ملاحظة معاينة خاصة بالمهني لا تظهر للعميل (`L16 Private Notes`).
  void addProPrivateNote({
    required String requestId,
    required String proId,
    required String note,
  }) {
    final clean = note.trim();
    if (clean.isEmpty) return;
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    final nextNotes = Map<String, List<String>>.from(current.proPrivateNotes);
    final existing = List<String>.from(nextNotes[proId] ?? const <String>[])
      ..insert(0, clean);
    nextNotes[proId] = existing;
    _requests[idx] = current.copyWith(proPrivateNotes: nextNotes);
    _saveToDisk();
    notifyListeners();
  }

  void deleteProPrivateNote({
    required String requestId,
    required String proId,
    required int index,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    final existing =
        List<String>.from(current.proPrivateNotes[proId] ?? const <String>[]);
    if (index < 0 || index >= existing.length) return;
    existing.removeAt(index);
    final nextNotes = Map<String, List<String>>.from(current.proPrivateNotes)
      ..[proId] = existing;
    _requests[idx] = current.copyWith(proPrivateNotes: nextNotes);
    _saveToDisk();
    notifyListeners();
  }

  /// إرفاق ملف أو صورة موقع ضمن ملفات الفرصة السياقية (`M13 Files`).
  void addSharedLeadFile({
    required String requestId,
    required String proId,
    required String fileName,
  }) {
    final clean = fileName.trim();
    if (clean.isEmpty) return;
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    final existing =
        List<String>.from(current.proSharedFiles[proId] ?? const <String>[]);
    if (!existing.contains(clean)) {
      existing.add(clean);
      final nextFiles = Map<String, List<String>>.from(current.proSharedFiles)
        ..[proId] = existing;
      _requests[idx] = current.copyWith(proSharedFiles: nextFiles);
      _saveToDisk();
      notifyListeners();
    }
  }

  final List<EstimateTemplate> _customTemplates = <EstimateTemplate>[];

  static const List<EstimateTemplate> _builtInTemplates = <EstimateTemplate>[
    EstimateTemplate(
      id: 'tpl_eng_design',
      title: 'قالب تصميم مخططات وإشراف هندسي',
      categoryId: 'engineering',
      coverageType: OfferCoverageType.designAndSupervision,
      pricingMode: OfferPricingMode.itemizedUnits,
      defaultDurationDays: 21,
      lineItems: <OfferLineItem>[
        OfferLineItem(
          id: 'tpl_i1',
          title: 'إعداد المخططات المعمارية والإنشائية المعتمدة',
          unit: 'م²',
          quantity: 250,
          unitPrice: 12,
        ),
        OfferLineItem(
          id: 'tpl_i2',
          title: 'زيارات إشراف ميداني وتقارير استلام صبات',
          unit: 'مقطوعية',
          quantity: 1,
          unitPrice: 2000,
        ),
      ],
      milestones: <OfferMilestone>[
        OfferMilestone(
          id: 'tpl_m1',
          title: 'تسليم المسودة المعمارية والواجهات',
          percentage: 40,
          estimatedDays: 7,
        ),
        OfferMilestone(
          id: 'tpl_m2',
          title: 'تسليم المخططات الإنشائية والتنفيذية النهائية',
          percentage: 60,
          estimatedDays: 14,
        ),
      ],
      includedScope: 'المخططات المعمارية والإنشائية وجدول الكميات الأولي وزيارات الإشراف المتفق عليها.',
      excludedScope: 'رسوم التراخيص البلدية وفحص التربة المخبري إن لزم.',
    ),
    EstimateTemplate(
      id: 'tpl_contract_bone',
      title: 'قالب مقاولة بناء عظم بالمتر المربع',
      categoryId: 'contracting',
      coverageType: OfferCoverageType.laborOnly,
      pricingMode: OfferPricingMode.itemizedUnits,
      defaultDurationDays: 45,
      lineItems: <OfferLineItem>[
        OfferLineItem(
          id: 'tpl_c1',
          title: 'مصنعية نجارة وحدادة وصب قواعد وأعمدة وأسقف',
          unit: 'م²',
          quantity: 300,
          unitPrice: 45,
        ),
        OfferLineItem(
          id: 'tpl_c2',
          title: 'بناء الجدران البلك والياجور مع العزل الأولي',
          unit: 'م²',
          quantity: 260,
          unitPrice: 15,
        ),
      ],
      milestones: <OfferMilestone>[
        OfferMilestone(
          id: 'tpl_cm1',
          title: 'إنجاز القواعد والميدات والرقاب',
          percentage: 35,
          estimatedDays: 15,
        ),
        OfferMilestone(
          id: 'tpl_cm2',
          title: 'صب الأعمدة والسقف الأول',
          percentage: 40,
          estimatedDays: 15,
        ),
        OfferMilestone(
          id: 'tpl_cm3',
          title: 'تسليم المباني ونظافة الموقع',
          percentage: 25,
          estimatedDays: 15,
        ),
      ],
      includedScope: 'الأيدي العاملة والشدات الخشبية والمعدنية وفق المخطط الإنشائي.',
      excludedScope: 'قيمة الحديد والإسمنت والخرسانة والبلوك والماء.',
    ),
    EstimateTemplate(
      id: 'tpl_craft_finish',
      title: 'قالب تشطيبات كهرباء وسباكة / لياسة',
      categoryId: 'craftsmen',
      coverageType: OfferCoverageType.laborOnly,
      pricingMode: OfferPricingMode.itemizedUnits,
      defaultDurationDays: 14,
      lineItems: <OfferLineItem>[
        OfferLineItem(
          id: 'tpl_f1',
          title: 'تأسيس وتمديد نقاط الشبكة والاختبار بالضغط',
          unit: 'نقطة',
          quantity: 35,
          unitPrice: 80,
        ),
      ],
      milestones: <OfferMilestone>[
        OfferMilestone(
          id: 'tpl_fm1',
          title: 'التأسيس والاختبار قبل القصارة',
          percentage: 60,
          estimatedDays: 8,
        ),
        OfferMilestone(
          id: 'tpl_fm2',
          title: 'التركيب النهائي بعد الدهان',
          percentage: 40,
          estimatedDays: 6,
        ),
      ],
      includedScope: 'التركيب والاختبار الميداني وضمان خلو التمديدات من التسريب.',
      excludedScope: 'تكلفة الأدوات الصحية أو المفاتيح والكابلات.',
    ),
    EstimateTemplate(
      id: 'tpl_materials_supply',
      title: 'قالب توريد مواد بناء وإيصال للموقع',
      categoryId: 'materials',
      coverageType: OfferCoverageType.laborAndMaterials,
      pricingMode: OfferPricingMode.itemizedUnits,
      defaultDurationDays: 5,
      lineItems: <OfferLineItem>[
        OfferLineItem(
          id: 'tpl_s1',
          title: 'توريد الكميات المعتمدة مع النقل والتنزيل للموقع',
          unit: 'طقم',
          quantity: 1,
          unitPrice: 4500,
        ),
      ],
      milestones: <OfferMilestone>[
        OfferMilestone(
          id: 'tpl_sm1',
          title: 'تسليم كامل المواد في الموقع وفحص الجودة',
          percentage: 100,
          estimatedDays: 5,
        ),
      ],
      includedScope: 'قيمة المواد الأصلية شاملة النقل والتنزيل لموقع المشروع.',
    ),
  ];

  List<EstimateTemplate> templatesForCategory(String? categoryId) {
    final all = <EstimateTemplate>[
      ..._customTemplates,
      ..._builtInTemplates,
    ];
    if (categoryId == null || categoryId.isEmpty) return all;
    final matching = all.where((t) => t.categoryId == categoryId).toList();
    final others = all.where((t) => t.categoryId != categoryId).toList();
    return <EstimateTemplate>[...matching, ...others];
  }

  EstimateTemplate saveCustomTemplate({
    required String title,
    required String categoryId,
    required OfferCoverageType coverageType,
    required OfferPricingMode pricingMode,
    required int durationDays,
    required List<OfferLineItem> lineItems,
    required List<OfferMilestone> milestones,
    required String includedScope,
    String excludedScope = '',
  }) {
    final saved = EstimateTemplate(
      id: 'tpl_custom_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      categoryId: categoryId,
      coverageType: coverageType,
      pricingMode: pricingMode,
      defaultDurationDays: durationDays,
      lineItems: List<OfferLineItem>.unmodifiable(lineItems),
      milestones: List<OfferMilestone>.unmodifiable(milestones),
      includedScope: includedScope.trim(),
      excludedScope: excludedScope.trim(),
      isCustom: true,
    );
    _customTemplates.insert(0, saved);
    notifyListeners();
    return saved;
  }

  /// جميع عروض الأسعار المقدمة من مهني محدد عبر الطلبات.
  List<PriceOffer> offersByPro(String? proId) {
    if (proId == null || proId.isEmpty) return const <PriceOffer>[];
    final result = <PriceOffer>[];
    for (final req in _requests) {
      for (final offer in req.offers) {
        if (offer.proId == proId) {
          result.add(offer);
        }
      }
    }
    result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return result;
  }

  /// إدراج فرصتين واقعيتين للمعاينة اليدوية عندما تكون قائمة الفرص الواردة للمهني فارغة.
  void seedDemoLeadsForPro(DirectoryProProfile pro) {
    final workType = pro.servicesProvided.isNotEmpty
        ? pro.servicesProvided.first
        : 'تصميم خرائط ومخططات معمارية وإنشائية';

    String govId = 'amanat_alasimah';
    String govName = 'أمانة العاصمة';
    String? dirId = 'sabain';
    String? dirName = 'السبعين';
    if (pro.coverages.isNotEmpty) {
      final firstCov = pro.coverages.values.first;
      govId = firstCov.governorateId;
      govName = firstCov.governorateName;
      if (!firstCov.coversEntireGovernorate &&
          firstCov.directorateIds.isNotEmpty) {
        dirId = firstCov.directorateIds.first;
        dirName = null;
      }
    }

    createRequest(
      ownerEmail: 'nabil.owner@bunyan.ye',
      ownerName: 'نبيل قاسم السامعي',
      ownerPhone: '774556677',
      projectTitle: 'طلب متاح — $workType',
      categoryId: pro.categoryId,
      categoryTitle: pro.categoryTitle,
      workType: workType,
      governorateId: govId,
      governorateName: govName,
      directorateId: dirId,
      directorateName: dirName,
      quickSpecs: const ['مبنى سكني قائم', 'البدء خلال أسبوعين'],
      description:
          'أحتاج مختصاً لتنفيذ $workType لمشروع سكني من 3 أدوار، والموقع جاهز للمعاينة وإرسال عرض السعر.',
      visibility: ServiceRequestVisibility.published,
    );

    createRequest(
      ownerEmail: 'khalid.owner@bunyan.ye',
      ownerName: 'خالد عبدالله الحميري',
      ownerPhone: '771998877',
      projectTitle: 'طلب مباشر — $workType',
      categoryId: pro.categoryId,
      categoryTitle: pro.categoryTitle,
      workType: workType,
      governorateId: govId,
      governorateName: govName,
      directorateId: dirId,
      directorateName: dirName,
      neighborhoodNote: 'حي حدة — جوار جولة المصباحي',
      quickSpecs: const ['فيلا سكنية جديدة', '450 م² تقريباً', 'عاجل'],
      description:
          'اطلعت على أعمالكم في بُنيان وأرغب في $workType. أرفقت مخطط الأرض الأولي وأنتظر ردكم وتحديد موعد المعاينة.',
      attachmentName: 'مخطط_الأرض_الأولي.pdf',
      visibility: ServiceRequestVisibility.direct,
      targetProId: pro.id,
      targetProName: pro.name,
    );
  }

  /// تحديد رسائل المحادثة السرية (`1-to-1`) كمقروءة عند فتحها من قِبل المالك أو المهني.
  void markThreadRead({
    required String requestId,
    required bool asPro,
    String? proParticipantId,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    var changed = false;

    final updatedMsgs = current.messages.map((m) {
      final belongsToThread = proParticipantId == null ||
          m.proParticipantId == null ||
          m.proParticipantId == proParticipantId;
      if (!belongsToThread) return m;

      if (asPro && !m.isFromPro && !m.isReadByPro) {
        changed = true;
        return m.copyWith(isReadByPro: true);
      }
      if (!asPro && m.isFromPro && !m.isReadByOwner) {
        changed = true;
        return m.copyWith(isReadByOwner: true);
      }
      return m;
    }).toList();

    if (!changed) return;
    _requests[idx] = current.copyWith(messages: updatedMsgs);
    _saveToDisk();
    notifyListeners();
  }

  List<ServiceRequest> requestsForOwner(String? ownerEmail) {
    if (ownerEmail == null || ownerEmail.trim().isEmpty) return const [];
    final norm = ownerEmail.trim().toLowerCase();
    return _requests.where((r) => r.ownerEmail == norm).toList();
  }

  /// الطلبات الواردة للمهني المعتمد: المباشرة الموجّهة له + المنشورة المطابقة لاختصاصه وتغطيته الجغرافية.
  List<ServiceRequest> incomingRequestsForPro(DirectoryProProfile? pro) {
    if (pro == null) return const [];
    return _requests.where((r) {
      if (r.visibility == ServiceRequestVisibility.direct) {
        return r.targetProId == pro.id;
      }
      return pro.isVerified &&
          pro.categoryId == r.categoryId &&
          pro.servicesProvided.contains(r.workType) &&
          pro.matchesLocation(
            governorateId: r.governorateId,
            directorateId: r.directorateId,
          );
    }).toList();
  }

  /// حساب عدد الرسائل غير المقروءة الحقيقي للمستخدم الحالي (معزول لكل سلسلة `1-to-1`).
  int unreadCountForUser({
    required String? userEmail,
    DirectoryProProfile? activePro,
  }) {
    if (userEmail == null || userEmail.trim().isEmpty) return 0;
    final norm = userEmail.trim().toLowerCase();
    var count = 0;

    for (final r in _requests) {
      final isOwnerOfReq = r.ownerEmail == norm;
      final isTargetPro = !isOwnerOfReq &&
          activePro != null &&
          r.stageForPro(activePro.id) != ProLeadStage.archived &&
          ((r.visibility == ServiceRequestVisibility.direct &&
                  r.targetProId == activePro.id) ||
              (r.visibility == ServiceRequestVisibility.published &&
                  activePro.isVerified &&
                  activePro.categoryId == r.categoryId &&
                  activePro.servicesProvided.contains(r.workType) &&
                  activePro.matchesLocation(
                    governorateId: r.governorateId,
                    directorateId: r.directorateId,
                  )));

      if (isOwnerOfReq) {
        for (final m in r.messages) {
          if (m.isFromPro && !m.isReadByOwner) {
            count++;
          }
        }
      } else if (isTargetPro) {
        for (final m in r.messagesForProThread(activePro.id)) {
          if (!m.isFromPro && !m.isReadByPro) {
            count++;
          }
        }
      }
    }
    return count;
  }

  /// خوارزمية التوصية والترتيب الموزون للمهنيين المناسبين للطلب وفق:
  /// 1) تطابق التخصص ونوع العمل (+40)
  /// 2) القرب والتغطية الجغرافية الدقيقة للمديرية أو المحافظة (+25 / +18)
  /// 3) معرض المشاريع المنفّذة (+15 للمطابقة، +8 للمعرض العام)
  /// 4) السمعة والخبرة مع توازن البدء البارد للجدد (+15)
  List<({DirectoryProProfile pro, int score, String reason})> rankRecommendedPros({
    required String categoryId,
    required String workType,
    required String governorateId,
    String? directorateId,
    String? directorateName,
    String? governorateName,
  }) {
    final allApproved = _directoryRepository
        .getAllProfiles()
        .where((p) => p.isVerified)
        .toList();

    final exactCandidates = allApproved.where((pro) {
      return pro.categoryId == categoryId &&
          pro.servicesProvided.contains(workType) &&
          pro.matchesLocation(
            governorateId: governorateId,
            directorateId: directorateId,
          );
    }).toList();

    final candidates = exactCandidates.isNotEmpty
        ? exactCandidates
        : allApproved.where((pro) {
            return pro.categoryId == categoryId &&
                pro.matchesLocation(
                  governorateId: governorateId,
                  directorateId: directorateId,
                );
          }).toList();

    final ranked = <({DirectoryProProfile pro, int score, String reason})>[];
    final areaLabel = directorateName ?? governorateName ?? 'منطقة المشروع';

    for (final pro in candidates) {
      var score = 0;
      final hasExactService = pro.servicesProvided.contains(workType);
      if (hasExactService) {
        score += 40;
      } else {
        score += 15;
      }

      final cov = pro.coverages[governorateId];
      final directDirMatch = directorateId != null &&
          cov != null &&
          cov.directorateIds.contains(directorateId);
      if (directDirMatch) {
        score += 25;
      } else {
        score += 18;
      }

      final matchingAlbum = pro.albums.any((a) => a.workType == workType);
      if (matchingAlbum) {
        score += 15;
      } else if (pro.hasPortfolio) {
        score += 8;
      }

      if (pro.completedProjectsCount > 0 && pro.rating != null) {
        score += (pro.rating! * 2).round() +
            (pro.completedProjectsCount >= 15 ? 5 : 2);
      } else {
        // توازن البدء البارد للمهني الجديد المعتمد من الإدارة
        score += 8;
      }

      final reasonParts = <String>[
        if (hasExactService) 'متخصص في $workType',
        'يخدم $areaLabel',
        if (matchingAlbum) 'لديه أعمال منفّذة مماثلة',
      ];

      ranked.add((
        pro: pro,
        score: score,
        reason: reasonParts.join(' • '),
      ));
    }

    ranked.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.pro.completedProjectsCount.compareTo(
        a.pro.completedProjectsCount,
      );
    });
    return ranked;
  }

  /// عدد ومهنيو الدليل المناسبون لاستلام الطلب المنشور.
  List<DirectoryProProfile> matchingVerifiedPros({
    required String categoryId,
    required String workType,
    required String governorateId,
    String? directorateId,
  }) {
    return rankRecommendedPros(
      categoryId: categoryId,
      workType: workType,
      governorateId: governorateId,
      directorateId: directorateId,
    ).map((e) => e.pro).toList();
  }
}

