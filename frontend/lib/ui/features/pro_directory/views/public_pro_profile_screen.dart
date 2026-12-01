import 'package:flutter/material.dart';

import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';

/// الشاشة (07): ملف المهني العام الكامل — مبنية بدقة تشريحية على لقطات تطبيق Houzz الفعلية
/// (20-280، 29-287، 40-200، 45-672) ومكيّفة لقواعد بُنيان MVP (الإصدار 03 — الصفحات 2، 8، 9، 11، 13، 14):
/// - تمرير طولي تحريري واحد بكتل بيضاء صافية تفصلها فواصل دافئة (8dp).
/// - غلاف معماري تتوسط حافته بطاقة الشعار المربعة البارزة (100×100dp)، مع شريط علوي يتقلص ويثبت باسم المهني عند النزول.
/// - قسم «المزايا» (مشاريع منجزة على بُنيان، سنوات الخبرة، وصيغة عقد معتمدة).
/// - قسم «المشاريع المنفّذة» كبطاقات ألبومات أفقية قابلة للفتح والمعاينة.
/// - النبذة القابلة للتوسيع («اقرأ المزيد») وتفاصيل النشاط، الخدمات المقدّمة، ومناطق الخدمة الفعلية.
/// - قسم «التقييمات» مع «ردّ المهني» المضمّن دون عناصر شبكات اجتماعية دخيلة.
/// - شريط سفلي ثابت بزر واحد عريض وواضح («راسل المهني») مطابق تماماً لـ Houzz (Send Message) بدون تشتيت المستخدم بزرّين متنافسين.
class PublicProProfileScreen extends StatefulWidget {
  const PublicProProfileScreen({
    required this.profile,
    required this.onContactPro,
    this.highlightedWorkType,
    this.highlightedGovernorateId,
    this.highlightedDirectorateId,
    super.key,
  });

  final DirectoryProProfile profile;
  final VoidCallback onContactPro;
  final String? highlightedWorkType;
  final String? highlightedGovernorateId;
  final String? highlightedDirectorateId;

  @override
  State<PublicProProfileScreen> createState() => _PublicProProfileScreenState();
}

class _PublicProProfileScreenState extends State<PublicProProfileScreen> {
  final ScrollController _scrollController = ScrollController();
  final YemenLocationsRepository _locationsRepo =
      const YemenLocationsRepository();

  bool _showPinnedHeader = false;
  bool _bioExpanded = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    final shouldPin = _scrollController.hasClients &&
        _scrollController.offset >= 132.0;
    if (shouldPin != _showPinnedHeader) {
      setState(() => _showPinnedHeader = shouldPin);
    }
  }

  String _formatCompletedProjects(int count) {
    if (count <= 0) return 'انضم حديثاً إلى بُنيان';
    if (count == 1) return 'مشروع منجز على بُنيان';
    if (count == 2) return 'مشروعان منجزان على بُنيان';
    if (count <= 10) return '$count مشاريع منجزة على بُنيان';
    return '$count مشروعاً منجزاً على بُنيان';
  }

  String _formatExperience(int years) {
    if (years <= 2) return 'خبرة سنتين';
    if (years <= 10) return 'خبرة $years سنوات';
    return 'خبرة $years سنة';
  }

  void _openVerificationSheet() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8D4CC),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: BunyanColors.verifiedBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.verified_user_rounded,
                    color: BunyanColors.verifiedInk,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'ماذا يعني «ترخيص موثّق» في بُنيان؟',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'راجعت إدارة منصة بُنيان وثائق الهوية ومزاولة المهنة/السجل التجاري لهذا المهني، كما اعتمدت صيغة العقد الخاصة به لربطها بعروض الأسعار المقبولة قبل التوقيع.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BunyanColors.scaffoldBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: BunyanColors.border),
              ),
              child: const Text(
                'حفاظاً على الخصوصية، تُحفظ نسخ الوثائق الرسمية لدى الإدارة المخوّلة فقط، وتظهر صيغة العقد الكاملة لأطراف المشروع عند قبول عرض السعر.',
                style: TextStyle(
                  fontSize: 12.4,
                  height: 1.48,
                  color: BunyanColors.inkPrimary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: const Text('حسناً، فهمت'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAlbumViewer(ProPortfolioAlbum album) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ProjectAlbumViewerSheet(
        proName: widget.profile.name,
        album: album,
      ),
    );
  }

  void _openAllAlbumsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.94,
        builder: (context, controller) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    Expanded(
                      child: Text(
                        'جميع المشاريع المنفّذة (${widget.profile.albums.length})',
                        style: const TextStyle(
                          fontSize: 16.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.profile.albums.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final album = widget.profile.albums[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _openAlbumViewer(album);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: BunyanColors.cardBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: BunyanColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: 150,
                              child: Image.asset(
                                album.photos.first,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    album.title,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${album.locationLabel} • ${album.declaredPhotoCount} صور',
                                    style: const TextStyle(
                                      fontSize: 12.2,
                                      color: BunyanColors.inkMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    album.summary,
                                    style: const TextStyle(
                                      fontSize: 12.8,
                                      height: 1.45,
                                      color: BunyanColors.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openAllReviewsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.94,
        builder: (context, controller) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    Expanded(
                      child: Text(
                        'تقييمات العملاء (${widget.profile.reviewCount})',
                        style: const TextStyle(
                          fontSize: 16.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.profile.reviews.length,
                  separatorBuilder: (_, _) => const Divider(height: 24),
                  itemBuilder: (context, index) => _ClientReviewCard(
                    review: widget.profile.reviews[index],
                    proInitial: widget.profile.name.trim().characters.first,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _handleShareProfile() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BunyanColors.primary900,
          content: Text(
            'تم نسخ رابط ملف «${widget.profile.name}» للمشاركة',
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final pro = widget.profile;
    final initial =
        pro.name.trim().isNotEmpty ? pro.name.trim().characters.first : 'ب';
    final heroAsset =
        pro.portfolioAssets.isNotEmpty ? pro.portfolioAssets.first : null;
    final coverageText = _locationsRepo.formatCoverageSummary(pro.coverages);
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: const Color(0xFFF2EFEA),
      body: Column(
        children: [
          // 1. المحتوى الطولي القابل للتمرير + الشريط العلوي المتقلص الثابت عند النزول
          Expanded(
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 780),
                    child: SingleChildScrollView(
                      key: const ValueKey<String>('pro_profile_scroll_view'),
                      controller: _scrollController,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ====================================================
                          // الكتلة (1): الغلاف + بطاقة الشعار المربعة المتوسطة + الاسم والتقييم (20-280)
                          // ====================================================
                          ColoredBox(
                            color: BunyanColors.cardBg,
                            child: Column(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    SizedBox(
                                      height: 184 + topPad,
                                      width: double.infinity,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          if (heroAsset != null)
                                            Image.asset(
                                              heroAsset,
                                              fit: BoxFit.cover,
                                            )
                                          else
                                            const DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topRight,
                                                  end: Alignment.bottomLeft,
                                                  colors: [
                                                    BunyanColors.primary900,
                                                    BunyanColors.primary700,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          // تظليل علوي خفيف فقط لضمان وضوح زر الرجوع والمشاركة فوق أي سماء فاتحة
                                          const Positioned(
                                            top: 0,
                                            left: 0,
                                            right: 0,
                                            height: 88,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Color(0x66000000),
                                                    Color(0x00000000),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // بطاقة الشعار المربعة الفاخرة المتداخلة في المنتصف (100×100dp) كما في اللقطة 20-280
                                    Positioned(
                                      bottom: -48,
                                      child: Container(
                                        width: 100,
                                        height: 100,
                                        decoration: BoxDecoration(
                                          color: BunyanColors.cardBg,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 3,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.12),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        padding: const EdgeInsets.all(6),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: BunyanColors.primary900,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                initial,
                                                style: const TextStyle(
                                                  color: BunyanColors.accent300,
                                                  fontSize: 30,
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.05,
                                                ),
                                              ),
                                              if (pro.foundedYear != null) ...[
                                                const SizedBox(height: 3),
                                                Text(
                                                  'تأسس ${pro.foundedYear}',
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(
                                                      alpha: 0.78,
                                                    ),
                                                    fontSize: 9.8,
                                                    fontWeight: FontWeight.w600,
                                                    fontFeatures:
                                                        BunyanTypography
                                                            .tabularNums,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 58),

                                // الاسم والتخصص وسطر التقييم | ترخيص موثّق بالمنتصف (20-280)
                                Padding(
                                  padding:
                                      const EdgeInsetsDirectional.fromSTEB(
                                    16,
                                    0,
                                    16,
                                    18,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        pro.name,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 19.5,
                                          fontWeight: FontWeight.w700,
                                          height: 1.3,
                                          color: BunyanColors.inkPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        pro.categoryTitle,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13.0,
                                          fontWeight: FontWeight.w500,
                                          color: BunyanColors.inkMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 10),

                                      // سطر النجوم وعدد المراجعات | ترخيص موثّق (مطابق حرفياً لـ 20-280)
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          if (pro.hasReviews)
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                _FiveStarsDisplay(
                                                  rating: pro.rating!,
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  '${pro.reviewCount} تقييم',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        BunyanColors.inkMuted,
                                                    fontFeatures:
                                                        BunyanTypography
                                                            .tabularNums,
                                                  ),
                                                ),
                                              ],
                                            )
                                          else
                                            const Text(
                                              'انضم حديثاً • لا توجد مراجعات بعد',
                                              style: TextStyle(
                                                fontSize: 12.6,
                                                fontWeight: FontWeight.w500,
                                                color: BunyanColors.inkMuted,
                                              ),
                                            ),
                                          if (pro.isVerified) ...[
                                            Container(
                                              width: 1,
                                              height: 14,
                                              color: const Color(0xFFD2CEC7),
                                            ),
                                            InkWell(
                                              key: const ValueKey<String>(
                                                'verified_license_info_btn',
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              onTap: _openVerificationSheet,
                                              child: const Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 2,
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .verified_user_rounded,
                                                      size: 16,
                                                      color: BunyanColors
                                                          .verifiedInk,
                                                    ),
                                                    SizedBox(width: 4),
                                                    Text(
                                                      'ترخيص موثّق',
                                                      style: TextStyle(
                                                        fontSize: 12.8,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: BunyanColors
                                                            .inkPrimary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // ====================================================
                          // الكتلة (2): المزايا (Merits — 20-280)
                          // ====================================================
                          Container(
                            color: BunyanColors.cardBg,
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              16,
                              16,
                              16,
                              18,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'المزايا',
                                  style: TextStyle(
                                    fontSize: 16.0,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 11),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _ProfileMeritChip(
                                      icon: Icons.handshake_outlined,
                                      label: _formatCompletedProjects(
                                        pro.completedProjectsCount,
                                      ),
                                    ),
                                    _ProfileMeritChip(
                                      icon: Icons.workspace_premium_outlined,
                                      label:
                                          _formatExperience(pro.yearsExperience),
                                    ),
                                    if (pro.isVerified)
                                      const _ProfileMeritChip(
                                        icon: Icons.description_outlined,
                                        label: 'صيغة عقد معتمدة لدى بُنيان',
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // ====================================================
                          // الكتلة (3): المشاريع المنفّذة الأفقية (Projects — 20-280) + النبذة وتفاصيل النشاط (29-287)
                          // ====================================================
                          Container(
                            color: BunyanColors.cardBg,
                            padding:
                                const EdgeInsets.symmetric(vertical: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsetsDirectional.fromSTEB(
                                    16,
                                    0,
                                    16,
                                    12,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'المشاريع المنفّذة (${pro.albums.length})',
                                        style: const TextStyle(
                                          fontSize: 16.2,
                                          fontWeight: FontWeight.w700,
                                          color: BunyanColors.inkPrimary,
                                          fontFeatures:
                                              BunyanTypography.tabularNums,
                                        ),
                                      ),
                                      if (pro.albums.length > 1)
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          onTap: _openAllAlbumsSheet,
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 2,
                                            ),
                                            child: Text(
                                              'عرض الكل',
                                              style: TextStyle(
                                                fontSize: 13.2,
                                                fontWeight: FontWeight.w700,
                                                color: BunyanColors.primary800,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),

                                if (pro.albums.isEmpty)
                                  Padding(
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                      16,
                                      0,
                                      16,
                                      4,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: BunyanColors.scaffoldBg,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: BunyanColors.border,
                                        ),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.photo_library_outlined,
                                            size: 20,
                                            color: BunyanColors.inkMuted,
                                          ),
                                          SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              'لم يرفع المهني ألبومات مشاريع سابقة بعد. يمكنك مراسلته لطلب نماذج أعمال مرتبطة بمشروعك.',
                                              style: TextStyle(
                                                fontSize: 12.6,
                                                height: 1.45,
                                                color: BunyanColors.inkMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                else
                                  SizedBox(
                                    height: 204,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      padding:
                                          const EdgeInsetsDirectional.fromSTEB(
                                        16,
                                        0,
                                        16,
                                        2,
                                      ),
                                      itemCount: pro.albums.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: 10),
                                      itemBuilder: (context, idx) {
                                        final album = pro.albums[idx];
                                        return _HorizontalProjectAlbumCard(
                                          album: album,
                                          onTap: () => _openAlbumViewer(album),
                                        );
                                      },
                                    ),
                                  ),

                                // النبذة التعريفية وتفاصيل النشاط والخدمات ومناطق التغطية (29-287)
                                Padding(
                                  padding:
                                      const EdgeInsetsDirectional.fromSTEB(
                                    16,
                                    18,
                                    16,
                                    2,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pro.bio,
                                        maxLines: _bioExpanded ? null : 3,
                                        overflow: _bioExpanded
                                            ? TextOverflow.visible
                                            : TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.8,
                                          height: 1.55,
                                          color: BunyanColors.inkPrimary,
                                        ),
                                      ),
                                      if (pro.bio.length > 125) ...[
                                        const SizedBox(height: 6),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          onTap: () => setState(
                                            () =>
                                                _bioExpanded = !_bioExpanded,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 2,
                                            ),
                                            child: Text(
                                              _bioExpanded
                                                  ? 'عرض أقل'
                                                  : 'اقرأ المزيد',
                                              style: const TextStyle(
                                                fontSize: 13.2,
                                                fontWeight: FontWeight.w700,
                                                color: BunyanColors.inkPrimary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],

                                      const SizedBox(height: 18),
                                      const Divider(),
                                      const SizedBox(height: 16),

                                      // 1. الخدمات التي يقدّمها (مع تمييز المطابق لبحث المالك)
                                      const Text(
                                        'الخدمات التي يقدّمها',
                                        style: TextStyle(
                                          fontSize: 14.2,
                                          fontWeight: FontWeight.w700,
                                          color: BunyanColors.inkPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 7,
                                        runSpacing: 7,
                                        children:
                                            pro.servicesProvided.map((srv) {
                                          final isMatched =
                                              widget.highlightedWorkType == srv;
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isMatched
                                                  ? BunyanColors.verifiedBg
                                                  : const Color(0xFFF4F2EE),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: isMatched
                                                  ? Border.all(
                                                      color: BunyanColors
                                                          .verifiedBorder,
                                                    )
                                                  : null,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (isMatched) ...[
                                                  const Icon(
                                                    Icons.check_circle_rounded,
                                                    size: 14,
                                                    color: BunyanColors
                                                        .verifiedInk,
                                                  ),
                                                  const SizedBox(width: 5),
                                                ],
                                                Flexible(
                                                  child: Text(
                                                    srv,
                                                    style: TextStyle(
                                                      fontSize: 12.4,
                                                      fontWeight: isMatched
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                      color: isMatched
                                                          ? BunyanColors
                                                              .verifiedInk
                                                          : BunyanColors
                                                              .inkPrimary,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                      ),

                                      const SizedBox(height: 16),

                                      // 2. مناطق الخدمة الجغرافية
                                      _BusinessDetailItem(
                                        label: 'مناطق الخدمة (أين يقدّم خدماته؟)',
                                        value: coverageText,
                                      ),
                                      const SizedBox(height: 14),

                                      // 3. المقر الرئيسي
                                      _BusinessDetailItem(
                                        label: 'المقر الرئيسي',
                                        value: pro.headquarters,
                                      ),
                                      const SizedBox(height: 14),

                                      // 4. الفئة المهنية
                                      _BusinessDetailItem(
                                        label: 'الفئة المهنية',
                                        value: pro.categoryTitle,
                                      ),
                                      if (pro.isVerified) ...[
                                        const SizedBox(height: 14),
                                        const _BusinessDetailItem(
                                          label: 'حالة الترخيص والتوثيق',
                                          value:
                                              'هوية وترخيص موثّقان وصيغة عقد مراجعة ومعتمدة لدى إدارة بُنيان',
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // ====================================================
                          // الكتلة (4): تقييمات العملاء + ردّ المهني (40-200 و 45-672)
                          // ====================================================
                          Container(
                            color: BunyanColors.cardBg,
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              16,
                              16,
                              16,
                              24,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'التقييمات (${pro.reviewCount})',
                                          style: const TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w700,
                                            color: BunyanColors.inkPrimary,
                                            fontFeatures:
                                                BunyanTypography.tabularNums,
                                          ),
                                        ),
                                        if (pro.hasReviews) ...[
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              _FiveStarsDisplay(
                                                rating: pro.rating!,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 6),
                                              Directionality(
                                                textDirection:
                                                    TextDirection.ltr,
                                                child: Text(
                                                  pro.rating!
                                                      .toStringAsFixed(1),
                                                  style: const TextStyle(
                                                    fontSize: 13.8,
                                                    fontWeight: FontWeight.w700,
                                                    color: BunyanColors
                                                        .inkPrimary,
                                                    fontFeatures:
                                                        BunyanTypography
                                                            .tabularNums,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF4F2EE),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'مشاريع مكتملة عبر بُنيان',
                                        style: TextStyle(
                                          fontSize: 11.2,
                                          fontWeight: FontWeight.w600,
                                          color: BunyanColors.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                const Divider(),

                                if (pro.reviews.isEmpty) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: BunyanColors.scaffoldBg,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: BunyanColors.border,
                                      ),
                                    ),
                                    child: const Text(
                                      'لا توجد مراجعات منشورة بعد لهذا الملف. في بُنيان، تُكتب التقييمات حصرياً من قِبل أصحاب المشاريع بعد إتمام العمل واستلامه فعلياً.',
                                      style: TextStyle(
                                        fontSize: 12.8,
                                        height: 1.5,
                                        color: BunyanColors.inkMuted,
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  for (var i = 0;
                                      i < pro.reviews.length;
                                      i++) ...[
                                    const SizedBox(height: 16),
                                    _ClientReviewCard(
                                      review: pro.reviews[i],
                                      proInitial: initial,
                                    ),
                                    if (i < pro.reviews.length - 1) ...[
                                      const SizedBox(height: 16),
                                      const Divider(),
                                    ],
                                  ],
                                  if (pro.reviewCount > pro.reviews.length) ...[
                                    const SizedBox(height: 18),
                                    const Divider(),
                                    const SizedBox(height: 12),
                                    Center(
                                      child: TextButton(
                                        onPressed: _openAllReviewsSheet,
                                        child: Text(
                                          'عرض جميع التقييمات (${pro.reviewCount})',
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: BunyanColors.inkPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // الشريط العلوي المتقلص: عائم فوق الغلاف في الأعلى، ويتحول لشريط أبيض ثابت باسم المهني عند التمرير (29-287)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: _showPinnedHeader
                          ? BunyanColors.cardBg
                          : Colors.transparent,
                      border: _showPinnedHeader
                          ? const Border(
                              bottom: BorderSide(color: BunyanColors.border),
                            )
                          : null,
                    ),
                    padding: EdgeInsetsDirectional.fromSTEB(
                      8,
                      topPad + 4,
                      8,
                      6,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: Row(
                          children: [
                            _TopBarCircleAction(
                              buttonKey: const ValueKey<String>(
                                'pro_profile_back_btn',
                              ),
                              icon: Icons.arrow_back_rounded,
                              tooltip: 'العودة إلى نتائج الدليل',
                              isPinnedLight: _showPinnedHeader,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 180),
                                opacity: _showPinnedHeader ? 1.0 : 0.0,
                                child: Text(
                                  pro.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.8,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.inkPrimary,
                                  ),
                                ),
                              ),
                            ),
                            _TopBarCircleAction(
                              buttonKey: const ValueKey<String>(
                                'pro_profile_share_btn',
                              ),
                              icon: Icons.ios_share_rounded,
                              tooltip: 'مشاركة الملف المهني',
                              isPinnedLight: _showPinnedHeader,
                              onPressed: _handleShareProfile,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. الشريط السفلي الثابت الموحد بنمط Houzz (زر واحد عريض وواضح بدون تشتيت: «راسل المهني»)
          Container(
            decoration: const BoxDecoration(
              color: BunyanColors.cardBg,
              border: Border(top: BorderSide(color: BunyanColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const ValueKey<String>(
                          'profile_contact_pro_btn',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: BunyanColors.primary800,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 46),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        onPressed: widget.onContactPro,
                        icon: const Icon(
                          Icons.mail_outline_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'راسل المهني',
                          style: TextStyle(
                            fontSize: 14.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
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

class _TopBarCircleAction extends StatelessWidget {
  const _TopBarCircleAction({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.isPinnedLight,
    required this.onPressed,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final bool isPinnedLight;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPinnedLight
          ? Colors.transparent
          : Colors.black.withValues(alpha: 0.36),
      shape: const CircleBorder(),
      child: InkWell(
        key: buttonKey,
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              icon,
              size: 20,
              color: isPinnedLight ? BunyanColors.inkPrimary : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _FiveStarsDisplay extends StatelessWidget {
  const _FiveStarsDisplay({required this.rating, required this.size});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final threshold = index + 1;
        final IconData icon;
        if (rating >= threshold - 0.2) {
          icon = Icons.star_rounded;
        } else if (rating >= threshold - 0.7) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_border_rounded;
        }
        return Icon(icon, size: size, color: BunyanColors.starGold);
      }),
    );
  }
}

class _ProfileMeritChip extends StatelessWidget {
  const _ProfileMeritChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F2EE),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15.5, color: BunyanColors.inkPrimary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.4,
              fontWeight: FontWeight.w600,
              color: BunyanColors.inkPrimary,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة ألبوم مشروع أفقية مطابقة تماماً للقطة Houzz (20-280: Hillsborough, CA — 15 Photos).
class _HorizontalProjectAlbumCard extends StatelessWidget {
  const _HorizontalProjectAlbumCard({
    required this.album,
    required this.onTap,
  });

  final ProPortfolioAlbum album;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 158,
      child: Material(
        color: BunyanColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: BunyanColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 116,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(album.photos.first, fit: BoxFit.cover),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.52),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 12,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                album.locationLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.8,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        album.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.6,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      Text(
                        '${album.declaredPhotoCount} صور',
                        style: const TextStyle(
                          fontSize: 11.4,
                          color: BunyanColors.inkMuted,
                          fontFeatures: BunyanTypography.tabularNums,
                        ),
                      ),
                    ],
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

class _BusinessDetailItem extends StatelessWidget {
  const _BusinessDetailItem({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14.0,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.4,
            height: 1.48,
            color: BunyanColors.inkMuted,
          ),
        ),
      ],
    );
  }
}

/// بطاقة مراجعة عميل مع صندوق «ردّ المهني» المضمّن (مطابقة للقطتَي Houzz 40-200 و 45-672).
class _ClientReviewCard extends StatefulWidget {
  const _ClientReviewCard({
    required this.review,
    required this.proInitial,
  });

  final ProClientReview review;
  final String proInitial;

  @override
  State<_ClientReviewCard> createState() => _ClientReviewCardState();
}

class _ClientReviewCardState extends State<_ClientReviewCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final rev = widget.review;
    final clientInitial = rev.clientName.trim().characters.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: const Color(0xFFE6E2DA),
              child: Text(
                clientInitial,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.inkPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rev.clientName,
                    style: const TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rev.projectContext,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _FiveStarsDisplay(rating: rev.rating, size: 14),
                const SizedBox(height: 3),
                Text(
                  rev.dateLabel,
                  style: const TextStyle(
                    fontSize: 11.2,
                    color: BunyanColors.inkHint,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          '«${rev.comment}»',
          maxLines: _expanded ? null : 3,
          overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.4,
            height: 1.52,
            color: BunyanColors.inkPrimary,
          ),
        ),
        if (rev.comment.length > 120) ...[
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  _expanded ? 'عرض أقل' : 'اقرأ المزيد',
                  style: const TextStyle(
                    fontSize: 12.6,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],

        // صندوق ردّ المهني المضمّن تماماً كما في اللقطة 45-672 (Pro's Reply)
        if (rev.proReply != null && rev.proReply!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F6F3),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE9E5DD)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: BunyanColors.primary900,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          widget.proInitial,
                          style: const TextStyle(
                            color: BunyanColors.accent300,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: Text(
                          'ردّ المهني',
                          style: TextStyle(
                            fontSize: 12.6,
                            fontWeight: FontWeight.w700,
                            color: BunyanColors.inkPrimary,
                          ),
                        ),
                      ),
                      if (rev.proReplyDate != null)
                        Text(
                          rev.proReplyDate!,
                          style: const TextStyle(
                            fontSize: 11.0,
                            color: BunyanColors.inkHint,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    rev.proReply!,
                    style: const TextStyle(
                      fontSize: 12.8,
                      height: 1.48,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// نافذة عرض ألبوم صور المشروع عند الضغط على إحدى بطاقات «المشاريع المنفّذة».
class _ProjectAlbumViewerSheet extends StatefulWidget {
  const _ProjectAlbumViewerSheet({
    required this.proName,
    required this.album,
  });

  final String proName;
  final ProPortfolioAlbum album;

  @override
  State<_ProjectAlbumViewerSheet> createState() =>
      _ProjectAlbumViewerSheetState();
}

class _ProjectAlbumViewerSheetState extends State<_ProjectAlbumViewerSheet> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final photos = widget.album.photos;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(0, 8, 0, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8D4CC),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 16, 6),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'إغلاق',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.album.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          widget.proName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.0,
                            color: BunyanColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 230,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: photos.length,
                    onPageChanged: (v) => setState(() => _index = v),
                    itemBuilder: (context, idx) => Image.asset(
                      photos[idx],
                      fit: BoxFit.cover,
                    ),
                  ),
                  if (photos.length > 1)
                    PositionedDirectional(
                      bottom: 10,
                      end: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.60),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${_index + 1} / ${photos.length}',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: BunyanTypography.tabularNums,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _ProfileMeritChip(
                        icon: Icons.location_on_outlined,
                        label: widget.album.locationLabel,
                      ),
                      _ProfileMeritChip(
                        icon: Icons.check_circle_outline_rounded,
                        label: widget.album.workType,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.album.summary,
                    style: const TextStyle(
                      fontSize: 13.4,
                      height: 1.5,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

