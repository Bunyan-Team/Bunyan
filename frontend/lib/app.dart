import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'domain/models/directory_pro_profile.dart';
import 'ui/core/layout/adaptive_shell.dart';
import 'ui/core/theme/bunyan_colors.dart';
import 'ui/core/theme/bunyan_spacing.dart';
import 'ui/core/theme/bunyan_theme.dart';
import 'ui/features/auth/view_models/auth_session_controller.dart';
import 'ui/features/auth/views/auth_gateway_screen.dart';
import 'ui/features/auth/views/email_auth_screen.dart';
import 'ui/features/auth/views/usage_selection_screen.dart';
import 'ui/features/owner_home/view_models/owner_home_view_model.dart';
import 'ui/features/owner_home/views/owner_home_screen.dart';
import 'ui/features/pro_directory/view_models/pro_directory_view_model.dart';
import 'ui/features/pro_directory/views/pro_directory_screen.dart';
import 'ui/features/pro_directory/views/public_pro_profile_screen.dart';
import 'ui/features/pro_setup/views/my_business_tab_screen.dart';
import 'ui/features/pro_setup/views/pro_profile_setup_screen.dart';

class BunyanApp extends StatefulWidget {
  const BunyanApp({
    this.sessionController,
    super.key,
  });

  final AuthSessionController? sessionController;

  @override
  State<BunyanApp> createState() => _BunyanAppState();
}

class _BunyanAppState extends State<BunyanApp> {
  static const String _proProfileRouteName = 'public_pro_profile';

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final OwnerHomeViewModel _ownerHomeViewModel = OwnerHomeViewModel();
  final ProDirectoryViewModel _directoryViewModel = ProDirectoryViewModel();
  late final AuthSessionController _session;
  late final bool _ownsSession;
  BunyanTab _selectedTab = BunyanTab.explore;
  bool _isShowingDirectoryInExplore = false;

  @override
  void initState() {
    super.initState();
    _ownsSession = widget.sessionController == null;
    _session = widget.sessionController ?? AuthSessionController();
  }

  @override
  void dispose() {
    _ownerHomeViewModel.dispose();
    _directoryViewModel.dispose();
    if (_ownsSession) {
      _session.dispose();
    }
    super.dispose();
  }

  void _showAuthenticatedFeedback(String message) {
    final ctx = _navigatorKey.currentContext;
    if (ctx == null) return;
    ScaffoldMessenger.of(ctx)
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

  void _popAuthFlowAndRestoreDestination({
    required BuildContext authFlowContext,
    required PendingAuthIntent? resolvedIntent,
    required bool returnToProProfile,
  }) {
    if (returnToProProfile) {
      Navigator.of(authFlowContext).popUntil(
        (route) =>
            route.settings.name == _proProfileRouteName || route.isFirst,
      );
    } else {
      Navigator.of(authFlowContext).popUntil((route) => route.isFirst);
    }

    if (!mounted || resolvedIntent == null) return;
    if (!returnToProProfile && resolvedIntent.targetTab != null) {
      setState(() => _selectedTab = resolvedIntent.targetTab!);
    }
    if (resolvedIntent.targetProId != null) {
      _showAuthenticatedFeedback(
        'تم تسجيل الدخول — يمكنك الآن متابعة ${resolvedIntent.actionLabel}',
      );
    }
  }

  /// فتح شاشة إعداد الملف المهني (الشاشة 05) بملء الشاشة الكاملة بدون أي شريط تنقل سفلي،
  /// ثم الانتقال إلى تبويب «أعمالي» عند الحفظ أو الإرسال للمراجعة.
  void _pushProSetupScreen(BuildContext parentContext) {
    Navigator.of(parentContext).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (setupContext) => ProProfileSetupScreen(
          session: _session,
          onSavedOrSubmitted: () {
            Navigator.of(setupContext).popUntil((route) => route.isFirst);
            if (mounted) {
              setState(() => _selectedTab = BunyanTab.myBusiness);
            }
          },
        ),
      ),
    );
  }

  /// فتح بوابة الدخول كشاشة مستقلة كاملة (Full-Screen Route) بدون أي شريط تنقل سفلي نهائياً،
  /// مع حفظ وجهة الزائر (سواء تبويب أو ملف مهني بعينه) ليعود إليها بعد إتمام الدخول.
  void _pushFullScreenAuthGateway(
    PendingAuthIntent intent, {
    bool returnToProProfile = false,
  }) {
    _session.savePendingIntent(intent);
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (gatewayContext) => AuthGatewayScreen(
          session: _session,
          onGoogleAccountSelected: (googleEmail, googleName) {
            Navigator.of(gatewayContext).push(
              MaterialPageRoute<void>(
                builder: (usageContext) => UsageSelectionScreen(
                  session: _session,
                  email: googleEmail,
                  initialFullName: googleName,
                  onCompletedForSeeker: (resolvedIntent) {
                    _popAuthFlowAndRestoreDestination(
                      authFlowContext: usageContext,
                      resolvedIntent: resolvedIntent,
                      returnToProProfile: returnToProProfile,
                    );
                  },
                  onCompletedForProvider: () {
                    _pushProSetupScreen(usageContext);
                  },
                ),
              ),
            );
          },
          onContinueWithEmail: () {
            Navigator.of(gatewayContext).push(
              MaterialPageRoute<void>(
                builder: (emailContext) => EmailAuthScreen(
                  session: _session,
                  onSignInSuccess: (resolvedIntent) {
                    _popAuthFlowAndRestoreDestination(
                      authFlowContext: emailContext,
                      resolvedIntent: resolvedIntent,
                      returnToProProfile: returnToProProfile,
                    );
                  },
                  onSignUpSuccess: (newEmail) {
                    Navigator.of(emailContext).push(
                      MaterialPageRoute<void>(
                        builder: (usageContext) => UsageSelectionScreen(
                          session: _session,
                          email: newEmail,
                          onCompletedForSeeker: (resolvedIntent) {
                            _popAuthFlowAndRestoreDestination(
                              authFlowContext: usageContext,
                              resolvedIntent: resolvedIntent,
                              returnToProProfile: returnToProProfile,
                            );
                          },
                          onCompletedForProvider: () {
                            _pushProSetupScreen(usageContext);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// فتح الشاشة (07): ملف المهني العام الكامل، مع الحفاظ التام على فلاتر الدليل وموضع التمرير عند الرجوع،
  /// والعودة المباشرة للملف نفسه بعد تسجيل الدخول إذا بدأ الزائر إجراءً من داخله (سيناريو الصفحة 14).
  void _openPublicProProfile(DirectoryProProfile pro) {
    final activeFilter = _directoryViewModel.filter;
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: _proProfileRouteName),
        builder: (profileContext) => PublicProProfileScreen(
          profile: pro,
          highlightedWorkType: activeFilter.workType,
          highlightedGovernorateId: activeFilter.governorateId,
          highlightedDirectorateId: activeFilter.directorateId,
          onContactPro: () {
            if (!_session.isAuthenticated) {
              _pushFullScreenAuthGateway(
                PendingAuthIntent(
                  actionLabel: 'مراسلة وطلب خدمة من ${pro.name}',
                  workType: activeFilter.workType,
                  targetProId: pro.id,
                  targetTab: BunyanTab.explore,
                ),
                returnToProProfile: true,
              );
              return;
            }
            _showAuthenticatedFeedback(
              'فتح نافذة التواصل وطلب الخدمة الموحدة مع «${pro.name}» (الشاشة 08 التالية)',
            );
          },
        ),
      ),
    );
  }

  String _tabLabel(BunyanTab tab) => switch (tab) {
        BunyanTab.explore => 'استكشف',
        BunyanTab.myProjects => 'مشاريعي',
        BunyanTab.myBusiness => 'أعمالي',
        BunyanTab.messages => 'الرسائل',
        BunyanTab.account => 'حسابي',
      };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'بُنيان للإنشاء والتعمير',
      debugShowCheckedModeBanner: false,
      theme: BunyanTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ListenableBuilder(
        listenable: _session,
        builder: (context, _) {
          return PopScope(
            canPop: !(_selectedTab == BunyanTab.explore &&
                _isShowingDirectoryInExplore),
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop &&
                  _selectedTab == BunyanTab.explore &&
                  _isShowingDirectoryInExplore) {
                setState(() => _isShowingDirectoryInExplore = false);
              }
            },
            child: BunyanAdaptiveShell(
              hasProWorkspace: _session.hasProWorkspace,
              selectedTab: _selectedTab,
              unreadMessagesCount: _session.isAuthenticated ? 2 : 0,
              onTabSelected: (tab) {
                if (!_session.isAuthenticated && tab != BunyanTab.explore) {
                  _pushFullScreenAuthGateway(
                    PendingAuthIntent(
                      actionLabel: _tabLabel(tab),
                      targetTab: tab,
                    ),
                  );
                  return;
                }
                if (tab == BunyanTab.explore &&
                    _selectedTab == BunyanTab.explore &&
                    _isShowingDirectoryInExplore) {
                  setState(() => _isShowingDirectoryInExplore = false);
                  return;
                }
                setState(() => _selectedTab = tab);
              },
              body: _buildAuthenticatedOrExploreBody(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAuthenticatedOrExploreBody() {
    return switch (_selectedTab) {
      BunyanTab.explore => _isShowingDirectoryInExplore
          ? ProDirectoryScreen(
              viewModel: _directoryViewModel,
              onBackToExplore: () {
                setState(() => _isShowingDirectoryInExplore = false);
              },
              onOpenProProfile: _openPublicProProfile,
              onContactPro: (pro) {
                if (!_session.isAuthenticated) {
                  _pushFullScreenAuthGateway(
                    PendingAuthIntent(
                      actionLabel: 'مراسلة ${pro.name}',
                      targetProId: pro.id,
                      targetTab: BunyanTab.explore,
                    ),
                  );
                  return;
                }
                _showAuthenticatedFeedback('فتح محادثة مع ${pro.name}');
              },
              onStartServiceRequest: ({
                categoryId,
                workType,
                governorateId,
                directorateId,
              }) {
                if (!_session.isAuthenticated) {
                  _pushFullScreenAuthGateway(
                    PendingAuthIntent(
                      actionLabel: workType != null
                          ? 'طلب خدمة ($workType)'
                          : 'إرسال طلب خدمة',
                      workType: workType,
                      targetTab: BunyanTab.explore,
                    ),
                  );
                  return;
                }
                _showAuthenticatedFeedback(
                  workType != null
                      ? 'فتح نموذج طلب الخدمة: $workType'
                      : 'فتح نموذج طلب الخدمة',
                );
              },
            )
          : OwnerHomeScreen(
              viewModel: _ownerHomeViewModel,
              onOpenDirectory: () {
                _directoryViewModel.enterDirectory(
                  preserveExistingIfNonePassed: true,
                );
                setState(() => _isShowingDirectoryInExplore = true);
              },
              onCategorySelected: (category) {
                _directoryViewModel.enterDirectory(categoryId: category.id);
                setState(() => _isShowingDirectoryInExplore = true);
              },
              onRequestService: (workType) {
                if (!_session.isAuthenticated) {
                  _pushFullScreenAuthGateway(
                    PendingAuthIntent(
                      actionLabel: workType != null
                          ? 'طلب خدمة ($workType)'
                          : 'إرسال طلب خدمة',
                      workType: workType,
                    ),
                  );
                  return;
                }
                _showAuthenticatedFeedback(
                  workType != null
                      ? 'فتح نموذج طلب الخدمة: $workType'
                      : 'فتح نموذج طلب الخدمة',
                );
              },
            ),
      BunyanTab.myProjects => const _UpcomingSectionState(
          icon: Icons.assignment_outlined,
          title: 'مشاريعي وطلباتي',
          subtitle: 'تُعرض هنا مشاريعك وطلبات الخدمة وعروض المهنيين.',
        ),
      BunyanTab.myBusiness => MyBusinessTabScreen(session: _session),
      BunyanTab.messages => const _UpcomingSectionState(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'الرسائل',
          subtitle: 'محادثات الطلبات والمشاريع المرتبطة بسياقها.',
        ),
      BunyanTab.account => _AccountOverviewBody(
          session: _session,
          onOpenProSetup: () {
            final navState = _navigatorKey.currentState;
            if (navState == null) return;
            _session.startProProfile();
            navState.push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (setupContext) => ProProfileSetupScreen(
                  session: _session,
                  onSavedOrSubmitted: () {
                    Navigator.of(setupContext)
                        .popUntil((route) => route.isFirst);
                    if (mounted) {
                      setState(() => _selectedTab = BunyanTab.myBusiness);
                    }
                  },
                ),
              ),
            );
          },
          onSignedOut: () {
            _session.signOut();
            setState(() {
              _selectedTab = BunyanTab.explore;
              _isShowingDirectoryInExplore = false;
            });
          },
        ),
    };
  }
}

/// تبويب «حسابي» للمستخدم المسجّل وفق الإصدار 03 (الصفحة 7).
class _AccountOverviewBody extends StatelessWidget {
  const _AccountOverviewBody({
    required this.session,
    required this.onOpenProSetup,
    required this.onSignedOut,
  });

  final AuthSessionController session;
  final VoidCallback onOpenProSetup;
  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    final fullName = (session.userFullName?.isNotEmpty ?? false)
        ? session.userFullName!
        : 'مستخدم بُنيان';
    final email = session.userEmail ?? '';
    final hasPro = session.hasProWorkspace;

    return ColoredBox(
      color: BunyanColors.scaffoldBg,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(BunyanSpacing.md),
              children: [
                Text(
                  'حسابي',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: BunyanColors.primary800,
                          child: Text(
                            fullName.characters.first,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fullName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (email.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  textDirection: TextDirection.ltr,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: BunyanColors.primary50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.architecture_rounded,
                        color: BunyanColors.primary800,
                      ),
                    ),
                    title: Text(
                      hasPro
                          ? 'متابعة إعداد الملف المهني'
                          : 'إضافة ملف مهني وتقديم خدمات',
                      style: const TextStyle(
                        fontSize: 14.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      hasPro
                          ? 'تحديث بيانات نشاطك، نطاق الخدمة، أو وثائق التوثيق.'
                          : 'استخدم حسابك نفسه لإبراز أعمالك واستقبال طلبات العملاء.',
                      style: const TextStyle(fontSize: 12.2),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: BunyanColors.inkMuted,
                    ),
                    onTap: onOpenProSetup,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onSignedOut,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('تسجيل الخروج'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpcomingSectionState extends StatelessWidget {
  const _UpcomingSectionState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: BunyanColors.scaffoldBg,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    color: BunyanColors.primary50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 28, color: BunyanColors.primary800),
                ),
                const SizedBox(height: 14),
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
