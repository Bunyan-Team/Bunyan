import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../view_models/auth_session_controller.dart';

/// الشاشة (04): التعريف واختيار الاستخدام («كيف تريد استخدام بُنيان؟»)
/// مصقولة بصياغة UX واضحة ومحفّزة وبدون عناصر نصية زائدة أسفل البطاقات.
class UsageSelectionScreen extends StatefulWidget {
  const UsageSelectionScreen({
    required this.session,
    required this.email,
    this.initialFullName = '',
    this.onCompletedForSeeker,
    this.onCompletedForProvider,
    super.key,
  });

  final AuthSessionController session;
  final String email;
  final String initialFullName;
  final ValueChanged<PendingAuthIntent?>? onCompletedForSeeker;
  final VoidCallback? onCompletedForProvider;

  @override
  State<UsageSelectionScreen> createState() => _UsageSelectionScreenState();
}

class _UsageSelectionScreenState extends State<UsageSelectionScreen> {
  late final TextEditingController _nameController;
  BunyanUsageChoice? _selectedChoice;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialFullName);
    _nameController.addListener(_onFormUpdated);
  }

  @override
  void dispose() {
    _nameController
      ..removeListener(_onFormUpdated)
      ..dispose();
    super.dispose();
  }

  void _onFormUpdated() {
    if (_nameError != null && _nameController.text.trim().length >= 2) {
      setState(() => _nameError = null);
    } else {
      setState(() {});
    }
  }

  bool get _canSubmit =>
      _nameController.text.trim().length >= 2 && _selectedChoice != null;

  void _handleContinue() {
    FocusScope.of(context).unfocus();
    final trimmedName = _nameController.text.trim();

    if (trimmedName.length < 2) {
      setState(() {
        _nameError = 'يرجى إدخال اسمك الكامل للمتابعة.';
      });
      return;
    }
    if (_selectedChoice == null) return;

    if (_selectedChoice == BunyanUsageChoice.seekingService) {
      final resolved = widget.session.completeSignIn(
        email: widget.email,
        fullName: trimmedName,
        proState: ProProfileState.none,
      );
      if (widget.onCompletedForSeeker != null) {
        widget.onCompletedForSeeker!(resolved);
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      return;
    }

    widget.session.completeSignIn(
      email: widget.email,
      fullName: trimmedName,
      proState: ProProfileState.incomplete,
    );
    if (widget.onCompletedForProvider != null) {
      widget.onCompletedForProvider!();
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BunyanColors.primary900,
            content: Text(
              'تم إنشاء الملف المهني الأولي — الشاشة التالية (05): إعداد الملف المهني',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
            duration: Duration(seconds: 2),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isProviderSelected =
        _selectedChoice == BunyanUsageChoice.offeringServices;

    return Scaffold(
      backgroundColor: BunyanColors.cardBg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: BunyanColors.cardBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'رجوع',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_rounded,
            size: 22,
            color: BunyanColors.inkPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. عنوان ترحيبي بنبرة محفّزة ومختصرة
                      const Text(
                        'عرّفنا بنفسك',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'خطوة واحدة تفصلك عن رحلة بناء أسهل وأكثر ثقة.',
                        style: TextStyle(
                          fontSize: 13.8,
                          height: 1.45,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 22),

                      // 2. الاسم الكامل
                      const Text(
                        'الاسم الكامل',
                        style: TextStyle(
                          fontSize: 13.2,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        key: const ValueKey<String>('onboarding_name_input'),
                        controller: _nameController,
                        textInputAction: TextInputAction.done,
                        style: const TextStyle(
                          fontSize: 14.5,
                          color: BunyanColors.inkPrimary,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: BunyanColors.cardBg,
                          hintText: 'مثال: علي محمد داهم',
                          hintStyle: const TextStyle(
                            fontSize: 13.5,
                            color: BunyanColors.inkHint,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(
                              color: _nameError != null
                                  ? BunyanColors.dangerInk
                                  : const Color(0xFFD2CEC7),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(
                              color: _nameError != null
                                  ? BunyanColors.dangerInk
                                  : const Color(0xFFD2CEC7),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(
                              color: _nameError != null
                                  ? BunyanColors.dangerInk
                                  : BunyanColors.primary800,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      if (_nameError != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          _nameError!,
                          style: const TextStyle(
                            fontSize: 12.2,
                            color: BunyanColors.dangerInk,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],

                      const SizedBox(height: 26),

                      // 3. سؤال الاستخدام بلغة واضحة ومحفّزة للطرفين
                      const Text(
                        'كيف تريد استخدام بُنيان؟',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // الخيار الأول: أبحث عن خدمة
                      _UsageChoiceTile(
                        tileKey: const ValueKey<String>('choice_seeker'),
                        title: 'أبحث عن خدمة',
                        description:
                            'لديّ منزل أو مشروع أريد بناءه أو تجديده، وأبحث عن أهل الخبرة والاختصاص لإنجازه بإتقان وراحة بال.',
                        icon: Icons.home_work_outlined,
                        isSelected: _selectedChoice ==
                            BunyanUsageChoice.seekingService,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          setState(() {
                            _selectedChoice = BunyanUsageChoice.seekingService;
                          });
                        },
                      ),
                      const SizedBox(height: 12),

                      // الخيار الثاني: أقدّم خدمات
                      _UsageChoiceTile(
                        tileKey: const ValueKey<String>('choice_provider'),
                        title: 'أقدّم خدمات',
                        description:
                            'أعمل في الهندسة أو المقاولات أو الحِرف أو التوريد، وأريد إبراز أعمالي والوصول إلى عملاء جادّين.',
                        icon: Icons.architecture_rounded,
                        isSelected: _selectedChoice ==
                            BunyanUsageChoice.offeringServices,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          setState(() {
                            _selectedChoice =
                                BunyanUsageChoice.offeringServices;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 4. الشريط السفلي المثبت بتباين واضح في حالتي الخمول والتفعيل
          Container(
            decoration: const BoxDecoration(
              color: BunyanColors.cardBg,
              border: Border(top: BorderSide(color: BunyanColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: SizedBox(
                      width: double.infinity,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 46),
                        child: FilledButton(
                          key: const ValueKey<String>('usage_continue_btn'),
                          style: FilledButton.styleFrom(
                            backgroundColor: BunyanColors.primary800,
                            disabledBackgroundColor: const Color(0xFFEBE8E2),
                            foregroundColor: Colors.white,
                            disabledForegroundColor: const Color(0xFF7D8690),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onPressed: _canSubmit ? _handleContinue : null,
                          child: Text(
                            isProviderSelected
                                ? 'متابعة وإعداد الملف المهني'
                                : 'متابعة',
                            style: const TextStyle(
                              fontSize: 14.5,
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
          ),
        ],
      ),
    );
  }
}

class _UsageChoiceTile extends StatelessWidget {
  const _UsageChoiceTile({
    required this.tileKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final Key tileKey;
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      child: BunyanTapScale(
        pressedScale: 0.985,
        child: AnimatedContainer(
          duration: BunyanMotion.fast,
          curve: BunyanMotion.curve,
          decoration: BoxDecoration(
            color: isSelected ? BunyanColors.primary50 : BunyanColors.cardBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected
                  ? BunyanColors.primary800
                  : const Color(0xFFD6D2CA),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: tileKey,
              borderRadius: BorderRadius.circular(6),
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? BunyanColors.primary800
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? BunyanColors.primary800
                            : const Color(0xFFB7B2A8),
                        width: 1.8,
                      ),
                    ),
                    child: isSelected
                        ? const Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: SizedBox(width: 7, height: 7),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 15.2,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                                color: isSelected
                                    ? BunyanColors.primary900
                                    : BunyanColors.inkPrimary,
                              ),
                            ),
                          ),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? BunyanColors.primary100
                                  : BunyanColors.subtleBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              icon,
                              size: 18,
                              color: isSelected
                                  ? BunyanColors.primary800
                                  : BunyanColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 12.8,
                          height: 1.48,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
        ),
      ),
    );
  }
}
