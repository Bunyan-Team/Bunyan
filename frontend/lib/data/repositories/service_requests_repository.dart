import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../domain/models/directory_pro_profile.dart';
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
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;

    final current = _requests[idx];
    final nextMsg = RequestMessage(
      id: 'msg_${requestId}_${current.messages.length + 1}',
      senderEmail: senderEmail.trim().toLowerCase(),
      senderName: senderName.trim(),
      isFromPro: isFromPro,
      text: trimmed,
      createdAt: DateTime.now(),
      isReadByOwner: !isFromPro,
      isReadByPro: isFromPro,
    );

    _requests[idx] = current.copyWith(
      status: isFromPro ? ServiceRequestStatus.replied : current.status,
      messages: [...current.messages, nextMsg],
    );
    _saveToDisk();
    notifyListeners();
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

  /// الطلبات الواردة للمهني الموثق: المباشرة الموجّهة له + المنشورة المطابقة لاختصاصه وتغطيته الجغرافية.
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

  /// عدد ومهنيو الدليل المؤهلون لاستلام الطلب المنشور (محرك التوصية المبدئي).
  List<DirectoryProProfile> matchingVerifiedPros({
    required String categoryId,
    required String workType,
    required String governorateId,
    String? directorateId,
  }) {
    return _directoryRepository.getAllProfiles().where((pro) {
      return pro.isVerified &&
          pro.categoryId == categoryId &&
          pro.servicesProvided.contains(workType) &&
          pro.matchesLocation(
            governorateId: governorateId,
            directorateId: directorateId,
          );
    }).toList();
  }
}

