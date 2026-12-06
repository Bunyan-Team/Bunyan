import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../domain/models/directory_pro_profile.dart';
import '../../domain/models/price_offer.dart';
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

  /// إرسال رسالة جديدة في سياق الطلب نفسه وتحديث حالته عند رد المهني.
  void sendMessage({
    required String requestId,
    required String senderEmail,
    required String senderName,
    required bool isFromPro,
    required String text,
    String? attachmentName,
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
    );

    final nextStatus =
        (isFromPro && current.status == ServiceRequestStatus.awaitingProReply)
            ? ServiceRequestStatus.replied
            : current.status;

    _requests[idx] = current.copyWith(
      status: nextStatus,
      messages: [...current.messages, nextMsg],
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

  /// إرسال عرض سعر جديد أو تحديث/تأكيد عرض قائم للمهني على نفس الطلب.
  PriceOffer submitOrUpdateOffer({
    required String requestId,
    required DirectoryProProfile pro,
    String? proContractTemplateName,
    required OfferCurrency currency,
    required OfferCoverageType coverageType,
    required OfferPricingMode pricingMode,
    double lumpSumAmount = 0,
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
      lineItems: List<OfferLineItem>.unmodifiable(lineItems),
      includedScope: includedScope.trim(),
      excludedScope: excludedScope.trim(),
      durationDays: durationDays,
      milestones: List<OfferMilestone>.unmodifiable(milestones),
      status: PriceOfferStatus.sent,
      createdAt: isUpdate ? current.offers[existingIdx].createdAt : now,
      updatedAt: now,
    );

    final nextOffers = List<PriceOffer>.from(current.offers);
    if (isUpdate) {
      nextOffers[existingIdx] = savedOffer;
    } else {
      nextOffers.insert(0, savedOffer);
    }

    final actionVerb = isUpdate ? 'تحديث وتأكيد' : 'إرسال';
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
    );

    final nextReqStatus = current.status == ServiceRequestStatus.offerAccepted
        ? ServiceRequestStatus.offerAccepted
        : ServiceRequestStatus.offersReceived;

    _requests[idx] = current.copyWith(
      status: nextReqStatus,
      offers: nextOffers,
      messages: [...current.messages, offerMsg],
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
    if (target == null) return false;
    if (target.isOutdatedForScope(current.scopeVersion)) return false;

    final now = DateTime.now();
    final updatedOffers = current.offers.map((offer) {
      if (offer.id == offerId) {
        return offer.copyWith(
          status: PriceOfferStatus.accepted,
          updatedAt: now,
        );
      }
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
    );

    _requests[idx] = current.copyWith(
      status: ServiceRequestStatus.offerAccepted,
      offers: updatedOffers,
      messages: [...current.messages, acceptMsg],
    );
    _saveToDisk();
    notifyListeners();
    return true;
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

  /// تحديد رسائل المحادثة كمقروءة عند فتحها من قِبل المالك أو المهني.
  void markThreadRead({
    required String requestId,
    required bool asPro,
  }) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final current = _requests[idx];
    var changed = false;

    final updatedMsgs = current.messages.map((m) {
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

  /// حساب عدد الرسائل غير المقروءة الحقيقي للمستخدم الحالي (يبدأ دائماً من 0 عند غياب رسائل جديدة).
  int unreadCountForUser({
    required String? userEmail,
    DirectoryProProfile? activePro,
  }) {
    if (userEmail == null || userEmail.trim().isEmpty) return 0;
    final norm = userEmail.trim().toLowerCase();
    var count = 0;

    for (final r in _requests) {
      final isOwnerOfReq = r.ownerEmail == norm;
      final isTargetPro = activePro != null &&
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

      for (final m in r.messages) {
        if (isOwnerOfReq && m.isFromPro && !m.isReadByOwner) {
          count++;
        } else if (isTargetPro && !m.isFromPro && !m.isReadByPro) {
          count++;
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

