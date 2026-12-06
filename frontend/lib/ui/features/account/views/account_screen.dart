import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/bunyan_status_badge.dart';
import '../../auth/view_models/auth_session_controller.dart';
import '../../pro_directory/views/public_pro_profile_screen.dart';

/// الشاشة (06/حسابي): شاشة الملف والحساب الشخصي المستوحاة بدقة من Houzz Profile (`profile.jpg` & `profile (2).jpg`):
/// - غلاف معماري علوي يمتد خلف شريط الحالة، تتوسط حافته السفلية بطاقة الحرف الأول المربعة بإطار أبيض نقي.
/// - شريط علوي مثبت يتحوّل بسلاسة (`60fps` عبر `ValueNotifier`) عند التمرير من شفاف فوق الصورة إلى أبيض مع عنوان الاسم.
/// - زرا التعديل `✏️` (تحرير الاسم ورقم الجوال) والإعدادات `⚙️` في الأعلى.
/// - قائمة بيضاء نظيفة بفواصل رفيعة وحركة دخول متدرجة `BunyanEntranceItem`.
class AccountScreen extends StatefulWidget {
  const AccountScreen({
    required this.session,
    required this.requestsRepository,
    required this.unreadMessagesCount,
    required this.onOpenProSetup,
    required this.onRequestService,
    required this.onOpenMyProjects,
    required this.onOpenMessages,
    required this.onSwitchToVerifiedProDemo,
    required this.onSignedOut,
    this.activeProProfile,
    super.key,
  });

  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;
  final DirectoryProProfile? activeProProfile;
  final int unreadMessagesCount;
  final VoidCallback onOpenProSetup;
  final VoidCallback onRequestService;
  final VoidCallback onOpenMyProjects;
  final VoidCallback onOpenMessages;
  final VoidCallback onSwitchToVerifiedProDemo;
  final VoidCallback onSignedOut;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _collapseProgress = ValueNotifier<double>(0.0);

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
    _collapseProgress.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final next = ((_scrollController.offset - 22.0) / 92.0).clamp(0.0, 1.0);
    if ((next - _collapseProgress.value).abs() > 0.01) {
      _collapseProgress.value = next;
    }
  }

  void _openEditContactSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => _EditAccountContactSheet(session: widget.session),
    );
  }

  void _openSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => _AccountSettingsSheet(
        session: widget.session,
        onEditContact: () {
          Navigator.of(sheetCtx).pop();
          _openEditContactSheet();
        },
        onSignOut: () {
          Navigator.of(sheetCtx).pop();
          widget.onSignedOut();
        },
      ),
    );
  }

  void _openSupportSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => const _BunyanSupportSheet(),
    );
  }

  void _openPublicProfile(DirectoryProProfile profile) {
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (previewCtx) => PublicProProfileScreen(
          profile: profile,
          onContactPro: () {
            ScaffoldMessenger.of(previewCtx)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: BunyanColors.primary900,
                  content: Text(
                    'هذا هو ملفك العام كما يظهر لأصحاب المشاريع في دليل بُنيان.',
                    style: TextStyle(color: Colors.white, fontSize: 12.8),
                  ),
                ),
              );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final coverHeight = topInset + 72.0;
    const avatarSize = 78.0;
    const avatarOverlap = avatarSize / 2;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.session, widget.requestsRepository]),
      builder: (context, _) {
        final fullName = (widget.session.userFullName?.trim().isNotEmpty ?? false)
            ? widget.session.userFullName!.trim()
            : 'مستخدم بُنيان';
        final email = widget.session.userEmail ?? '';
        final phone = widget.session.userPhone.trim();
        final hasPro = widget.session.hasProWorkspace;
        final proState = widget.session.proProfileState;
        final myRequestsCount =
            widget.requestsRepository.requestsForOwner(email).length;

        final (proBadgeLabel, proBadgeType) = switch (proState) {
          ProProfileState.verified => ('مهني معتمد', BunyanBadgeType.verified),
          ProProfileState.underReview => (
              'قيد مراجعة الإدارة',
              BunyanBadgeType.warning,
            ),
          ProProfileState.needsCompletion => (
              'يحتاج استكمالاً',
              BunyanBadgeType.danger,
            ),
          ProProfileState.incomplete => (
              'مسودة ملف مهني',
              BunyanBadgeType.info,
            ),
          ProProfileState.none => ('', BunyanBadgeType.info),
        };

        return ColoredBox(
          color: BunyanColors.cardBg,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    children: [
                      // 1. الغلاف المعماري + مربع الهوية المتراكب في المنتصف
                      SizedBox(
                        height: coverHeight + avatarOverlap,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.topCenter,
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: coverHeight,
                              child: ValueListenableBuilder<double>(
                                valueListenable: _collapseProgress,
                                builder: (context, t, child) {
                                  return Transform.translate(
                                    offset: Offset(0, -t * 14),
                                    child: child,
                                  );
                                },
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    const BunyanAssetImage(
                                      'assets/images/cat_engineering.jpg',
                                      logicalWidth: 460,
                                      fit: BoxFit.cover,
                                    ),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withValues(alpha: 0.42),
                                            Colors.black.withValues(alpha: 0.14),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              top: coverHeight - avatarOverlap,
                              child: ValueListenableBuilder<double>(
                                valueListenable: _collapseProgress,
                                builder: (context, t, child) {
                                  final scale = lerpDouble(1.0, 0.84, t)!;
                                  return Transform.scale(
                                    scale: scale,
                                    child: child,
                                  );
                                },
                                child: Container(
                                  width: avatarSize,
                                  height: avatarSize,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF3E5260),
                                    borderRadius: BorderRadius.circular(3),
                                    border: Border.all(
                                      color: BunyanColors.cardBg,
                                      width: 3.5,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x1F000000),
                                        blurRadius: 10,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    fullName.characters.first,
                                    style: const TextStyle(
                                      fontSize: 33,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 6),

                      // 2. اسم المستخدم وبيانات التواصل المختصرة في المنتصف
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            Text(
                              fullName,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                                color: BunyanColors.inkPrimary,
                              ),
                            ),
                            if (email.isNotEmpty || phone.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  [
                                    if (email.isNotEmpty) email,
                                    if (phone.isNotEmpty)
                                      '${widget.session.userCountryCode} $phone',
                                  ].join('  •  '),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.8,
                                    color: BunyanColors.inkMuted,
                                    fontFeatures: BunyanTypography.tabularNums,
                                  ),
                                ),
                              ),
                            ],
                            if (hasPro && proBadgeLabel.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              BunyanStatusBadge(
                                label: proBadgeLabel,
                                type: proBadgeType,
                                icon: proState == ProProfileState.verified
                                    ? Icons.verified_rounded
                                    : Icons.architecture_rounded,
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      // 3. قائمة الإجراءات النظيفة على طراز Houzz Profile
                      BunyanEntranceItem(
                        index: 0,
                        child: _ProfileMenuRow(
                          tileKey: const ValueKey<String>(
                            'account_pro_setup_tile',
                          ),
                          leading: !hasPro
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6C344),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: const Text(
                                    'جديد',
                                    style: TextStyle(
                                      fontSize: 10.6,
                                      fontWeight: FontWeight.w800,
                                      color: BunyanColors.inkPrimary,
                                    ),
                                  ),
                                )
                              : const Icon(
                                  Icons.architecture_rounded,
                                  size: 20,
                                  color: BunyanColors.primary800,
                                ),
                          title: hasPro
                              ? 'إعداد الملف المهني ومعرض الأعمال'
                              : 'قدّم خدماتك كمهني في بُنيان',
                          onTap: widget.onOpenProSetup,
                        ),
                      ),
                      const _MenuRowDivider(),

                      BunyanEntranceItem(
                        index: 1,
                        child: _ProfileMenuRow(
                          tileKey: const ValueKey<String>(
                            'account_quick_action_tile',
                          ),
                          leading: const Icon(
                            Icons.add_circle_rounded,
                            size: 20,
                            color: BunyanColors.inkMuted,
                          ),
                          title: hasPro
                              ? 'إضافة صور ومشاريع لمعرض أعمالي'
                              : 'اطلب خدمة لمشروعك',
                          onTap: hasPro
                              ? widget.onOpenProSetup
                              : widget.onRequestService,
                        ),
                      ),
                      const _MenuRowDivider(),

                      BunyanEntranceItem(
                        index: 2,
                        child: _ProfileMenuRow(
                          tileKey: const ValueKey<String>(
                            'account_my_projects_tile',
                          ),
                          leading: const Icon(
                            Icons.grid_view_rounded,
                            size: 20,
                            color: BunyanColors.inkMuted,
                          ),
                          title: 'مشاريعي وطلباتي',
                          badgeText:
                              myRequestsCount > 0 ? '$myRequestsCount' : null,
                          onTap: widget.onOpenMyProjects,
                        ),
                      ),
                      const _MenuRowDivider(),

                      BunyanEntranceItem(
                        index: 3,
                        child: _ProfileMenuRow(
                          tileKey: const ValueKey<String>(
                            'account_updates_tile',
                          ),
                          leading: const Icon(
                            Icons.campaign_rounded,
                            size: 20,
                            color: BunyanColors.inkMuted,
                          ),
                          title: 'التحديثات والمراسلات',
                          badgeText: widget.unreadMessagesCount > 0
                              ? '${widget.unreadMessagesCount}'
                              : null,
                          badgeIsAccent: widget.unreadMessagesCount > 0,
                          onTap: widget.onOpenMessages,
                        ),
                      ),
                      const _MenuRowDivider(),

                      BunyanEntranceItem(
                        index: 4,
                        child: _ProfileMenuRow(
                          tileKey: const ValueKey<String>(
                            'account_public_profile_tile',
                          ),
                          leading: const Icon(
                            Icons.person_rounded,
                            size: 20,
                            color: BunyanColors.inkMuted,
                          ),
                          title: widget.activeProProfile != null
                              ? 'الملف العام في الدليل'
                              : 'البيانات الشخصية ورقم الجوال',
                          onTap: widget.activeProProfile != null
                              ? () => _openPublicProfile(
                                    widget.activeProProfile!,
                                  )
                              : _openEditContactSheet,
                        ),
                      ),

                      if (email.toLowerCase() != 'mimar@bunyan.ye') ...[
                        const _MenuRowDivider(),
                        BunyanEntranceItem(
                          index: 5,
                          child: _ProfileMenuRow(
                            tileKey: const ValueKey<String>(
                              'switch_to_mimar_pro_demo_tile',
                            ),
                            leading: const Icon(
                              Icons.swap_horiz_rounded,
                              size: 20,
                              color: BunyanColors.verifiedInk,
                            ),
                            title: 'التبديل لحساب المهني (معمار اليمن)',
                            onTap: widget.onSwitchToVerifiedProDemo,
                          ),
                        ),
                      ],
                      const _MenuRowDivider(),

                      BunyanEntranceItem(
                        index: 6,
                        child: _ProfileMenuRow(
                          tileKey: const ValueKey<String>(
                            'account_support_tile',
                          ),
                          leading: const Icon(
                            Icons.help_rounded,
                            size: 20,
                            color: BunyanColors.inkMuted,
                          ),
                          title: 'المساعدة والدعم في بُنيان',
                          onTap: _openSupportSheet,
                        ),
                      ),
                      const _MenuRowDivider(),

                      BunyanEntranceItem(
                        index: 7,
                        child: _ProfileMenuRow(
                          tileKey: const ValueKey<String>(
                            'account_sign_out_btn',
                          ),
                          leading: const Icon(
                            Icons.logout_rounded,
                            size: 20,
                            color: BunyanColors.dangerInk,
                          ),
                          title: 'تسجيل الخروج',
                          titleColor: BunyanColors.dangerInk,
                          onTap: widget.onSignedOut,
                        ),
                      ),

                      // مساحة تمرير تتيح انكماش الشريط العلوي بسلاسة مثل لقطة Houzz profile (2)
                      const SizedBox(height: 140),
                    ],
                  ),
                ),
              ),

              // 4. الشريط العلوي المتحوّل والمثبت (60fps بدون setState أثناء التمرير)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ValueListenableBuilder<double>(
                  valueListenable: _collapseProgress,
                  builder: (context, t, _) {
                    final barBg = Color.lerp(
                      Colors.transparent,
                      BunyanColors.cardBg,
                      t,
                    )!;
                    final iconColor = Color.lerp(
                      Colors.white,
                      BunyanColors.inkPrimary,
                      t,
                    )!;
                    final titleOpacity = ((t - 0.55) / 0.45).clamp(0.0, 1.0);

                    return Container(
                      padding: EdgeInsets.fromLTRB(12, topInset + 4, 12, 4),
                      decoration: BoxDecoration(
                        color: barBg,
                        border: Border(
                          bottom: BorderSide(
                            color: BunyanColors.border.withValues(alpha: t),
                          ),
                        ),
                      ),
                      child: SizedBox(
                        height: 44,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Opacity(
                              opacity: titleOpacity,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 88,
                                ),
                                child: Text(
                                  fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.inkPrimary,
                                  ),
                                ),
                              ),
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: const ValueKey<String>(
                                      'account_edit_profile_btn',
                                    ),
                                    tooltip: 'تعديل البيانات',
                                    onPressed: _openEditContactSheet,
                                    icon: Icon(
                                      Icons.edit_rounded,
                                      size: 21,
                                      color: iconColor,
                                    ),
                                  ),
                                  IconButton(
                                    key: const ValueKey<String>(
                                      'account_settings_btn',
                                    ),
                                    tooltip: 'الإعدادات',
                                    onPressed: _openSettingsSheet,
                                    icon: Icon(
                                      Icons.settings_rounded,
                                      size: 21,
                                      color: iconColor,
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
          ),
        );
      },
    );
  }
}

class _MenuRowDivider extends StatelessWidget {
  const _MenuRowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 20,
      endIndent: 20,
      color: Color(0xFFECE9E2),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.tileKey,
    required this.leading,
    required this.title,
    required this.onTap,
    this.badgeText,
    this.badgeIsAccent = false,
    this.titleColor,
  });

  final Key tileKey;
  final Widget leading;
  final String title;
  final VoidCallback onTap;
  final String? badgeText;
  final bool badgeIsAccent;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BunyanColors.cardBg,
      child: InkWell(
        key: tileKey,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: leading,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w500,
                      color: titleColor ?? BunyanColors.inkPrimary,
                    ),
                  ),
                ),
                if (badgeText != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeIsAccent
                          ? BunyanColors.accent500
                          : BunyanColors.primary50,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      badgeText!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeIsAccent
                            ? Colors.white
                            : BunyanColors.primary800,
                        fontFeatures: BunyanTypography.tabularNums,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: BunyanColors.inkHint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditAccountContactSheet extends StatefulWidget {
  const _EditAccountContactSheet({required this.session});

  final AuthSessionController session;

  @override
  State<_EditAccountContactSheet> createState() =>
      _EditAccountContactSheetState();
}

class _EditAccountContactSheetState extends State<_EditAccountContactSheet> {
  static const List<String> _countryCodes = <String>['+967', '+966', '+971'];

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late String _selectedCode;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.session.userFullName ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.session.userPhone,
    );
    final currentCode = widget.session.userCountryCode;
    _selectedCode =
        _countryCodes.contains(currentCode) ? currentCode : '+967';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      setState(() {
        _errorText = 'يرجى إدخال الاسم الكامل (حرفان على الأقل).';
      });
      return;
    }
    widget.session.updateUserContact(
      fullName: name,
      countryCode: _selectedCode,
      phoneNumber: _phoneController.text.trim(),
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BunyanColors.primary900,
          content: Text(
            'تم حفظ تحديثات الحساب بنجاح.',
            style: TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                const Expanded(
                  child: Text(
                    'تعديل الاسم وبيانات التواصل',
                    style: TextStyle(
                      fontSize: 16.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('edit_account_name_input'),
              controller: _nameController,
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: const InputDecoration(
                labelText: 'الاسم الكامل *',
                hintText: 'مثال: علي محمد داهم',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'رقم الجوال للتواصل في المشاريع',
              style: TextStyle(
                fontSize: 12.6,
                fontWeight: FontWeight.w600,
                color: BunyanColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedCode,
                      items: _countryCodes
                          .map(
                            (code) => DropdownMenuItem<String>(
                              value: code,
                              child: Text(
                                code,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: BunyanTypography.tabularNums,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCode = val);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      key: const ValueKey<String>('edit_account_phone_input'),
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
                      ],
                      decoration: const InputDecoration(
                        hintText: '77X XXX XXX',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontSize: 12.2,
                  color: BunyanColors.dangerInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey<String>('save_account_contact_btn'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onPressed: _save,
              child: const Text(
                'حفظ التعديلات',
                style: TextStyle(fontSize: 14.2, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountSettingsSheet extends StatelessWidget {
  const _AccountSettingsSheet({
    required this.session,
    required this.onEditContact,
    required this.onSignOut,
  });

  final AuthSessionController session;
  final VoidCallback onEditContact;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                const Expanded(
                  child: Text(
                    'إعدادات الحساب والخصوصية',
                    style: TextStyle(
                      fontSize: 16.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.badge_outlined,
                color: BunyanColors.primary800,
              ),
              title: const Text(
                'تحديث الاسم ورقم الجوال',
                style: TextStyle(fontSize: 13.8, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                session.userEmail ?? '',
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: onEditContact,
            ),
            const Divider(height: 1),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.gavel_rounded,
                color: BunyanColors.primary800,
              ),
              title: Text(
                'شروط الاستخدام وسياسة الخصوصية',
                style: TextStyle(fontSize: 13.8, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'تحفظ منصة بُنيان بيانات الحساب والمراسلات ومرفقات العقود بخصوصية تامة.',
                style: TextStyle(fontSize: 12),
              ),
            ),
            const Divider(height: 1),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.info_outline_rounded,
                color: BunyanColors.inkMuted,
              ),
              title: Text(
                'إصدار تطبيق بُنيان',
                style: TextStyle(fontSize: 13.8, fontWeight: FontWeight.w600),
              ),
              trailing: Text(
                '1.0.0 (MVP)',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontSize: 12.2,
                  color: BunyanColors.inkMuted,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: BunyanColors.dangerInk,
                side: const BorderSide(color: BunyanColors.dangerBorder),
                minimumSize: const Size(double.infinity, 44),
              ),
              onPressed: onSignOut,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('تسجيل الخروج من الحساب'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BunyanSupportSheet extends StatelessWidget {
  const _BunyanSupportSheet();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                const Expanded(
                  child: Text(
                    'المساعدة والدعم في بُنيان',
                    style: TextStyle(
                      fontSize: 16.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            const _SupportPointTile(
              icon: Icons.track_changes_rounded,
              title: 'حفظ النطاق وتحديثاته',
              subtitle:
                  'تُربط كل محادثة وعرض سعر برقم إصدار النطاق لضمان وضوح المطلوب للطرفين.',
            ),
            const SizedBox(height: 10),
            const _SupportPointTile(
              icon: Icons.draw_outlined,
              title: 'العقد المدمج والتوقيع الإلكتروني',
              subtitle:
                  'يرتبط العرض المقبول بصيغة العقد المعتمدة للمهني مع توقيع الطرفين قبل بدء التنفيذ.',
            ),
            const SizedBox(height: 10),
            const _SupportPointTile(
              icon: Icons.verified_outlined,
              title: 'مراجعة الإدارة واستلام المراحل',
              subtitle:
                  'تتابع إدارة بُنيان اعتماد المهنيين، وتظل مراحل التنفيذ قيد الاستلام حتى يعتمدها المالك.',
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BunyanColors.primary50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'للتواصل مع فريق دعم بُنيان: support@bunyan.ye',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.6,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.primary800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportPointTile extends StatelessWidget {
  const _SupportPointTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: BunyanColors.primary50,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: BunyanColors.primary800),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.4,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.2,
                  height: 1.45,
                  color: BunyanColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

