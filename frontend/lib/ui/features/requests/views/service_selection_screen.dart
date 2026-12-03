import 'package:flutter/material.dart';

import '../../../../data/repositories/yemeni_trades_taxonomy.dart';
import '../../../core/theme/bunyan_colors.dart';

/// الشاشة الثانية في مسار التوصية (احصل على مساعدة المختصين — مطابقة لـ Get Expert Help):
/// - تعرض الفئات الأربع المعتمدة بصورة واضحة وقابلة للفتح، وحقل بحث فوري عن أي خدمة مهنية.
/// - فور لمس أي خدمة مهنية ينتقل المستخدم مباشرةً إلى الخطوات الـ 5 المتسلسلة للتوصية.
class ServiceSelectionScreen extends StatefulWidget {
  const ServiceSelectionScreen({
    this.initialCategoryId,
    required this.onServiceSelected,
    super.key,
  });

  final String? initialCategoryId;
  final void Function(String categoryId, String workType) onServiceSelected;

  @override
  State<ServiceSelectionScreen> createState() => _ServiceSelectionScreenState();
}

class _ServiceSelectionScreenState extends State<ServiceSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final Set<String> _expandedCategoryIds;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      }
    });
    _expandedCategoryIds = <String>{
      if (widget.initialCategoryId != null) widget.initialCategoryId!,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim();
    final categories = YemeniTradesTaxonomy.getCategories();
    final filteredServices = query.isEmpty
        ? const <WorkTypeTaxonomyEntry>[]
        : YemeniTradesTaxonomy.filterWorkTypeEntries(query);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          key: const ValueKey<String>('service_selection_close_btn'),
          tooltip: 'إغلاق',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.close_rounded,
            size: 24,
            color: BunyanColors.inkPrimary,
          ),
        ),
        title: const Text(
          'اختر الخدمة المطلوبة',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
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
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // حقل البحث الفوري عن أي خدمة مهنية
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: TextField(
                  key: const ValueKey<String>('service_selection_search_input'),
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: BunyanColors.inkPrimary,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFF6F5F2),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: BunyanColors.inkMuted,
                    ),
                    hintText:
                        'ابحث عن أي خدمة مهنية (سباك، عظم، خرائط، رنّاق...)',
                    hintStyle: const TextStyle(
                      fontSize: 13.2,
                      color: BunyanColors.inkMuted,
                    ),
                    suffixIcon: query.isNotEmpty
                        ? IconButton(
                            tooltip: 'مسح',
                            onPressed: () {
                              _searchController.clear();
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
                      horizontal: 12,
                      vertical: 11,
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
              const Divider(height: 1, color: Color(0xFFEAE6DF)),

              // عند البحث: عرض كل الخدمات المطابقة مباشرة، وعند الفراغ: الفئات الأربع وتحت كل فئة خدماتها
              Expanded(
                child: query.isNotEmpty
                    ? filteredServices.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'لم نجد خدمة بهذا الاسم؛ جرّب مثلاً: سباك، عظم، عزل، موقّص، خرائط، نيس.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            itemCount: filteredServices.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1, indent: 16),
                            itemBuilder: (context, index) {
                              final entry = filteredServices[index];
                              return _ServiceOptionTile(
                                entry: entry,
                                onTap: () => widget.onServiceSelected(
                                  entry.categoryId,
                                  entry.title,
                                ),
                              );
                            },
                          )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                        children: [
                          const Text(
                            'اختر الفئة أو ابحث في الأعلى عن الخدمة المطلوبة',
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w600,
                              color: BunyanColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          for (final cat in categories) ...[
                            Builder(
                              builder: (context) {
                                final isExpanded =
                                    _expandedCategoryIds.contains(cat.id);
                                final catServices = YemeniTradesTaxonomy
                                    .filterWorkTypeEntries(
                                  '',
                                  categoryId: cat.id,
                                );

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isExpanded
                                          ? BunyanColors.primary800
                                          : BunyanColors.border,
                                      width: isExpanded ? 1.4 : 1.0,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      InkWell(
                                        key: ValueKey<String>(
                                          'service_cat_header_${cat.id}',
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: () {
                                          setState(() {
                                            if (isExpanded) {
                                              _expandedCategoryIds.remove(
                                                cat.id,
                                              );
                                            } else {
                                              _expandedCategoryIds.add(cat.id);
                                            }
                                          });
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: Image.asset(
                                                  cat.imageAsset,
                                                  width: 48,
                                                  height: 48,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      cat.title,
                                                      style: const TextStyle(
                                                        fontSize: 15.0,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: BunyanColors
                                                            .inkPrimary,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      cat.subtitle,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 12.0,
                                                        height: 1.35,
                                                        color: BunyanColors
                                                            .inkMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Icon(
                                                isExpanded
                                                    ? Icons
                                                        .keyboard_arrow_up_rounded
                                                    : Icons
                                                        .keyboard_arrow_down_rounded,
                                                color: BunyanColors.inkMuted,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (isExpanded) ...[
                                        const Divider(height: 1),
                                        for (var i = 0;
                                            i < catServices.length;
                                            i++) ...[
                                          if (i > 0)
                                            const Divider(
                                              height: 1,
                                              indent: 16,
                                            ),
                                          _ServiceOptionTile(
                                            entry: catServices[i],
                                            onTap: () =>
                                                widget.onServiceSelected(
                                              catServices[i].categoryId,
                                              catServices[i].title,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceOptionTile extends StatelessWidget {
  const _ServiceOptionTile({
    required this.entry,
    required this.onTap,
  });

  final WorkTypeTaxonomyEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey<String>('service_opt_${entry.title}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      title: Text(
        entry.title,
        style: const TextStyle(
          fontSize: 14.2,
          fontWeight: FontWeight.w600,
          color: BunyanColors.inkPrimary,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          entry.colloquialHint,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.0,
            height: 1.35,
            color: BunyanColors.inkMuted,
          ),
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14,
        color: BunyanColors.inkMuted,
      ),
      onTap: onTap,
    );
  }
}
