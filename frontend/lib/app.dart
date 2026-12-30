import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/repositories/pro_directory_repository.dart';
import 'data/repositories/service_requests_repository.dart';
import 'domain/models/directory_pro_profile.dart';
import 'domain/models/service_request.dart';
import 'ui/core/layout/adaptive_shell.dart';
import 'ui/core/motion/bunyan_motion.dart';
import 'ui/core/theme/bunyan_colors.dart';
import 'ui/core/theme/bunyan_theme.dart';
import 'ui/features/account/views/account_screen.dart';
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
import 'ui/features/requests/views/active_project_workspace_screen.dart';
import 'ui/features/requests/views/contact_pro_screen.dart';
import 'ui/features/requests/views/houzz_messages_and_projects_tabs.dart';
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

  DirectoryProProfile? get _activeVerifiedPro =>
      _session.resolveActiveProProfile(_directoryRepo);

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
        builder: (profileContext) => ListenableBuilder(
          listenable: _requestsRepo,
          builder: (_, _) => PublicProProfileScreen(
            profile: _requestsRepo.enrichProProfileWithContractStats(pro),
            highlightedWorkType: activeFilter.workType,
            highlightedGovernorateId: activeFilter.governorateId,
            highlightedDirectorateId: activeFilter.directorateId,
            onContactPro: () => _handleContactPro(
              pro,
              returnToProProfile: true,
            ),
          ),
        ),
      ),
    );
  }

  void _openProjectWorkspace(ServiceRequest req) {
    final asPro = _activeVerifiedPro != null &&
        req.acceptedOffer?.proId == _activeVerifiedPro!.id &&
        req.ownerEmail != (_session.userEmail ?? '').trim().toLowerCase();
    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => ActiveProjectWorkspaceScreen(
          requestId: req.id,
          requestsRepository: _requestsRepo,
          asPro: asPro,
          viewerEmail: _session.userEmail ?? '',
          viewerName: asPro
              ? (_activeVerifiedPro?.name ?? req.acceptedOffer?.proName ?? '')
              : (_session.userFullName ?? req.ownerName),
          onOpenChat: () {
            Navigator.of(ctx).pop();
            _openRequestThread(req);
          },
        ),
      ),
    );
  }

  void _openRequestThread(
    ServiceRequest req, {
    String? initialProThreadId,
  }) {
    _navigatorKey.currentState?.push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => RequestDetailsThreadScreen(
          requestId: req.id,
          requestsRepository: _requestsRepo,
          session: _session,
          activeProProfile: _activeVerifiedPro,
          initialProThreadId: initialProThreadId,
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
      BunyanTab.myProjects => HouzzOwnerProjectsTab(
          session: _session,
          requestsRepository: _requestsRepo,
          onRequestServiceTap: () => _openServiceSelectionScreen(),
          onOpenRequest: _openRequestThread,
          onOpenWorkspace: _openProjectWorkspace,
        ),
      BunyanTab.myBusiness => MyBusinessTabScreen(
          session: _session,
          requestsRepository: _requestsRepo,
        ),
      BunyanTab.messages => HouzzGlobalMessagesTab(
          session: _session,
          requestsRepository: _requestsRepo,
          activeProProfile: _activeVerifiedPro,
          onOpenThread: (req, {initialProThreadId}) => _openRequestThread(
            req,
            initialProThreadId: initialProThreadId,
          ),
          onNewRequestTap: () => _openServiceSelectionScreen(),
        ),
      BunyanTab.account => AccountScreen(
          session: _session,
          requestsRepository: _requestsRepo,
          activeProProfile: _activeVerifiedPro,
          unreadMessagesCount: _requestsRepo.unreadCountForUser(
            userEmail: _session.userEmail,
            activePro: _activeVerifiedPro,
          ),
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
          onRequestService: () => _openServiceSelectionScreen(),
          onOpenMyProjects: () =>
              setState(() => _selectedTab = BunyanTab.myProjects),
          onOpenMessages: () =>
              setState(() => _selectedTab = BunyanTab.messages),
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

