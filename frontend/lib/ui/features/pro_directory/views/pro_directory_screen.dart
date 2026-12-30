import 'package:flutter/material.dart';

import '../../../../data/repositories/yemeni_trades_taxonomy.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/service_category.dart';
import '../../../../domain/models/yemen_location.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_spacing.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/bunyan_pro_card.dart';
import '../view_models/pro_directory_view_model.dart';

/// الشاشة (06): دليل المهنيين والفلاتر المترابطة — مصقولة بدقة هندسية مطابقة للقطات Houzz (H03، H04، H05، H07)
/// وقواعد الإصدار 03 (الصفحات 8–10 و 14):
/// - شبكة هوامش موحدة (16dp) عبر شريط البحث، اختصارات الفلاتر، شرائح الإزالة، والبطاقات.
/// - اختصارات الفلاتر الأربع على خلفية بيضاء صافية وإطار داكن حاد عند التفعيل كما في Houzz H03.
/// - ترويسة نتائج رشيقة تترك المساحة الكاملة لظهور بطاقة المهني الأولى مكتملة على شاشة 360×640.
/// - لوحات فلاتر متكيفة الحجم بدون فراغات بيضاء مهدورة، وشاملة لجميع الخيارات في «كل الفلاتر».
class ProDirectoryScreen extends StatefulWidget {
  const ProDirectoryScreen({
    required this.viewModel,
    required this.onBackToExplore,
    required this.onOpenProProfile,
    required this.onContactPro,
    required this.onStartServiceRequest,
    super.key,
  });

  final ProDirectoryViewModel viewModel;
  final VoidCallback onBackToExplore;
  final ValueChanged<DirectoryProProfile> onOpenProProfile;
  final ValueChanged<DirectoryProProfile> onContactPro;
  final void Function({
    String? categoryId,
    String? workType,
    String? governorateId,
    String? directorateId,
  }) onStartServiceRequest;

  @override
  State<ProDirectoryScreen> createState() => _ProDirectoryScreenState();
}

class _ProDirectoryScreenState extends State<ProDirectoryScreen> {
  late final TextEditingController _searchController;
  final ScrollController _resultsScrollController = ScrollController();
  late String _lastFilterSignature;

  static String _filterSignature(DirectoryFilterState f) =>
      '${f.searchQuery}|${f.governorateId}|${f.directorateId}|${f.categoryId}|${f.workType}|${f.verifiedOnly}|${f.minRating}|${f.withPortfolioOnly}';

  @override
  void initState() {
    super.initState();
    _searchController =
        TextEditingController(text: widget.viewModel.filter.searchQuery);
    _lastFilterSignature = _filterSignature(widget.viewModel.filter);
    widget.viewModel.addListener(_onViewModelChanged);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    _searchController.dispose();
    _resultsScrollController.dispose();
    super.dispose();
  }

  void _onViewModelChanged() {
    final modelText = widget.viewModel.filter.searchQuery;
    if (_searchController.text != modelText) {
      _searchController.value = TextEditingValue(
        text: modelText,
        selection: TextSelection.collapsed(offset: modelText.length),
      );
    }

    final nextSig = _filterSignature(widget.viewModel.filter);
    if (nextSig != _lastFilterSignature) {
      _lastFilterSignature = nextSig;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _resultsScrollController.hasClients &&
            _resultsScrollController.offset > 0) {
          _resultsScrollController.animateTo(
            0,
            duration: BunyanMotion.fast,
            curve: BunyanMotion.curve,
          );
        }
      });
    }
  }

  Future<void> _openLocationSheet() async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<(String?, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _LocationFilterSheet(
        governorates: widget.viewModel.governorates,
        initialGovernorateId: widget.viewModel.filter.governorateId,
        initialDirectorateId: widget.viewModel.filter.directorateId,
      ),
    );
    if (result != null) {
      widget.viewModel.applyLocation(
        governorateId: result.$1,
        directorateId: result.$2,
      );
    }
  }

  Future<void> _openCategorySheet() async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<(bool, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _CategoryFilterSheet(
        categories: widget.viewModel.categories,
        initialCategoryId: widget.viewModel.filter.categoryId,
      ),
    );
    if (result != null && result.$1) {
      widget.viewModel.applyCategory(result.$2);
    }
  }

  Future<void> _openWorkTypeSheet() async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<(bool, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _WorkTypeFilterSheet(
        workTypes: widget.viewModel.availableWorkTypes,
        selectedCategoryTitle: widget.viewModel.selectedCategory?.title,
        initialWorkType: widget.viewModel.filter.workType,
      ),
    );
    if (result != null && result.$1) {
      widget.viewModel.applyWorkType(result.$2);
    }
  }

  Future<void> _openAllFiltersSheet() async {
    FocusScope.of(context).unfocus();
    final updated = await showModalBottomSheet<DirectoryFilterState>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _AllFiltersSheet(
        viewModel: widget.viewModel,
      ),
    );
    if (updated != null) {
      widget.viewModel.applyAllFilters(updated);
    }
  }

  List<_AppliedChipSpec> _buildAppliedChips() {
    final f = widget.viewModel.filter;
    final gov = widget.viewModel.selectedGovernorate;
    final dir = widget.viewModel.selectedDirectorate;
    final cat = widget.viewModel.selectedCategory;

    final chips = <_AppliedChipSpec>[];

    if (f.searchQuery.trim().isNotEmpty) {
      final q = f.searchQuery.trim();
      chips.add(
        _AppliedChipSpec(
          id: 'search_query',
          label: 'بحث: $q',
          onRemove: () => widget.viewModel.setSearchQuery(''),
        ),
      );
    }
    if (gov != null) {
      chips.add(
        _AppliedChipSpec(
          id: 'gov_${gov.id}',
          label: gov.name,
          onRemove: () => widget.viewModel.applyLocation(),
        ),
      );
    }
    if (dir != null && gov != null) {
      chips.add(
        _AppliedChipSpec(
          id: 'dir_${dir.id}',
          label: dir.name,
          onRemove: widget.viewModel.expandToEntireGovernorate,
        ),
      );
    }
    if (cat != null) {
      chips.add(
        _AppliedChipSpec(
          id: 'cat_${cat.id}',
          label: cat.title,
          onRemove: () => widget.viewModel.applyCategory(null),
        ),
      );
    }
    if (f.hasWorkType) {
      chips.add(
        _AppliedChipSpec(
          id: 'work_${f.workType}',
          label: f.workType!,
          onRemove: () => widget.viewModel.applyWorkType(null),
        ),
      );
    }
    if (f.minRating != null) {
      final ratingLabel = 'تقييم ${f.minRating!.toStringAsFixed(1)}+';
      chips.add(
        _AppliedChipSpec(
          id: 'rating_${f.minRating}',
          label: ratingLabel,
          onRemove: () => widget.viewModel.applyAllFilters(
            f.copyWith(clearMinRating: true),
          ),
        ),
      );
    }
    if (f.withPortfolioOnly) {
      chips.add(
        _AppliedChipSpec(
          id: 'portfolio_only',
          label: 'أعمال مصوّرة',
          onRemove: () => widget.viewModel.applyAllFilters(
            f.copyWith(withPortfolioOnly: false),
          ),
        ),
      );
    }
    return chips;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final filter = widget.viewModel.filter;
        final appliedChips = _buildAppliedChips();
        final results = widget.viewModel.rankedResults;
        final gov = widget.viewModel.selectedGovernorate;
        final dir = widget.viewModel.selectedDirectorate;

        return ColoredBox(
          color: BunyanColors.scaffoldBg,
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. المنطقة العلوية الثابتة البيضاء: البحث + اختصارات الفلاتر + شرائح الاختيارات (H03)
                Container(
                  decoration: const BoxDecoration(
                    color: BunyanColors.cardBg,
                    border: Border(
                      bottom: BorderSide(color: BunyanColors.border),
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // صف الرجوع وحقل البحث المتناظر بصرياً على خط 16dp
                          Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              6,
                              6,
                              16,
                              6,
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  key: const ValueKey<String>(
                                    'directory_back_btn',
                                  ),
                                  tooltip: 'العودة إلى استكشف',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: widget.onBackToExplore,
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    size: 22,
                                    color: BunyanColors.inkPrimary,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(minHeight: 36),
                                    child: TextField(
                                      key: const ValueKey<String>(
                                        'directory_search_input',
                                      ),
                                      controller: _searchController,
                                      textInputAction: TextInputAction.search,
                                      textAlignVertical:
                                          TextAlignVertical.center,
                                      onChanged: (value) {
                                        if (value.trim().toLowerCase() ==
                                            'offline') {
                                          widget.viewModel
                                              .triggerSimulatedNetworkError();
                                        } else {
                                          widget.viewModel
                                              .setSearchQuery(value);
                                        }
                                      },
                                      style: const TextStyle(
                                        fontSize: 13.4,
                                        color: BunyanColors.inkPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        filled: true,
                                        fillColor: const Color(0xFFF3F2EE),
                                        hintText:
                                            'ابحث بالمهنة أو العمل: سباك، موقّص، رنّاق، عظم، خرائط...',
                                        hintStyle: const TextStyle(
                                          fontSize: 12.8,
                                          color: BunyanColors.inkMuted,
                                        ),
                                        prefixIcon: const Icon(
                                          Icons.search_rounded,
                                          size: 18,
                                          color: BunyanColors.inkMuted,
                                        ),
                                        prefixIconConstraints:
                                            const BoxConstraints(
                                          minWidth: 34,
                                          minHeight: 34,
                                        ),
                                        suffixIcon:
                                            filter.searchQuery.isNotEmpty
                                                ? IconButton(
                                                    tooltip: 'مسح نص البحث',
                                                    padding: EdgeInsets.zero,
                                                    onPressed: () {
                                                      _searchController.clear();
                                                      widget.viewModel
                                                          .setSearchQuery('');
                                                    },
                                                    icon: const Icon(
                                                      Icons.cancel_rounded,
                                                      size: 17,
                                                      color:
                                                          BunyanColors.inkMuted,
                                                    ),
                                                  )
                                                : null,
                                        suffixIconConstraints:
                                            const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 34,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 7,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          borderSide: BorderSide.none,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          borderSide: BorderSide.none,
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          borderSide: const BorderSide(
                                            color: BunyanColors.primary700,
                                            width: 1.2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // صف اختصارات الفلاتر الأربع يبدأ من اليمين بـ «كل الفلاتر» تماماً كما تبدأ All Filters في بداية سطر Houzz (H03):
                          // كل الفلاتر | الموقع | فئة المهني | نوع العمل
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              16,
                              2,
                              16,
                              8,
                            ),
                            child: Row(
                              children: [
                                _HouzzFilterPillButton(
                                  buttonKey: const ValueKey<String>(
                                    'filter_btn_all',
                                  ),
                                  label: 'كل الفلاتر',
                                  badgeCount: filter.hasExtraFilters
                                      ? filter.activeFilterCount
                                      : null,
                                  leadingIcon: Icons.tune_rounded,
                                  showChevron: false,
                                  isActive: filter.hasExtraFilters,
                                  onTap: _openAllFiltersSheet,
                                ),
                                const SizedBox(width: 6),
                                _HouzzFilterPillButton(
                                  buttonKey: const ValueKey<String>(
                                    'filter_btn_location',
                                  ),
                                  label: 'الموقع',
                                  isActive: filter.hasLocation,
                                  onTap: _openLocationSheet,
                                ),
                                const SizedBox(width: 6),
                                _HouzzFilterPillButton(
                                  buttonKey: const ValueKey<String>(
                                    'filter_btn_category',
                                  ),
                                  label: 'فئة المهني',
                                  isActive: filter.hasCategory,
                                  onTap: _openCategorySheet,
                                ),
                                const SizedBox(width: 6),
                                _HouzzFilterPillButton(
                                  buttonKey: const ValueKey<String>(
                                    'filter_btn_work_type',
                                  ),
                                  label: 'نوع العمل',
                                  isActive: filter.hasWorkType,
                                  onTap: _openWorkTypeSheet,
                                ),
                              ],
                            ),
                          ),

                          // صف شرائح الفلاتر المطبّقة بعلامة (×) مستقلة وبنسب رشيقة (H03)
                          AnimatedSize(
                            duration: BunyanMotion.fast,
                            curve: BunyanMotion.curve,
                            alignment: Alignment.topCenter,
                            child: appliedChips.isEmpty
                                ? const SizedBox.shrink()
                                : SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                      16,
                                      0,
                                      16,
                                      9,
                                    ),
                                    child: Row(
                                      children: [
                                        for (var i = 0;
                                            i < appliedChips.length;
                                            i++) ...[
                                          if (i > 0) const SizedBox(width: 6),
                                          _AppliedFilterChip(
                                            spec: appliedChips[i],
                                          ),
                                        ],
                                        if (appliedChips.length >= 2) ...[
                                          const SizedBox(width: 8),
                                          InkWell(
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            onTap: widget
                                                .viewModel.resetAllFilters,
                                            child: const Padding(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 3,
                                              ),
                                              child: Text(
                                                'مسح الكل',
                                                style: TextStyle(
                                                  fontSize: 11.8,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      BunyanColors.primary800,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 2. منطقة النتائج الصافية بدون بانرات مشتتة لتحضر البطاقة الأولى كاملة الوضوح
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: widget.viewModel.hasLoadError
                          ? _DirectoryErrorState(
                              onRetry: widget.viewModel.retryLoading,
                            )
                          : results.isEmpty
                              ? _DirectoryEmptyState(
                                  selectedGovernorate: gov,
                                  selectedDirectorate: dir,
                                  onExpandToGovernorate: widget.viewModel
                                      .expandToEntireGovernorate,
                                  onOpenAllFilters: _openAllFiltersSheet,
                                  onResetAll: widget.viewModel.clearEverything,
                                )
                              : ListView.separated(
                                  key: const PageStorageKey<String>(
                                    'pro_directory_results_list',
                                  ),
                                  controller: _resultsScrollController,
                                  padding:
                                      const EdgeInsetsDirectional.fromSTEB(
                                    BunyanSpacing.md,
                                    10,
                                    BunyanSpacing.md,
                                    24,
                                  ),
                                  itemCount: results.length + 1,
                                  separatorBuilder: (context, index) =>
                                      SizedBox(height: index == 0 ? 8 : 14),
                                  itemBuilder: (context, index) {
                                    if (index == 0) {
                                      return _DirectoryResultsBar(
                                        count: results.length,
                                        adjustmentMessage: widget.viewModel
                                            .filterAdjustmentBanner,
                                        onDismissAdjustment: widget.viewModel
                                            .dismissAdjustmentBanner,
                                        onRequestServiceTap: () =>
                                            widget.onStartServiceRequest(
                                          categoryId: filter.categoryId,
                                          workType: filter.workType,
                                          governorateId: filter.governorateId,
                                          directorateId: filter.directorateId,
                                        ),
                                      );
                                    }

                                    final item = results[index - 1];
                                    final pro = item.profile;
                                    final showHqNote = dir != null &&
                                        !pro.headquarters.contains(dir.name);

                                    return RepaintBoundary(
                                      child: BunyanEntranceItem(
                                        index: index - 1,
                                        child: BunyanProCard(
                                          key: ValueKey<String>(
                                            'pro_card_${pro.id}',
                                          ),
                                          name: pro.name,
                                          specialty: pro.categoryTitle,
                                          showSpecialtySubtitle:
                                              filter.categoryId == null,
                                          location: item.coverageSummary,
                                          headquartersNote: showHqNote
                                              ? pro.headquarters
                                              : null,
                                          rating: pro.rating,
                                          reviewCount: pro.reviewCount,
                                          merits: item.matchReasons,
                                          matchExplanation:
                                              item.matchExplanation,
                                          portfolioAssets: pro.portfolioAssets,
                                          isVerified: pro.isVerified,
                                          heroTag: 'pro_cover_${pro.id}',
                                          onTap: () =>
                                              widget.onOpenProProfile(pro),
                                          onContactPressed: () =>
                                              widget.onContactPro(pro),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// زر اختصار فلتر علوي مطابق بصرياً لـ Houzz (H03):
/// خلفية بيضاء صافية (#FFFFFF) في كلتا الحالتين، وإطار داكن حاد (1.5px) عند التفعيل.
class _HouzzFilterPillButton extends StatelessWidget {
  const _HouzzFilterPillButton({
    required this.buttonKey,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badgeCount,
    this.leadingIcon,
    this.showChevron = true,
  });

  final Key buttonKey;
  final String label;
  final bool isActive;
  final int? badgeCount;
  final IconData? leadingIcon;
  final bool showChevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasBadge = badgeCount != null && badgeCount! > 0;
    final highlighted = isActive || hasBadge;

    return Material(
      color: BunyanColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(7),
        side: BorderSide(
          color:
              highlighted ? BunyanColors.primary900 : const Color(0xFFD5D0C8),
          width: highlighted ? 1.4 : 1.0,
        ),
      ),
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingIcon != null) ...[
                  Icon(
                    leadingIcon,
                    size: 14.5,
                    color: BunyanColors.inkPrimary,
                  ),
                  const SizedBox(width: 4.5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.2,
                    fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
                if (hasBadge) ...[
                  const SizedBox(width: 4.5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: BunyanColors.primary900,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        fontFeatures: BunyanTypography.tabularNums,
                      ),
                    ),
                  ),
                ],
                if (showChevron) ...[
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16.5,
                    color: highlighted
                        ? BunyanColors.primary900
                        : BunyanColors.inkMuted,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppliedChipSpec {
  const _AppliedChipSpec({
    required this.id,
    required this.label,
    required this.onRemove,
  });

  final String id;
  final String label;
  final VoidCallback onRemove;
}

/// شريحة فلتر مطبّق داكنة رشيقة (28dp) مطابقة لنِسَب Houzz (H03)
/// مع تسمية قارئ شاشة صريحة («أزل فلتر <الاسم>»).
class _AppliedFilterChip extends StatelessWidget {
  const _AppliedFilterChip({required this.spec});

  final _AppliedChipSpec spec;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsetsDirectional.fromSTEB(10, 3.5, 5, 3.5),
      decoration: BoxDecoration(
        color: BunyanColors.primary900,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 205),
            child: Text(
              spec.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.8,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Semantics(
            button: true,
            label: 'أزل فلتر ${spec.label}',
            child: InkWell(
              key: ValueKey<String>('remove_chip_${spec.id}'),
              borderRadius: BorderRadius.circular(99),
              onTap: spec.onRemove,
              child: Padding(
                padding: const EdgeInsets.all(2.5),
                child: Container(
                  width: 15.5,
                  height: 15.5,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.close_rounded,
                    size: 11.5,
                    color: BunyanColors.primary900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط سياقي رشيق يعرض عدد النتائج وإشعار تعديل الفلاتر التلقائي مع رابط سريع لـ «أطلب خدمة»
/// دون حجز مساحة ضخمة تحجب بطاقة المهني الأولى.
class _DirectoryResultsBar extends StatelessWidget {
  const _DirectoryResultsBar({
    required this.count,
    required this.onDismissAdjustment,
    required this.onRequestServiceTap,
    this.adjustmentMessage,
  });

  final int count;
  final String? adjustmentMessage;
  final VoidCallback onDismissAdjustment;
  final VoidCallback onRequestServiceTap;

  static String _formatProCount(int count) {
    if (count == 1) return 'مهني واحد';
    if (count == 2) return 'مهنيان';
    if (count >= 3 && count <= 10) return '$count مهنيين';
    return '$count مهنياً';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (adjustmentMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: BunyanColors.infoBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: BunyanColors.infoBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 17,
                  color: BunyanColors.infoInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    adjustmentMessage!,
                    style: const TextStyle(
                      fontSize: 12.2,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: BunyanColors.infoInk,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'إغلاق التنبيه',
                  onPressed: onDismissAdjustment,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: BunyanColors.infoInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                '${_formatProCount(count)} • حسب الملاءمة',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.6,
                  fontWeight: FontWeight.w600,
                  color: BunyanColors.inkMuted,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: onRequestServiceTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_task_rounded,
                      size: 14.5,
                      color: BunyanColors.accent700,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'اطلب خدمة',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.accent700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// حالة عدم وجود نتائج مطابقة — تتضمن زر التوسيع الذكي «ابحث في كل <المحافظة>» و«عدّل الفلاتر».
class _DirectoryEmptyState extends StatelessWidget {
  const _DirectoryEmptyState({
    required this.selectedGovernorate,
    required this.selectedDirectorate,
    required this.onExpandToGovernorate,
    required this.onOpenAllFilters,
    required this.onResetAll,
  });

  final Governorate? selectedGovernorate;
  final Directorate? selectedDirectorate;
  final VoidCallback onExpandToGovernorate;
  final VoidCallback onOpenAllFilters;
  final VoidCallback onResetAll;

  @override
  Widget build(BuildContext context) {
    final canExpandToGov =
        selectedGovernorate != null && selectedDirectorate != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: BunyanColors.cardBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: BunyanColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: BunyanColors.primary50,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.manage_search_rounded,
                size: 26,
                color: BunyanColors.primary800,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'لا توجد ملفات مطابقة لجميع الفلاتر الحالية',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: BunyanColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              canExpandToGov
                  ? 'لم نجد مهنياً مسجلاً يجمع هذه الخيارات في مديرية «${selectedDirectorate!.name}» حالياً. يمكنك توسيع البحث ليشمل كامل ${selectedGovernorate!.name} أو تعديل الفلاتر.'
                  : 'جرّب تخفيف بعض الفلاتر المحددة أو توسيع نطاق الموقع للعثور على مهنيين مؤهلين.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.48,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            if (canExpandToGov) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey<String>('expand_to_gov_btn'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  onPressed: onExpandToGovernorate,
                  icon: const Icon(Icons.zoom_out_map_rounded, size: 18),
                  label: Text('ابحث في كل ${selectedGovernorate!.name}'),
                ),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const ValueKey<String>('empty_edit_filters_btn'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                onPressed: onOpenAllFilters,
                child: const Text('عدّل الفلاتر'),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: onResetAll,
              child: const Text('إعادة ضبط جميع الفلاتر'),
            ),
          ],
        ),
      ),
    );
  }
}

/// حالة تعذر تحميل النتائج مع الحفاظ التام على الفلاتر المختارة وإجراء «حاول مرة أخرى».
class _DirectoryErrorState extends StatelessWidget {
  const _DirectoryErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: BunyanColors.cardBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: BunyanColors.dangerBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 32,
                color: BunyanColors.dangerInk,
              ),
              const SizedBox(height: 12),
              const Text(
                'تعذر تحميل قائمة المهنيين حالياً',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'تحقق من اتصالك بالشبكة ثم أعد المحاولة. جميع الفلاتر التي اخترتها محفوظة كما هي.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.48,
                  color: BunyanColors.inkMuted,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey<String>('directory_retry_btn'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('حاول مرة أخرى'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// لوحات الفلاتر السفلية الأربع (مصقولة بتجاوب ديناميكي خالٍ من الفراغات المهدورة — H05 و H07)
// ============================================================================

/// 1. لوحة فلتر الموقع المتكيفة («أين يقع المشروع؟»):
/// تتمدد بنعومة عند اختيار محافظة لإظهار مديرياتها دون فراغ أبيض ضخم عند اختيار «كل المحافظات».
class _LocationFilterSheet extends StatefulWidget {
  const _LocationFilterSheet({
    required this.governorates,
    this.initialGovernorateId,
    this.initialDirectorateId,
  });

  final List<Governorate> governorates;
  final String? initialGovernorateId;
  final String? initialDirectorateId;

  @override
  State<_LocationFilterSheet> createState() => _LocationFilterSheetState();
}

class _LocationFilterSheetState extends State<_LocationFilterSheet> {
  String? _govId;
  String? _dirId;

  @override
  void initState() {
    super.initState();
    _govId = widget.initialGovernorateId;
    _dirId = widget.initialDirectorateId;
  }

  Governorate? get _currentGov {
    if (_govId == null) return null;
    for (final g in widget.governorates) {
      if (g.id == _govId) return g;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selectedGov = _currentGov;
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.86;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
            title: 'أين يقع المشروع؟',
            onClose: () => Navigator.of(context).pop(),
            onReset: () {
              setState(() {
                _govId = null;
                _dirId = null;
              });
            },
          ),
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              key: const ValueKey<String>('location_sheet_scroll'),
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'المناطق المتاحة حاليًا',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'اختر المحافظة أو المديرية لعرض المهنيين الذين تغطي خدماتهم موقع مشروعك.',
                    style: TextStyle(
                      fontSize: 12.2,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      _BunyanFilterChoiceChip(
                        label: 'كل المحافظات',
                        selected: _govId == null,
                        onSelected: () {
                          setState(() {
                            _govId = null;
                            _dirId = null;
                          });
                        },
                      ),
                      for (final gov in widget.governorates)
                        _BunyanFilterChoiceChip(
                          chipKey: ValueKey<String>('loc_gov_${gov.id}'),
                          label: gov.name,
                          selected: _govId == gov.id,
                          onSelected: () {
                            setState(() {
                              if (_govId != gov.id) {
                                _govId = gov.id;
                                _dirId = null;
                              }
                            });
                          },
                        ),
                    ],
                  ),
                  if (selectedGov != null) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'المديرية في ${selectedGov.name}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: BunyanColors.inkPrimary,
                          ),
                        ),
                        const Text(
                          'اختياري للتضييق',
                          style: TextStyle(
                            fontSize: 11.8,
                            color: BunyanColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _BunyanFilterChoiceChip(
                          label: 'كل ${selectedGov.name}',
                          selected: _dirId == null,
                          onSelected: () => setState(() => _dirId = null),
                        ),
                        for (final dir in selectedGov.directorates)
                          _BunyanFilterChoiceChip(
                            chipKey: ValueKey<String>('loc_dir_${dir.id}'),
                            label: dir.name,
                            selected: _dirId == dir.id,
                            onSelected: () => setState(() => _dirId = dir.id),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          _SheetApplyFooter(
            buttonKey: const ValueKey<String>('apply_location_filter_btn'),
            label: 'تطبيق',
            onPressed: () => Navigator.of(context).pop((_govId, _dirId)),
          ),
        ],
      ),
    );
  }
}

/// 2. لوحة فلتر الفئة المهنية («فئة المهني»).
class _CategoryFilterSheet extends StatefulWidget {
  const _CategoryFilterSheet({
    required this.categories,
    this.initialCategoryId,
  });

  final List<ServiceCategory> categories;
  final String? initialCategoryId;

  @override
  State<_CategoryFilterSheet> createState() => _CategoryFilterSheetState();
}

class _CategoryFilterSheetState extends State<_CategoryFilterSheet> {
  String? _catId;

  @override
  void initState() {
    super.initState();
    _catId = widget.initialCategoryId;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
            title: 'فئة المهني',
            onClose: () => Navigator.of(context).pop(),
            onReset: () => setState(() => _catId = null),
          ),
          const Divider(),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                _RadioOptionRow(
                  rowKey: const ValueKey<String>('cat_opt_all'),
                  title: 'جميع الفئات المهنية',
                  selected: _catId == null,
                  onTap: () => setState(() => _catId = null),
                ),
                for (final cat in widget.categories) ...[
                  const Divider(indent: 16),
                  _RadioOptionRow(
                    rowKey: ValueKey<String>('cat_opt_${cat.id}'),
                    title: cat.title,
                    subtitle: cat.subtitle.isNotEmpty ? cat.subtitle : null,
                    selected: _catId == cat.id,
                    onTap: () => setState(() => _catId = cat.id),
                  ),
                ],
              ],
            ),
          ),
          _SheetApplyFooter(
            buttonKey: const ValueKey<String>('apply_category_filter_btn'),
            label: 'تطبيق',
            onPressed: () => Navigator.of(context).pop((true, _catId)),
          ),
        ],
      ),
    );
  }
}

/// 3. لوحة فلتر «نوع العمل» التابعة للفئة المختارة.
class _WorkTypeFilterSheet extends StatefulWidget {
  const _WorkTypeFilterSheet({
    required this.workTypes,
    this.selectedCategoryTitle,
    this.initialWorkType,
  });

  final List<String> workTypes;
  final String? selectedCategoryTitle;
  final String? initialWorkType;

  @override
  State<_WorkTypeFilterSheet> createState() => _WorkTypeFilterSheetState();
}

class _WorkTypeFilterSheetState extends State<_WorkTypeFilterSheet> {
  String? _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = widget.initialWorkType;
  }

  @override
  Widget build(BuildContext context) {
    final allowedSet = widget.workTypes.toSet();
    final filteredEntries = YemeniTradesTaxonomy.filterWorkTypeEntries(_query)
        .where((e) => allowedSet.contains(e.title))
        .toList();
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.84;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
            title: 'نوع العمل',
            onClose: () => Navigator.of(context).pop(),
            onReset: () => setState(() => _selected = null),
          ),
          if (widget.selectedCategoryTitle != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Text(
                'الخدمات المتوافقة مع «${widget.selectedCategoryTitle}»',
                style: const TextStyle(
                  fontSize: 12.2,
                  fontWeight: FontWeight.w600,
                  color: BunyanColors.primary800,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFF3F2EE),
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                hintText:
                    'ابحث بالعامية أو الفصحى: سباك، قصارة، رنج، لبنة، بردين...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const Divider(),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                _RadioOptionRow(
                  rowKey: const ValueKey<String>('work_opt_all'),
                  title: 'جميع أنواع العمل',
                  selected: _selected == null,
                  onTap: () => setState(() => _selected = null),
                ),
                for (final entry in filteredEntries) ...[
                  const Divider(indent: 16),
                  _RadioOptionRow(
                    rowKey: ValueKey<String>('work_opt_${entry.title}'),
                    title: entry.title,
                    subtitle: entry.colloquialHint,
                    selected: _selected == entry.title,
                    onTap: () => setState(() => _selected = entry.title),
                  ),
                ],
              ],
            ),
          ),
          _SheetApplyFooter(
            buttonKey: const ValueKey<String>('apply_work_type_filter_btn'),
            label: 'تطبيق',
            onPressed: () => Navigator.of(context).pop((true, _selected)),
          ),
        ],
      ),
    );
  }
}

/// 4. لوحة «كل الفلاتر» الشاملة (مطابقة للقطة Houzz H07: تشمل الموقع، الفئة، نوع العمل، الاعتماد، الأعمال، والتقييم).
class _AllFiltersSheet extends StatefulWidget {
  const _AllFiltersSheet({required this.viewModel});

  final ProDirectoryViewModel viewModel;

  @override
  State<_AllFiltersSheet> createState() => _AllFiltersSheetState();
}

class _AllFiltersSheetState extends State<_AllFiltersSheet> {
  late DirectoryFilterState _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.viewModel.filter;
  }

  Governorate? get _draftGov {
    if (_draft.governorateId == null) return null;
    for (final g in widget.viewModel.governorates) {
      if (g.id == _draft.governorateId) return g;
    }
    return null;
  }

  ServiceCategory? get _draftCat {
    if (_draft.categoryId == null) return null;
    for (final c in widget.viewModel.categories) {
      if (c.id == _draft.categoryId) return c;
    }
    return null;
  }

  String get _locationValueLabel {
    final g = _draftGov;
    if (g == null) return 'الكل';
    if (_draft.directorateId == null) return g.name;
    final dir = g.directorates
        .where((d) => d.id == _draft.directorateId)
        .firstOrNull;
    return dir != null ? '${g.name} · ${dir.name}' : g.name;
  }

  String get _categoryValueLabel => _draftCat?.title ?? 'الكل';
  String get _workTypeValueLabel => _draft.workType ?? 'الكل';

  Future<void> _pickLocationInsideAllFilters() async {
    final result = await showModalBottomSheet<(String?, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _LocationFilterSheet(
        governorates: widget.viewModel.governorates,
        initialGovernorateId: _draft.governorateId,
        initialDirectorateId: _draft.directorateId,
      ),
    );
    if (result != null) {
      setState(() {
        _draft = DirectoryFilterState(
          searchQuery: _draft.searchQuery,
          governorateId: result.$1,
          directorateId: result.$2,
          categoryId: _draft.categoryId,
          workType: _draft.workType,
          verifiedOnly: _draft.verifiedOnly,
          minRating: _draft.minRating,
          withPortfolioOnly: _draft.withPortfolioOnly,
        );
      });
    }
  }

  Future<void> _pickCategoryInsideAllFilters() async {
    final result = await showModalBottomSheet<(bool, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _CategoryFilterSheet(
        categories: widget.viewModel.categories,
        initialCategoryId: _draft.categoryId,
      ),
    );
    if (result != null && result.$1) {
      setState(() {
        _draft = _draft.copyWith(
          categoryId: result.$2,
          clearCategory: result.$2 == null,
        );
      });
    }
  }

  Future<void> _pickWorkTypeInsideAllFilters() async {
    final tempVm = ProDirectoryViewModel(initialFilter: _draft);
    final result = await showModalBottomSheet<(bool, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _WorkTypeFilterSheet(
        workTypes: tempVm.availableWorkTypes,
        selectedCategoryTitle: _draftCat?.title,
        initialWorkType: _draft.workType,
      ),
    );
    if (result != null && result.$1) {
      setState(() {
        _draft = _draft.copyWith(
          workType: result.$2,
          clearWorkType: result.$2 == null,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewCount =
        ProDirectoryViewModel(initialFilter: _draft).rankedResults.length;
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.88;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
            title: 'كل الفلاتر',
            onClose: () => Navigator.of(context).pop(),
            resetLabel: 'تطبيق',
            onReset: () => Navigator.of(context).pop(_draft),
          ),
          const Divider(),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                _AllFilterSummaryRow(
                  title: 'الموقع',
                  value: _locationValueLabel,
                  onTap: _pickLocationInsideAllFilters,
                ),
                const Divider(indent: 16),
                _AllFilterSummaryRow(
                  title: 'فئة المهني',
                  value: _categoryValueLabel,
                  onTap: _pickCategoryInsideAllFilters,
                ),
                const Divider(indent: 16),
                _AllFilterSummaryRow(
                  title: 'نوع العمل',
                  value: _workTypeValueLabel,
                  onTap: _pickWorkTypeInsideAllFilters,
                ),
                const Divider(indent: 16),
                SwitchListTile(
                  contentPadding: const EdgeInsetsDirectional.fromSTEB(
                    16,
                    2,
                    16,
                    2,
                  ),
                  title: const Text(
                    'ملفات ذات أعمال مصوّرة',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'عرض المهنيين الذين أرفقوا صور مشاريع منفذة في معرضهم',
                    style: TextStyle(fontSize: 12.0),
                  ),
                  value: _draft.withPortfolioOnly,
                  activeTrackColor: BunyanColors.primary800,
                  onChanged: (val) => setState(
                    () => _draft = _draft.copyWith(withPortfolioOnly: val),
                  ),
                ),
                const Divider(indent: 16),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'التقييم الأدنى',
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _BunyanFilterChoiceChip(
                            label: 'أي تقييم',
                            selected: _draft.minRating == null,
                            onSelected: () => setState(
                              () =>
                                  _draft = _draft.copyWith(clearMinRating: true),
                            ),
                          ),
                          _BunyanFilterChoiceChip(
                            label: '4.5 فأعلى',
                            selected: _draft.minRating == 4.5,
                            onSelected: () => setState(
                              () => _draft = _draft.copyWith(minRating: 4.5),
                            ),
                          ),
                          _BunyanFilterChoiceChip(
                            label: '4.8 فأعلى',
                            selected: _draft.minRating == 4.8,
                            onSelected: () => setState(
                              () => _draft = _draft.copyWith(minRating: 4.8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // الشريط السفلي في H07: إعادة ضبط جميع الفلاتر + عرض النتائج مع العدد الحي
          Container(
            decoration: const BoxDecoration(
              color: BunyanColors.cardBg,
              border: Border(top: BorderSide(color: BunyanColors.border)),
            ),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 14),
            child: Row(
              children: [
                OutlinedButton(
                  key: const ValueKey<String>('reset_all_filters_btn'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _draft =
                          DirectoryFilterState(searchQuery: _draft.searchQuery);
                    });
                  },
                  child: const Text('إعادة ضبط الكل'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey<String>('apply_all_filters_btn'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(_draft),
                    child: Text(
                      'عرض النتائج ($previewCount)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontFeatures: BunyanTypography.tabularNums,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// شريحة اختيار مصقولة بتباين بصري مضمون (WCAG AAA) في حالتي التحديد وعدم التحديد.
class _BunyanFilterChoiceChip extends StatelessWidget {
  const _BunyanFilterChoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.chipKey,
  });

  final Key? chipKey;
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? BunyanColors.primary800 : BunyanColors.cardBg,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? BunyanColors.primary800 : const Color(0xFFD2CEC7),
          ),
        ),
        child: InkWell(
          key: chipKey,
          customBorder: const StadiumBorder(),
          onTap: onSelected,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.8,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? Colors.white : BunyanColors.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    required this.onClose,
    required this.onReset,
    this.resetLabel = 'إعادة ضبط',
  });

  final String title;
  final String resetLabel;
  final VoidCallback onClose;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFD8D4CC),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(6, 4, 12, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'إغلاق',
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 22),
              ),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17.0,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: onReset,
                child: Text(
                  resetLabel,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetApplyFooter extends StatelessWidget {
  const _SheetApplyFooter({
    required this.buttonKey,
    required this.label,
    required this.onPressed,
  });

  final Key buttonKey;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: BunyanColors.cardBg,
        border: Border(top: BorderSide(color: BunyanColors.border)),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 14),
      child: FilledButton(
        key: buttonKey,
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(fontSize: 14.2, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _RadioOptionRow extends StatelessWidget {
  const _RadioOptionRow({
    required this.rowKey,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Key rowKey;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: rowKey,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(18, 3, 18, 3),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14.0,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? BunyanColors.primary800 : BunyanColors.inkPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.8,
                  height: 1.35,
                  color: BunyanColors.inkMuted,
                ),
              ),
            )
          : null,
      trailing: Icon(
        selected
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_off_rounded,
        size: 20,
        color: selected ? BunyanColors.primary800 : const Color(0xFFA0A8B0),
      ),
      onTap: onTap,
    );
  }
}

class _AllFilterSummaryRow extends StatelessWidget {
  const _AllFilterSummaryRow({
    required this.title,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 3, 16, 3),
      title: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.2,
              fontWeight: FontWeight.w600,
              color: BunyanColors.inkPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13.0,
                color: BunyanColors.inkMuted,
              ),
            ),
          ),
        ],
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 13.5,
        color: BunyanColors.inkMuted,
      ),
      onTap: onTap,
    );
  }
}
