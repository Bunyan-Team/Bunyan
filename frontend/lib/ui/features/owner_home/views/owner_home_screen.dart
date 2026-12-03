import 'package:flutter/material.dart';

import '../../../../data/repositories/yemeni_trades_taxonomy.dart';
import '../../../../domain/models/service_category.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_spacing.dart';
import '../view_models/owner_home_view_model.dart';

/// الواجهة الرئيسية لصاحب المنزل — مطابقة بدقة ملليمترية لتخطيط ونِسَب Houzz (H01)
/// ولمرجع تصميم وتنفيذ واجهات بُنيان MVP (الإصدار 01 — 2026-11-27):
/// 1. «ابحث عن مهني» يفتح الدليل.
/// 2. «أطلب خدمة» يفتح نموذج الطلب مع نقل نوع العمل المختار.
/// 3. فئات البناء الأربع تظهر كاملة معاً في شاشة واحدة بدون قصّ.
class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({
    required this.viewModel,
    this.onOpenDirectory,
    this.onCategorySelected,
    this.onRequestService,
    super.key,
  });

  final OwnerHomeViewModel viewModel;
  final VoidCallback? onOpenDirectory;
  final ValueChanged<ServiceCategory>? onCategorySelected;
  final ValueChanged<String?>? onRequestService;

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  Future<void> _openWorkTypePicker() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _WorkTypePickerSheet(
        workTypes: widget.viewModel.workTypes,
        initialSelection: widget.viewModel.selectedWorkType,
      ),
    );
    if (chosen != null) {
      widget.viewModel.selectWorkType(chosen);
    }
  }

  void _showStepFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BunyanColors.primary900,
          content: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        return ColoredBox(
          color: BunyanColors.cardBg,
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide =
                    constraints.maxWidth >= BunyanSpacing.tabletBreakpoint;
                final viewportHeight = constraints.maxHeight;
                final isCompactHeight = viewportHeight < 620;

                // حساب دقيق لارتفاع صور الفئات الأربع بحيث تملأ الشاشة بتوازن ذهبي (هامش سفلي ~14dp فقط)
                // وتظهر الشبكة (2×2) كاملة مع عناوينها في شاشة واحدة على 360×640 والشاشات الأطول.
                final reservedVertical = isCompactHeight ? 324.0 : 356.0;
                final computedPhotoHeight =
                    ((viewportHeight - reservedVertical) / 2)
                        .clamp(96.0, isWide ? 172.0 : 148.0);

                return Column(
                  children: [
                    _HouzzSearchBarHeader(
                      isWide: isWide,
                      onSearchTap: () {
                        if (widget.onOpenDirectory != null) {
                          widget.onOpenDirectory!();
                        } else {
                          _showStepFeedback(
                            'فتح دليل المهنيين (الخطوة التالية في التصميم)',
                          );
                        }
                      },
                      onNotificationsTap: () => _showStepFeedback(
                        'فتح التنبيهات',
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 880),
                          child: SingleChildScrollView(
                            padding: isWide
                                ? const EdgeInsets.fromLTRB(20, 12, 20, 20)
                                : EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _RequestServiceHeroBanner(
                                  isRounded: isWide,
                                  isCompact: isCompactHeight,
                                  selectedWorkType:
                                      widget.viewModel.selectedWorkType,
                                  onPickWorkTypeTap: _openWorkTypePicker,
                                  onRequestPressed: () {
                                    if (widget.onRequestService != null) {
                                      widget.onRequestService!(
                                        widget.viewModel.selectedWorkType,
                                      );
                                    } else {
                                      final chosen =
                                          widget.viewModel.selectedWorkType;
                                      _showStepFeedback(
                                        chosen != null
                                            ? 'فتح نموذج طلب الخدمة: $chosen'
                                            : 'فتح نموذج طلب الخدمة',
                                      );
                                    }
                                  },
                                ),
                                _FourCategoriesSection(
                                  categories: widget.viewModel.categories,
                                  photoHeight: computedPhotoHeight,
                                  isCompact: isCompactHeight,
                                  onCategoryTap: (category) {
                                    if (widget.onCategorySelected != null) {
                                      widget.onCategorySelected!(category);
                                    } else {
                                      _showStepFeedback(
                                        'فتح الدليل على فئة: ${category.title}',
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// شريط البحث العلوي الرشيق على طراز Houzz (H01 / P01):
/// خلفية بيضاء صافية، حقل بحث مستطيل ناعم الحواف (4px) بدون عناصر مشتتة.
class _HouzzSearchBarHeader extends StatelessWidget {
  const _HouzzSearchBarHeader({
    required this.isWide,
    required this.onSearchTap,
    required this.onNotificationsTap,
  });

  final bool isWide;
  final VoidCallback onSearchTap;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BunyanColors.cardBg,
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 20 : 14,
        vertical: 5,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: 'ابحث عن مهني في الدليل',
                  child: Material(
                    color: const Color(0xFFF3F2EE),
                    borderRadius: BorderRadius.circular(4),
                    child: InkWell(
                      key: const ValueKey<String>('home_search_bar_tap'),
                      borderRadius: BorderRadius.circular(4),
                      onTap: onSearchTap,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 36),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: BunyanColors.inkMuted,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'ابحث: مهندس، مقاول، سباك، مليّس، موقّص، رنّاق...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.2,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 34,
                height: 36,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: onNotificationsTap,
                  tooltip: 'التنبيهات',
                  icon: Badge(
                    backgroundColor: BunyanColors.accent500,
                    smallSize: 7,
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: BunyanColors.inkPrimary,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// البانر العلوي الداكن لطلب الخدمة — مطابق لنِسَب وحواف Houzz (H01)
/// ومصطلحات مرجع بُنيان («أطلب خدمة»).
class _RequestServiceHeroBanner extends StatelessWidget {
  const _RequestServiceHeroBanner({
    required this.isRounded,
    required this.isCompact,
    required this.selectedWorkType,
    required this.onPickWorkTypeTap,
    required this.onRequestPressed,
  });

  final bool isRounded;
  final bool isCompact;
  final String? selectedWorkType;
  final VoidCallback onPickWorkTypeTap;
  final VoidCallback onRequestPressed;

  @override
  Widget build(BuildContext context) {
    final hasSelection =
        selectedWorkType != null && selectedWorkType!.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        isCompact ? 14 : 18,
        16,
        isCompact ? 15 : 20,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            BunyanColors.primary900,
            BunyanColors.primary800,
          ],
        ),
        borderRadius:
            isRounded ? BorderRadius.circular(10) : BorderRadius.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تواصل مع مهنيين محليين لمشروعك',
            style: TextStyle(
              color: Colors.white,
              fontSize: isCompact ? 17.5 : 19,
              fontWeight: FontWeight.w700,
              height: 1.22,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'حدد نوع العمل ومدينتك وسنوصلك بالمهنيين الموثقين المناسبين.',
            style: TextStyle(
              color: BunyanColors.primary100,
              fontSize: isCompact ? 12.0 : 12.8,
              height: 1.34,
            ),
          ),
          SizedBox(height: isCompact ? 9 : 14),
          // الصندوق الأبيض الداخلي بحواف Houzz الحادة الأنيقة (5px)
          Container(
            padding: EdgeInsets.all(isCompact ? 7 : 9),
            decoration: BoxDecoration(
              color: BunyanColors.cardBg,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: BunyanColors.cardBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                    side: BorderSide(
                      color: hasSelection
                          ? BunyanColors.primary700
                          : const Color(0xFFDCD7CE),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: onPickWorkTypeTap,
                    child: SizedBox(
                      height: isCompact ? 35 : 39,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                hasSelection
                                    ? selectedWorkType!
                                    : 'اختر نوع العمل',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: hasSelection
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: hasSelection
                                      ? BunyanColors.inkPrimary
                                      : BunyanColors.inkMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 19,
                              color: hasSelection
                                  ? BunyanColors.primary800
                                  : BunyanColors.inkMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isCompact ? 6 : 8),
                SizedBox(
                  height: isCompact ? 35 : 39,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: BunyanColors.primary800,
                      foregroundColor: Colors.white,
                      minimumSize: Size(0, isCompact ? 35 : 39),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    onPressed: onRequestPressed,
                    child: const Text(
                      'اطلب خدمة',
                      style: TextStyle(
                        fontSize: 13.2,
                        fontWeight: FontWeight.w700,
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

/// قسم فئات البناء الأربع المعتمدة — معروض بشبكة تحريرية بدون إطارات ثقيلة (Frameless 2×2)
/// مطابقة حرفياً للقطة H01 في Houzz بحيث تظهر الفئات الـ 4 كاملة معاً في شاشة واحدة.
class _FourCategoriesSection extends StatelessWidget {
  const _FourCategoriesSection({
    required this.categories,
    required this.photoHeight,
    required this.isCompact,
    required this.onCategoryTap,
  });

  final List<ServiceCategory> categories;
  final double photoHeight;
  final bool isCompact;
  final ValueChanged<ServiceCategory> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    final rows = <List<ServiceCategory>>[];
    for (var i = 0; i < categories.length; i += 2) {
      rows.add(
        categories.sublist(
          i,
          (i + 2 > categories.length) ? categories.length : i + 2,
        ),
      );
    }

    return Container(
      color: BunyanColors.cardBg,
      padding: EdgeInsets.fromLTRB(
        16,
        isCompact ? 10 : 16,
        16,
        isCompact ? 8 : 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'خدمات البناء والتجديد',
            style: TextStyle(
              fontSize: isCompact ? 15.0 : 16.2,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: BunyanColors.inkPrimary,
            ),
          ),
          SizedBox(height: isCompact ? 8 : 12),
          for (var r = 0; r < rows.length; r++) ...[
            if (r > 0) SizedBox(height: isCompact ? 8 : 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _FramelessCategoryTile(
                    category: rows[r][0],
                    photoHeight: photoHeight,
                    onTap: () => onCategoryTap(rows[r][0]),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: rows[r].length > 1
                      ? _FramelessCategoryTile(
                          category: rows[r][1],
                          photoHeight: photoHeight,
                          onTap: () => onCategoryTap(rows[r][1]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FramelessCategoryTile extends StatelessWidget {
  const _FramelessCategoryTile({
    required this.category,
    required this.photoHeight,
    required this.onTap,
  });

  final ServiceCategory category;
  final double photoHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: photoHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: const Color(0x14000000),
                width: 0.6,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              category.imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: BunyanColors.subtleBg,
                child: Icon(
                  Icons.architecture_rounded,
                  color: BunyanColors.primary700,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            category.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.8,
              fontWeight: FontWeight.w500,
              height: 1.25,
              color: BunyanColors.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// نافذة اختيار نوع العمل السريعة المستوحاة من اللقطة H02 (Get Expert Help).
class _WorkTypePickerSheet extends StatefulWidget {
  const _WorkTypePickerSheet({
    required this.workTypes,
    this.initialSelection,
  });

  final List<String> workTypes;
  final String? initialSelection;

  @override
  State<_WorkTypePickerSheet> createState() => _WorkTypePickerSheetState();
}

class _WorkTypePickerSheetState extends State<_WorkTypePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final allowedSet = widget.workTypes.toSet();
    final filteredEntries = YemeniTradesTaxonomy.filterWorkTypeEntries(_query)
        .where((e) => allowedSet.contains(e.title))
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 16, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'إغلاق',
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'اختر نوع العمل المطلوب',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, size: 19),
                  hintText: 'اكتب المهنة أو العمل (سباك، خرائط، عظم، رنج، نيس...)',
                ),
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                itemCount: filteredEntries.length,
                separatorBuilder: (_, _) => const Divider(indent: 16),
                itemBuilder: (context, index) {
                  final entry = filteredEntries[index];
                  final workType = entry.title;
                  final isSelected = workType == widget.initialSelection;
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 4,
                    ),
                    title: Text(
                      workType,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? BunyanColors.primary800
                            : BunyanColors.inkPrimary,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        entry.colloquialHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.8,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: BunyanColors.primary800,
                            size: 19,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(workType),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
