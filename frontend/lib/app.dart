import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/repositories/pro_directory_repository.dart';
import 'data/repositories/service_requests_repository.dart';
import 'domain/models/directory_pro_profile.dart';
import 'domain/models/service_request.dart';
import 'ui/core/layout/adaptive_shell.dart';
import 'ui/core/motion/bunyan_motion.dart';
import 'ui/core/theme/bunyan_colors.dart';
import 'ui/core/theme/bunyan_spacing.dart';
import 'ui/core/theme/bunyan_theme.dart';
import 'ui/core/theme/bunyan_typography.dart';
import 'ui/core/widgets/bunyan_status_badge.dart';
import 'ui/features/auth/view_models/auth_session_controller.dart';
import 'ui/features/auth/views/auth_gateway_screen.dart';
import 'ui/features/auth/views/email_auth_screen.dart';
import 'ui/features/auth/views/usage_selection_screen.dart';
import 'ui/features/owner_home/view_models/owner_home_view_model.dart';
import 'ui/features/owner_home/views/global_search_screen.dart';
import 'ui/features/owner_home/views/owner_home_screen.dart';
import 'ui/features/pro_directory/view_models/pro_directory_view_model.dart';
import 'ui/features/pro_directory/views/pro_directory_screen.dart';
import 'ui/features/pro_directory/views/public_pro_profile_screen.dart';
import 'ui/features/pro_setup/views/my_business_tab_screen.dart';
import 'ui/features/pro_setup/views/pro_profile_setup_screen.dart';
import 'ui/features/requests/views/contact_pro_screen.dart';
import 'ui/features/requests/views/request_details_thread_screen.dart';
import 'ui/features/requests/views/service_request_screen.dart';
import 'ui/features/requests/views/service_selection_screen.dart';

class BunyanApp extends StatefulWidget {
  const BunyanApp({
    this.sessionController,
    this.requestsRepository,
    super.key,
  });

  final AuthSessionController? sessionController;
  final ServiceRequestsRepository? requestsRepository;

  @override
  State<BunyanApp> createState() => _BunyanAppState();
}

class _BunyanAppState extends State<BunyanApp> {
  static const String _proProfileRouteName = 'public_pro_profile';

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final OwnerHomeViewModel _ownerHomeViewModel = OwnerHomeViewModel();
  final ProDirectoryViewModel _directoryViewModel = ProDirectoryViewModel();
  final ProDirectoryRepository _directoryRepo = const ProDirectoryRepository();
  late final AuthSessionController _session;
  late final bool _ownsSession;
  late final ServiceRequestsRepository _requestsRepo;
  late final bool _ownsRequestsRepo;

  BunyanTab _selectedTab = BunyanTab.explore;
  bool _isShowingDirectoryInExplore = false;
  bool _precachedAssets = false;

  @override
  void initState() {
    super.initState();
    _ownsSession = widget.sessionController == null;
    _session = widget.sessionController ?? AuthSessionController();
    _ownsRequestsRepo = widget.requestsRepository == null;
    _requestsRepo = widget.requestsRepository ?? ServiceRequestsRepository();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precachedAssets) return;
    _precachedAssets = true;
    for (final cat in _ownerHomeViewModel.categories) {
      precacheImage(
        ResizeImage(AssetImage(cat.imageAsset), width: 380),
        context,
      );
    }
  }

  @override
  void dispose() {
    _ownerHomeViewModel.dispose();
    _directoryViewModel.dispose();
    if (_ownsSession) {
      _session.dispose();
    }
    if (_ownsRequestsRepo) {
      _requestsRepo.dispose();
    }
    super.dispose();
  }

  DirectoryProProfile? _findProById(String? proId) {
    if (proId == null) return null;
    for (final p in _directoryRepo.getAllProfiles()) {
      if (p.id == proId) return p;
    }
    return null;
  }

  DirectoryProProfile? get _activeVerifiedPro {
    if (_session.proProfileState != ProProfileState.verified) return null;
    final linked = _findProById(_session.linkedDirectoryProId);
    if (linked != null) return linked;
    final draft = _session.proDraft;
    if (draft.categoryId == null) return null;
    return DirectoryProProfile(
      id: 'pro_custom_${_session.userEmail ?? 'user'}',
      name: draft.businessName.isNotEmpty
          ? draft.businessName
          : (_session.userFullName ?? 'مهني بُنيان'),
      categoryId: draft.categoryId!,
      categoryTitle: draft.categoryTitle ?? '',
      servicesProvided: draft.selectedServices.toList(),
      headquarters: 'أمانة العاصمة',
      coverages: draft.coverages,
      portfolioAssets: const [],
      yearsExperience: 5,
      completedProjectsCount: 0,
      bio: '',
      isVerified: true,
    );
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

  /// فتح شاشة البحث الشامل («ابحث في بُنيان») ثم الانتقال إلى شاشة الدليل والفلترة عند أي اختيار.
  void _openGlobalSearchScreen() {
    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideUpModal,
        builder: (searchCtx) => GlobalSearchScreen(
          initialQuery: _directoryViewModel.filter.searchQuery,
          onSearchQuerySelected: (query) {
            Navigator.of(searchCtx).pop();
            if (!mounted) return;
            _directoryViewModel.enterDirectoryWithSearch(query: query);
            setState(() => _isShowingDirectoryInExplore = true);
          },
          onCategorySelected: (cat) {
            Navigator.of(searchCtx).pop();
            if (!mounted) return;
            _directoryViewModel.enterDirectory(categoryId: cat.id);
            setState(() => _isShowingDirectoryInExplore = true);
          },
          onWorkTypeSelected: (catId, workType) {
            Navigator.of(searchCtx).pop();
            if (!mounted) return;
            _directoryViewModel.enterDirectoryWithSearch(
              categoryId: catId,
              workType: workType,
            );
            setState(() => _isShowingDirectoryInExplore = true);
          },
          onProSelectedForDirectory: (pro) {
            Navigator.of(searchCtx).pop();
            if (!mounted) return;
            _directoryViewModel.enterDirectoryWithSearch(
              query: pro.name,
              categoryId: pro.categoryId,
            );
            setState(() => _isShowingDirectoryInExplore = true);
          },
        ),
      ),
    );
  }

  /// فتح شاشة اختيار الفئة والخدمة أولاً عند بدء طلب خدمة دون فئة أو نوع عمل محدد، ثم الانتقال للمعالج المتسلسل.
  void _openServiceSelectionScreen({
    String? initialCategoryId,
    String? initialGovernorateId,
    String? initialDirectorateId,
  }) {
    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideUpModal,
        builder: (selectCtx) => ServiceSelectionScreen(
          initialCategoryId: initialCategoryId,
          onCategorySelected: (catId) {
            _openServiceRequestScreen(
              categoryId: catId,
              governorateId: initialGovernorateId,
              directorateId: initialDirectorateId,
            );
          },
          onServiceSelected: (catId, workType) {
            _openServiceRequestScreen(
              categoryId: catId,
              workType: workType,
              governorateId: initialGovernorateId,
              directorateId: initialDirectorateId,
            );
          },
        ),
      ),
    );
  }

  /// فتح الشاشة (08): معالج الخطوات المتسلسل (1 من 5 ← 5 من 5، أو يبدأ بسؤال الخدمة عند الدخول بفئة فقط)
  /// ثم عرض الترشيحات والانتقال إلى «مشاريعي».
  void _openServiceRequestScreen({
    DirectoryProProfile? directPro,
    String? categoryId,
    String? workType,
    String? governorateId,
    String? directorateId,
  }) {
    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideUpModal,
        builder: (requestCtx) => ServiceRequestScreen(
          session: _session,
          requestsRepository: _requestsRepo,
          directPro: directPro,
          initialCategoryId: categoryId,
          initialWorkType: workType,
          initialGovernorateId: governorateId,
          initialDirectorateId: directorateId,
          onContactRecommendedPro: (pro, req) => _handleContactPro(
            pro,
            overrideWorkType: req.workType,
            overrideGovernorateId: req.governorateId,
            overrideDirectorateId: req.directorateId,
            initialMessage: req.description,
          ),
          onRequestSubmitted: (created) {
            Navigator.of(requestCtx).popUntil((route) => route.isFirst);
            if (!mounted) return;
            setState(() => _selectedTab = BunyanTab.myProjects);
            _showAuthenticatedFeedback(
              created.visibility == ServiceRequestVisibility.direct
                  ? 'تم إرسال طلبك إلى «${created.targetProName}» وحُفظ في مشاريعي'
                  : 'تم إرسال طلبك للمهنيين المناسبين وحُفظ في مشاريعي',
            );
          },
        ),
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

    if (resolvedIntent.openRequestComposer) {
      final targetPro = _findProById(resolvedIntent.targetProId);
      if (targetPro != null) {
        _handleContactPro(targetPro);
      } else {
        _openServiceRequestScreen(
          categoryId: resolvedIntent.categoryId,
          workType: resolvedIntent.workType,
          governorateId: resolvedIntent.governorateId,
          directorateId: resolvedIntent.directorateId,
        );
      }
      return;
    }

    if (resolvedIntent.targetProId != null) {
      _showAuthenticatedFeedback(
        'تم تسجيل الدخول — يمكنك الآن متابعة ${resolvedIntent.actionLabel}',
      );
    }
  }

  void _pushProSetupScreen(BuildContext parentContext) {
    Navigator.of(parentContext).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideUpModal,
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

  /// فتح بوابة الدخول كشاشة كاملة، مع تخطي «اختيار الاستخدام» تلقائياً عند عودة حساب مسجّل مسبقاً.
  void _pushFullScreenAuthGateway(
    PendingAuthIntent intent, {
    bool returnToProProfile = false,
  }) {
    _session.savePendingIntent(intent);
    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideUpModal,
        builder: (gatewayContext) => AuthGatewayScreen(
          session: _session,
          onGoogleAccountSelected: (googleEmail, googleName) {
            if (_session.hasRegisteredAccount(googleEmail)) {
              final resolved = _session.completeSignIn(
                email: googleEmail,
                fullName: googleName,
              );
              _popAuthFlowAndRestoreDestination(
                authFlowContext: gatewayContext,
                resolvedIntent: resolved,
                returnToProProfile: returnToProProfile,
              );
              return;
            }
            Navigator.of(gatewayContext).push(
              BunyanPageRoute<void>(
                style: BunyanTransitionStyle.slideDirectional,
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
              BunyanPageRoute<void>(
                style: BunyanTransitionStyle.slideDirectional,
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
                      BunyanPageRoute<void>(
                        style: BunyanTransitionStyle.slideDirectional,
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

  /// زر «راسل المهني» يفتح شاشة المراسلة المباشرة (Contact Pro) مباشرةً
  /// مع تعبئة البريد ورقم الهاتف تلقائياً متى كان المستخدم مسجّلاً، وتوريث سياق الطلب عند وجوده.
  void _handleContactPro(
    DirectoryProProfile pro, {
    bool returnToProProfile = false,
    String? overrideWorkType,
    String? overrideGovernorateId,
    String? overrideDirectorateId,
    String? initialMessage,
  }) {
    final activeFilter = _directoryViewModel.filter;
    final workType = overrideWorkType ??
        activeFilter.workType ??
        (pro.servicesProvided.isNotEmpty ? pro.servicesProvided.first : null);

    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideUpModal,
        builder: (contactCtx) => ContactProScreen(
          pro: pro,
          session: _session,
          requestsRepository: _requestsRepo,
          initialWorkType: workType,
          initialGovernorateId:
              overrideGovernorateId ?? activeFilter.governorateId,
          initialDirectorateId:
              overrideDirectorateId ?? activeFilter.directorateId,
          initialMessage: initialMessage,
          onMessageSent: (_) {
            Navigator.of(contactCtx).pop();
            if (!mounted) return;
            _showAuthenticatedFeedback(
              'تم إرسال رسالتك إلى «${pro.name}» وحُفظت في مشاريعي والرسائل',
            );
          },
        ),
      ),
    );
  }

  void _handleStartPublishedRequest({
    String? categoryId,
    String? workType,
    String? governorateId,
    String? directorateId,
  }) {
    final hasWork = workType != null && workType.trim().isNotEmpty;
    final hasCategory = categoryId != null && categoryId.trim().isNotEmpty;
    if (!hasWork && !hasCategory) {
      _openServiceSelectionScreen(
        initialCategoryId: categoryId,
        initialGovernorateId: governorateId,
        initialDirectorateId: directorateId,
      );
      return;
    }

    _openServiceRequestScreen(
      categoryId: categoryId,
      workType: hasWork ? workType : null,
      governorateId: governorateId,
      directorateId: directorateId,
    );
  }

  /// فتح الشاشة (07): ملف المهني العام الكامل، مع فتح نموذج الطلب مباشرة بعد دخول الزائر.
  void _openPublicProProfile(DirectoryProProfile pro) {
    final activeFilter = _directoryViewModel.filter;
    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        settings: const RouteSettings(name: _proProfileRouteName),
        builder: (profileContext) => PublicProProfileScreen(
          profile: pro,
          highlightedWorkType: activeFilter.workType,
          highlightedGovernorateId: activeFilter.governorateId,
          highlightedDirectorateId: activeFilter.directorateId,
          onContactPro: () => _handleContactPro(
            pro,
            returnToProProfile: true,
          ),
        ),
      ),
    );
  }

  void _openRequestThread(ServiceRequest req) {
    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => RequestDetailsThreadScreen(
          requestId: req.id,
          requestsRepository: _requestsRepo,
          session: _session,
          activeProProfile: _activeVerifiedPro,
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
      scrollBehavior: const BunyanScrollBehavior(),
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
        listenable: Listenable.merge([_session, _requestsRepo]),
        builder: (context, _) {
          final unreadCount = _session.isAuthenticated
              ? _requestsRepo.unreadCountForUser(
                  userEmail: _session.userEmail,
                  activePro: _activeVerifiedPro,
                )
              : 0;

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
              unreadMessagesCount: unreadCount,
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
              body: PageTransitionSwitcher(
                duration: const Duration(milliseconds: 240),
                transitionBuilder:
                    (child, primaryAnimation, secondaryAnimation) {
                  return FadeThroughTransition(
                    animation: primaryAnimation,
                    secondaryAnimation: secondaryAnimation,
                    fillColor: BunyanColors.scaffoldBg,
                    child: child,
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey<BunyanTab>(_selectedTab),
                  child: _buildAuthenticatedOrExploreBody(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAuthenticatedOrExploreBody() {
    return switch (_selectedTab) {
      BunyanTab.explore => PageTransitionSwitcher(
          duration: BunyanMotion.medium,
          reverse: !_isShowingDirectoryInExplore,
          transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
            return SharedAxisTransition(
              animation: primaryAnimation,
              secondaryAnimation: secondaryAnimation,
              transitionType: SharedAxisTransitionType.horizontal,
              fillColor: BunyanColors.scaffoldBg,
              child: child,
            );
          },
          child: KeyedSubtree(
            key: ValueKey<bool>(_isShowingDirectoryInExplore),
            child: _isShowingDirectoryInExplore
                ? ProDirectoryScreen(
                    viewModel: _directoryViewModel,
                    onBackToExplore: () {
                      setState(() => _isShowingDirectoryInExplore = false);
                    },
                    onOpenProProfile: _openPublicProProfile,
                    onContactPro: (pro) => _handleContactPro(pro),
                    onStartServiceRequest: ({
                      categoryId,
                      workType,
                      governorateId,
                      directorateId,
                    }) =>
                        _handleStartPublishedRequest(
                      categoryId: categoryId,
                      workType: workType,
                      governorateId: governorateId,
                      directorateId: directorateId,
                    ),
                  )
                : OwnerHomeScreen(
                    viewModel: _ownerHomeViewModel,
                    onOpenDirectory: _openGlobalSearchScreen,
                    onCategorySelected: (category) {
                      _directoryViewModel.enterDirectory(
                        categoryId: category.id,
                      );
                      setState(() => _isShowingDirectoryInExplore = true);
                    },
                    onRequestService: (workType) =>
                        _handleStartPublishedRequest(workType: workType),
                  ),
          ),
        ),
      BunyanTab.myProjects => _MyProjectsTabBody(
          session: _session,
          requestsRepository: _requestsRepo,
          onRequestServiceTap: () => _openServiceSelectionScreen(),
          onOpenRequest: _openRequestThread,
        ),
      BunyanTab.myBusiness => MyBusinessTabScreen(
          session: _session,
          requestsRepository: _requestsRepo,
        ),
      BunyanTab.messages => _MessagesTabBody(
          session: _session,
          requestsRepository: _requestsRepo,
          activeProProfile: _activeVerifiedPro,
          onOpenRequest: _openRequestThread,
        ),
      BunyanTab.account => _AccountOverviewBody(
          session: _session,
          onOpenProSetup: () {
            final navState = _navigatorKey.currentState;
            if (navState == null) return;
            _session.startProProfile();
            navState.push(
              BunyanPageRoute<void>(
                style: BunyanTransitionStyle.slideUpModal,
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
          onSwitchToVerifiedProDemo: () {
            _session.completeSignIn(email: 'mimar@bunyan.ye');
            setState(() => _selectedTab = BunyanTab.myBusiness);
            _showAuthenticatedFeedback(
              'تم التبديل إلى حساب المهني: مكتب معمار اليمن',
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

/// تبويب «مشاريعي»: يعرض الحالة الفارغة الموصى بها مع زر «اطلب خدمة» أو قائمة الطلبات الحية.
class _MyProjectsTabBody extends StatelessWidget {
  const _MyProjectsTabBody({
    required this.session,
    required this.requestsRepository,
    required this.onRequestServiceTap,
    required this.onOpenRequest,
  });

  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;
  final VoidCallback onRequestServiceTap;
  final ValueChanged<ServiceRequest> onOpenRequest;

  @override
  Widget build(BuildContext context) {
    final myRequests =
        requestsRepository.requestsForOwner(session.userEmail);

    return ColoredBox(
      color: BunyanColors.scaffoldBg,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(BunyanSpacing.md),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'مشاريعي وطلباتي',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (myRequests.isNotEmpty)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        onPressed: onRequestServiceTap,
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text(
                          'اطلب خدمة',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (myRequests.isEmpty)
                  BunyanEntranceItem(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                color: BunyanColors.primary50,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.assignment_outlined,
                                size: 28,
                                color: BunyanColors.primary800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'ستجد هنا طلباتك بعد إرسالها',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: BunyanColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'ابدأ بإرسال طلب مباشر لمهني اخترته أو أرسل طلباً لتصلك عروض المهنيين المناسبين.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.8,
                                height: 1.45,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              key: const ValueKey<String>(
                                'empty_projects_request_btn',
                              ),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(180, 44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              onPressed: onRequestServiceTap,
                              icon:
                                  const Icon(Icons.add_task_rounded, size: 18),
                              label: const Text('اطلب خدمة'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < myRequests.length; i++) ...[
                    BunyanEntranceItem(
                      index: i,
                      child: _OwnerRequestCard(
                        request: myRequests[i],
                        onTap: () => onOpenRequest(myRequests[i]),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OwnerRequestCard extends StatelessWidget {
  const _OwnerRequestCard({
    required this.request,
    required this.onTap,
  });

  final ServiceRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isReplied = request.status == ServiceRequestStatus.replied;
    final hasUnreadReply =
        request.messages.any((m) => m.isFromPro && !m.isReadByOwner);

    return Card(
      child: InkWell(
        key: ValueKey<String>('owner_request_card_${request.id}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.workType,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  BunyanStatusBadge(
                    label: request.statusLabel,
                    type: isReplied
                        ? BunyanBadgeType.verified
                        : BunyanBadgeType.warning,
                    icon: isReplied
                        ? Icons.mark_chat_read_outlined
                        : Icons.schedule_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                request.targetProName != null
                    ? 'إلى: ${request.targetProName}'
                    : 'طلب منشور للمهنيين المناسبين',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: BunyanColors.primary800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${request.projectTitle} • ${request.locationLabel}',
                style: const TextStyle(
                  fontSize: 12.2,
                  color: BunyanColors.inkMuted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    hasUnreadReply
                        ? 'رسالة جديدة من المهني'
                        : '${request.messages.length} رسالة في المحادثة',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          hasUnreadReply ? FontWeight.w700 : FontWeight.w500,
                      color: hasUnreadReply
                          ? BunyanColors.accent700
                          : BunyanColors.inkMuted,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'فتح الطلب والمحادثة',
                        style: TextStyle(
                          fontSize: 12.4,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.primary800,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: BunyanColors.primary800,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// تبويب «الرسائل»: يعرض المحادثات الفعلية المرتبطة بالطلبات بدون عدّادات وهمية.
class _MessagesTabBody extends StatelessWidget {
  const _MessagesTabBody({
    required this.session,
    required this.requestsRepository,
    required this.activeProProfile,
    required this.onOpenRequest,
  });

  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;
  final DirectoryProProfile? activeProProfile;
  final ValueChanged<ServiceRequest> onOpenRequest;

  @override
  Widget build(BuildContext context) {
    final ownerReqs = requestsRepository.requestsForOwner(session.userEmail);
    final proReqs = requestsRepository.incomingRequestsForPro(activeProProfile);

    final seenIds = <String>{};
    final combined = <ServiceRequest>[];
    for (final r in [...proReqs, ...ownerReqs]) {
      if (seenIds.add(r.id)) {
        combined.add(r);
      }
    }

    return ColoredBox(
      color: BunyanColors.scaffoldBg,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(BunyanSpacing.md),
              children: [
                Text(
                  'الرسائل',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 14),
                if (combined.isEmpty)
                  BunyanEntranceItem(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                color: BunyanColors.primary50,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 28,
                                color: BunyanColors.primary800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'لا توجد رسائل بعد',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: BunyanColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'عند مراسلة مهني أو استقبال رد على طلبك، ستفتح المحادثة المرتبطة بالطلب هنا.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.8,
                                height: 1.45,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < combined.length; i++) ...[
                    BunyanEntranceItem(
                      index: i,
                      child: _MessageThreadTile(
                        request: combined[i],
                        actingAsPro: combined[i].ownerEmail !=
                                session.userEmail?.trim().toLowerCase() &&
                            activeProProfile != null,
                        onTap: () => onOpenRequest(combined[i]),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageThreadTile extends StatelessWidget {
  const _MessageThreadTile({
    required this.request,
    required this.actingAsPro,
    required this.onTap,
  });

  final ServiceRequest request;
  final bool actingAsPro;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lastMsg = request.messages.isNotEmpty ? request.messages.last : null;
    final unread = request.messages.where((m) {
      if (actingAsPro) return !m.isFromPro && !m.isReadByPro;
      return m.isFromPro && !m.isReadByOwner;
    }).length;

    return Card(
      child: ListTile(
        key: ValueKey<String>('message_thread_tile_${request.id}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor:
              unread > 0 ? BunyanColors.accent500 : BunyanColors.primary800,
          child: const Icon(
            Icons.chat_bubble_outline_rounded,
            size: 18,
            color: Colors.white,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                actingAsPro
                    ? request.ownerName
                    : (request.targetProName ?? request.workType),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (unread > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: BunyanColors.accent500,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${request.workType} • ${request.locationLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.8,
                color: BunyanColors.primary800,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (lastMsg != null) ...[
              const SizedBox(height: 2),
              Text(
                lastMsg.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5),
              ),
            ],
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// تبويب «حسابي» للمستخدم المسجّل وفق الإصدار 03 (الصفحة 7).
class _AccountOverviewBody extends StatelessWidget {
  const _AccountOverviewBody({
    required this.session,
    required this.onOpenProSetup,
    required this.onSwitchToVerifiedProDemo,
    required this.onSignedOut,
  });

  final AuthSessionController session;
  final VoidCallback onOpenProSetup;
  final VoidCallback onSwitchToVerifiedProDemo;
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
                BunyanEntranceItem(
                  index: 0,
                  child: Card(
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
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                if (email.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    email,
                                    textDirection: TextDirection.ltr,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                                if (session.userPhone.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      '${session.userCountryCode} ${session.userPhone}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                BunyanEntranceItem(
                  index: 1,
                  child: Card(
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
                          ? 'تحديث بيانات نشاطك، نطاق الخدمة، أو وثائق الاعتماد.'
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
                ),
                if (email.toLowerCase() != 'mimar@bunyan.ye') ...[
                  const SizedBox(height: 10),
                  BunyanEntranceItem(
                    index: 2,
                    child: Card(
                      child: ListTile(
                        key: const ValueKey<String>(
                          'switch_to_mimar_pro_demo_tile',
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        leading: Container(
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
                          ),
                        ),
                        title: const Text(
                          'تجربة حساب المهني (معمار اليمن)',
                          style: TextStyle(
                            fontSize: 13.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: const Text(
                          'انتقل لحساب المهني المعتمد لاستلام طلبات الملاك والرد عليها في تبويب «أعمالي».',
                          style: TextStyle(fontSize: 12),
                        ),
                        onTap: onSwitchToVerifiedProDemo,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const ValueKey<String>('account_sign_out_btn'),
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
