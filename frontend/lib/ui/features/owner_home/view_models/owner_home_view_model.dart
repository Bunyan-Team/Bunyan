import 'package:flutter/foundation.dart';

import '../../../../data/repositories/home_repository.dart';
import '../../../../domain/models/pro_summary.dart';
import '../../../../domain/models/service_category.dart';

class OwnerHomeViewModel extends ChangeNotifier {
  OwnerHomeViewModel({HomeRepository? repository})
      : _repository = repository ?? const HomeRepository() {
    _loadInitialData();
  }

  final HomeRepository _repository;

  List<ServiceCategory> _categories = const [];
  List<ServiceCategory> get categories => _categories;

  List<ProSummary> _topPros = const [];
  List<ProSummary> get topPros => _topPros;

  List<String> _workTypes = const [];
  List<String> get workTypes => _workTypes;

  String? _selectedWorkType;
  String? get selectedWorkType => _selectedWorkType;

  void _loadInitialData() {
    _categories = _repository.getCategories();
    _topPros = _repository.getTopVerifiedPros();
    _workTypes = _repository.getWorkTypes();
  }

  void selectWorkType(String? workType) {
    if (_selectedWorkType == workType) return;
    _selectedWorkType = workType;
    notifyListeners();
  }
}
