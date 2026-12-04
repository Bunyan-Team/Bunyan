import 'package:flutter/material.dart';

import '../../../../data/repositories/pro_directory_repository.dart';
import '../../../../data/repositories/yemeni_trades_taxonomy.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/service_category.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';

/// شاشة البحث الشامل («ابحث في بُنيان»):
/// تبحث في كامل ملفات المهنيين (الاسم، الفئة، التخصصات، المناطق والمقر، المشاريع، التقييمات)
/// ثم تنقل المستخدم مباشرةً إلى شاشة الدليل والفلترة عند اختيار أي مهني أو خدمة أو كلمة بحث.
class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({
    this.initialQuery = '',
    required this.onSearchQuerySelected,
    required this.onCategorySelected,
    required this.onWorkTypeSelected,
    required this.onProSelectedForDirectory,
    super.key,
  });

  final String initialQuery;
  final ValueChanged<String> onSearchQuerySelected;
  final ValueChanged<ServiceCategory> onCategorySelected;
  final void Function(String categoryId, String workType) onWorkTypeSelected;
  final ValueChanged<DirectoryProProfile> onProSelectedForDirectory;

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  static const List<String> _popularQueries = [
    'سباك',
    'موقّص حجر',
    'مقاول عظم',
    'رنّاق',
    'خرائط',
    'عزل أسطح',
    'طاقة شمسية',
    'نيس وكري',
  ];

  final ProDirectoryRepository _directoryRepo = const ProDirectoryRepository();
  late final TextEditingController _controller;
  final FocusNode _searchFocusNode = FocusNode();
  bool _focusScheduled = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_focusScheduled) return;
    _focusScheduled = true;
    final routeAnim = ModalRoute.of(context)?.animation;
    if (routeAnim == null || routeAnim.status == AnimationStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    } else {
      void listener(AnimationStatus status) {
        if (status == AnimationStatus.completed) {
          routeAnim.removeStatusListener(listener);
          if (mounted) _searchFocusNode.requestFocus();
        }
      }

      routeAnim.addStatusListener(listener);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim();
    final categories = YemeniTradesTaxonomy.getCategories();
    final allPros = _directoryRepo.getAllProfiles();

    final matchingCategories = query.isEmpty
        ? categories
        : YemeniTradesTaxonomy.filterCategories(query, categories);
    final matchingServices = query.isEmpty
        ? const <WorkTypeTaxonomyEntry>[]
        : YemeniTradesTaxonomy.filterWorkTypeEntries(query).take(6).toList();

    final matchingPros = <({
      DirectoryProProfile pro,
      int score,
      String matchSourceLabel,
    })>[];
    if (query.isNotEmpty) {
      for (final pro in allPros) {
        final eval = YemeniTradesTaxonomy.evaluateProForQuery(pro, query);
        if (eval != null) {
          matchingPros.add((
            pro: pro,
            score: eval.score,
            matchSourceLabel: eval.matchSourceLabel,
          ));
        }
      }
      matchingPros.sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        return b.pro.completedProjectsCount.compareTo(
          a.pro.completedProjectsCount,
        );
      });
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          key: const ValueKey<String>('global_search_back_btn'),
          tooltip: 'رجوع',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: BunyanColors.inkPrimary,
          ),
        ),
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: TextField(
            key: const ValueKey<String>('global_bunyan_search_input'),
            controller: _controller,
            focusNode: _searchFocusNode,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: (val) {
              if (val.trim().isNotEmpty) {
                widget.onSearchQuerySelected(val.trim());
              }
            },
            style: const TextStyle(
              fontSize: 14.5,
              color: BunyanColors.inkPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: const Color(0xFFF3F2EE),
              hintText: 'ابحث في بُنيان: مهنة، مكتب، منطقة، مشروع...',
              hintStyle: const TextStyle(
                fontSize: 13.0,
                color: BunyanColors.inkMuted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 19,
                color: BunyanColors.inkMuted,
              ),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      tooltip: 'مسح',
                      onPressed: () {
                        _controller.clear();
                        setState(() {});
                      },
                      icon: const Icon(
                        Icons.cancel_rounded,
                        size: 18,
                        color: BunyanColors.inkMuted,
                      ),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 9,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(
                  color: BunyanColors.primary800,
                  width: 1.2,
                ),
              ),
            ),
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFEAE6DF)),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: AnimatedSwitcher(
            duration: BunyanMotion.fast,
            switchInCurve: BunyanMotion.curve,
            switchOutCurve: BunyanMotion.reverseCurve,
            child: ListView(
              key: ValueKey<bool>(query.isEmpty),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                if (query.isEmpty) ...[
                  const Text(
                    'أشهر المهن والخدمات في اليمن',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _popularQueries.map((term) {
                      return ActionChip(
                        label: Text(term),
                        onPressed: () => widget.onSearchQuerySelected(term),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'تصفح حسب الفئة والفلترة',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final cat in categories) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: BunyanAssetImage(
                          cat.imageAsset,
                          logicalWidth: 48,
                          width: 44,
                          height: 44,
                        ),
                      ),
                    title: Text(
                      cat.title,
                      style: const TextStyle(
                        fontSize: 14.2,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.inkPrimary,
                      ),
                    ),
                    subtitle: Text(
                      cat.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.0,
                        color: BunyanColors.inkMuted,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: BunyanColors.inkMuted,
                    ),
                    onTap: () => widget.onCategorySelected(cat),
                  ),
                  const Divider(height: 1),
                ],
              ] else ...[
                // 1. خيار الانتقال الفوري لنتائج هذا البحث داخل شاشة الفلترة
                ListTile(
                  key: const ValueKey<String>('global_search_submit_tile'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: BunyanColors.primary100),
                  ),
                  tileColor: BunyanColors.primary50,
                  leading: const Icon(
                    Icons.tune_rounded,
                    color: BunyanColors.primary800,
                  ),
                  title: Text(
                    'عرض كل نتائج «$query» في شاشة الفلترة',
                    style: const TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.primary900,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: BunyanColors.primary800,
                  ),
                  onTap: () => widget.onSearchQuerySelected(query),
                ),

                // 2. المهن والخدمات المطابقة
                if (matchingServices.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'المهن والخدمات المطابقة',
                    style: TextStyle(
                      fontSize: 13.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final srv in matchingServices) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(
                        Icons.work_outline_rounded,
                        size: 20,
                        color: BunyanColors.primary800,
                      ),
                      title: Text(
                        srv.title,
                        style: const TextStyle(
                          fontSize: 13.8,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      subtitle: Text(
                        srv.colloquialHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.8,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      onTap: () => widget.onWorkTypeSelected(
                        srv.categoryId,
                        srv.title,
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                ],

                // 3. المهنيون والملفات المطابقة (البحث الشامل داخل كامل ملف المهني)
                if (matchingPros.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    'المهنيون والمكاتب المطابقة (${matchingPros.length})',
                    style: const TextStyle(
                      fontSize: 13.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final hit in matchingPros) ...[
                    ListTile(
                      key: ValueKey<String>(
                        'global_search_pro_${hit.pro.id}',
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: ClipOval(
                        child: Container(
                          width: 44,
                          height: 44,
                          color: BunyanColors.primary50,
                          child: hit.pro.portfolioAssets.isNotEmpty
                              ? BunyanAssetImage(
                                  hit.pro.portfolioAssets.first,
                                  logicalWidth: 48,
                                  width: 44,
                                  height: 44,
                                )
                              : const Icon(
                                  Icons.person_outline_rounded,
                                  color: BunyanColors.primary800,
                                ),
                        ),
                      ),
                      title: Text(
                        hit.pro.name,
                        style: const TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${hit.pro.categoryTitle} • ${hit.matchSourceLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.0,
                              color: BunyanColors.primary800,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            hit.pro.headquarters,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: BunyanColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                      trailing: hit.pro.rating != null
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 15,
                                  color: BunyanColors.starGold,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  hit.pro.rating!.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: BunyanTypography.tabularNums,
                                  ),
                                ),
                              ],
                            )
                          : null,
                      onTap: () => widget.onProSelectedForDirectory(hit.pro),
                    ),
                    const Divider(height: 1),
                  ],
                ],

                if (matchingServices.isEmpty &&
                    matchingPros.isEmpty &&
                    matchingCategories.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'لا توجد نتائج مطابقة حالياً؛ جرّب كلمة أخرى مثل: سباك، موقّص، عظم، رنّاق، خرائط.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.2,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                    ),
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

