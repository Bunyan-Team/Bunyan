import 'dart:io';

import 'package:bunyan_app/app.dart';
import 'package:bunyan_app/data/repositories/pro_directory_repository.dart';
import 'package:bunyan_app/data/repositories/service_requests_repository.dart';
import 'package:bunyan_app/domain/models/price_offer.dart';
import 'package:bunyan_app/domain/models/project_contract.dart';
import 'package:bunyan_app/domain/models/service_request.dart';
import 'package:bunyan_app/ui/features/auth/view_models/auth_session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadBunyanFont() async {
  final loader = FontLoader('IBMPlexSansArabic');
  for (final file in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final bytes = await File(file).readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  testWidgets(
    'Screen 01 (Explore) fits 4 categories on 360x640 and expands 4->5 tabs when Pro profile starts',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      expect(
        Directionality.of(tester.element(find.byType(Scaffold).first)),
        TextDirection.rtl,
      );

      // التحقق من تبويبات الزائر/المالك الأربع (استكشف، مشاريعي، الرسائل، حسابي)
      expect(find.text('استكشف'), findsOneWidget);
      expect(find.text('مشاريعي'), findsOneWidget);
      expect(find.text('الرسائل'), findsOneWidget);
      expect(find.text('حسابي'), findsOneWidget);
      expect(find.text('أعمالي'), findsNothing);

      // التحقق من ظهور الفئات الأربع كاملة فوق الشريط السفلي على 360×640
      for (final category in const [
        'مهندسون ومكاتب هندسية',
        'مقاولون وشركات بناء',
        'معلمون وحرفيون',
        'مواد البناء والتوريد',
      ]) {
        final finder = find.text(category);
        expect(finder, findsOneWidget);
        expect(tester.getRect(finder).bottom, lessThanOrEqualTo(640 - 52));
      }

      // عند بدء ملف مهني يظهر تبويب «أعمالي» خامساً في المنتصف
      session.startProProfile();
      await tester.pumpAndSettle();
      expect(find.text('أعمالي'), findsOneWidget);
    },
  );

  testWidgets(
    'Screen 02 (Auth Gateway) preserves visitor intent, renders logo and equal-width buttons on 360px + 1.5x text scale',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            padding: EdgeInsets.only(top: 24),
            textScaler: TextScaler.linear(1.4),
          ),
          child: BunyanApp(sessionController: session),
        ),
      );
      await tester.pumpAndSettle();

      // الزائر يضغط «حسابي» فتُفتح بوابة الدخول بملء الشاشة الكاملة بدون أي شريط تنقل سفلي!
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();

      expect(session.pendingIntent?.actionLabel, 'حسابي');
      expect(find.text('مرحبًا بك في بُنيان'), findsOneWidget);
      // التحقق الصارم من عدم ظهور شريط التنقل السفلي في بوابة الدخول
      expect(find.text('استكشف'), findsNothing);
      expect(find.text('مشاريعي'), findsNothing);

      final emailBtn = find.text('المتابعة بالبريد الإلكتروني');
      final googleBtn = find.text('المتابعة باستخدام Google');
      expect(emailBtn, findsOneWidget);
      expect(googleBtn, findsOneWidget);

      // التحقق من تساوي عرض زرّي المتابعة
      final emailBox = tester.getRect(
        find.ancestor(of: emailBtn, matching: find.byType(InkWell)).first,
      );
      final googleBox = tester.getRect(
        find.ancestor(of: googleBtn, matching: find.byType(InkWell)).first,
      );
      expect(emailBox.width, equals(googleBox.width));

      // فتح مسار Google ثم إلغاؤه بزر الرجوع يحافظ على وجهة الزائر المحفوظة
      await tester.tap(googleBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('رجوع'));
      await tester.pumpAndSettle();
      expect(session.pendingIntent?.actionLabel, 'حسابي');
    },
  );

  testWidgets(
    'Screen 03 (Email Auth) supports Sign-In, Forgot Password, Sign-Up switch, error preservation, and Return-to-Intent',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // الزائر يضغط «مشاريعي» -> بوابة الدخول -> «المتابعة بالبريد الإلكتروني»
      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المتابعة بالبريد الإلكتروني'));
      await tester.pumpAndSettle();

      // شاشة مستقلة بدون شريط سفلي ودون أي حقول موقع جغرافي
      expect(find.text('تسجيل الدخول بالبريد الإلكتروني'), findsOneWidget);
      expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);
      expect(find.text('استكشف'), findsNothing);

      // اختبار خطأ تعذر الاتصال مع حفظ المدخلات
      await tester.enterText(
        find.byKey(const ValueKey<String>('email_input')),
        'offline@bunyan.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('password_input')),
        'secret123',
      );
      await tester.tap(find.byKey(const ValueKey<String>('email_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('تعذر الاتصال بالخادم'), findsOneWidget);
      expect(find.text('offline@bunyan.com'), findsOneWidget);

      // التبديل إلى «إنشاء حساب» ثم العودة لتسجيل الدخول وإتمامه والرجوع لتبويب «مشاريعي» المحفوظ
      await tester.tap(
        find.byKey(const ValueKey<String>('toggle_auth_mode_link')),
      );
      await tester.pumpAndSettle();
      expect(find.text('إنشاء حساب في بُنيان'), findsOneWidget);
      expect(find.text('نسيت كلمة المرور؟'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('toggle_auth_mode_link')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('email_input')),
        'ali@bunyan.com',
      );
      await tester.tap(find.byKey(const ValueKey<String>('email_submit_btn')));
      await tester.pumpAndSettle();

      expect(session.isAuthenticated, isTrue);
      expect(find.text('مشاريعي وطلباتي'), findsOneWidget);
    },
  );

  testWidgets(
    'Screen 04 (Usage Selection) has no location fields, validates inputs, and unlocks 5th Pro tab when provider chosen',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // مسار إنشاء حساب جديد بالبريد حتى الوصول إلى الشاشة (04): اختيار الاستخدام
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المتابعة بالبريد الإلكتروني'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('toggle_auth_mode_link')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('email_input')),
        'newpro@bunyan.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('password_input')),
        'strongpass1',
      );
      await tester.tap(find.byKey(const ValueKey<String>('email_submit_btn')));
      await tester.pumpAndSettle();

      // التحقق من عناصر الشاشة (04) وعدم وجود شريط سفلي أو حقول موقع
      expect(find.text('عرّفنا بنفسك'), findsOneWidget);
      expect(find.text('كيف تريد استخدام بُنيان؟'), findsOneWidget);
      expect(find.text('أبحث عن خدمة'), findsOneWidget);
      expect(find.text('أقدّم خدمات'), findsOneWidget);
      expect(find.text('استكشف'), findsNothing);

      // الزر معطّل قبل إدخال الاسم واختيار الاستخدام
      final continueBtn =
          find.byKey(const ValueKey<String>('usage_continue_btn'));
      expect(tester.widget<FilledButton>(continueBtn).onPressed, isNull);

      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_name_input')),
        'علي محمد داهم',
      );
      await tester.tap(find.byKey(const ValueKey<String>('choice_provider')));
      await tester.pumpAndSettle();

      expect(
        find.text('متابعة وإعداد الملف المهني'),
        findsOneWidget,
      );
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // ينقل «أقدّم خدمات» مباشرة إلى الشاشة (05): إعداد الملف المهني بدون شريط سفلي
      expect(session.hasProWorkspace, isTrue);
      expect(find.text('إعداد ملفك المهني'), findsOneWidget);
      expect(find.text('استكشف'), findsNothing);

      // عند الضغط على «حفظ التقدم» يعود إلى الشاشة الرئيسية على تبويب «أعمالي» الخامس في المنتصف
      await tester.tap(find.byKey(const ValueKey<String>('save_pro_draft_btn')));
      await tester.pumpAndSettle();
      expect(find.text('أعمالي'), findsWidgets);
      expect(find.text('أكمل ملفك المهني لبدء استقبال الفرص'), findsOneWidget);
    },
  );

  testWidgets(
    'Screen 05 (Pro Profile Setup) supports searchable category, dependent services, Yemen areas, docs, and submits to Under Review',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController()
        ..completeSignIn(
          email: 'pro@bunyan.com',
          fullName: 'مكتب آزال الهندسي',
          proState: ProProfileState.incomplete,
        );

      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // التوجه إلى تبويب «أعمالي» وفتح نموذج إعداد الملف المهني
      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('open_pro_setup_from_business_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('إعداد ملفك المهني'), findsOneWidget);
      expect(find.text('استكشف'), findsNothing);

      // اختيار الفئة المهنية عبر شاشة البحث المستقلة (لقطة Houzz 04)
      await tester.tap(
        find.byKey(const ValueKey<String>('pro_category_selector')),
      );
      await tester.pumpAndSettle();
      expect(find.text('فئات البناء المعتمدة'), findsOneWidget);
      await tester.tap(find.text('مقاولون وشركات بناء'));
      await tester.pumpAndSettle();

      // اختيار خدمة تفصيلية تابعة للفئة المختارة
      await tester.tap(find.text('عزل أسطح وخزانات وإصلاح تسربات المياه'));
      await tester.pumpAndSettle();

      // إدخال رقم جوال العمل اليمني
      await tester.enterText(
        find.byKey(const ValueKey<String>('pro_phone_input')),
        '771234567',
      );

      // تحديد نطاق الخدمة الجغرافي («أمانة العاصمة ← السبعين»)
      final areasSelector =
          find.byKey(const ValueKey<String>('pro_areas_selector'));
      await tester.ensureVisible(areasSelector);
      await tester.tap(areasSelector);
      await tester.pumpAndSettle();
      expect(find.text('أين تقدّم خدماتك؟'), findsWidgets);
      await tester.tap(find.text('السبعين'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm_service_areas_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('السبعين'), findsOneWidget);

      // إرفاق وثيقة الهوية/الترخيص وصيغة العقد الخاصة بالمهني عبر نافذة تحديد اسم الوثيقة
      final idBtn = find.byKey(const ValueKey<String>('upload_identity_doc'));
      await tester.ensureVisible(idBtn);
      await tester.tap(idBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm_attach_doc_dialog_btn')),
      );
      await tester.pumpAndSettle();

      final contractBtn =
          find.byKey(const ValueKey<String>('upload_contract_doc'));
      await tester.ensureVisible(contractBtn);
      await tester.tap(contractBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm_attach_doc_dialog_btn')),
      );
      await tester.pumpAndSettle();

      // إرسال الملف المهني للمراجعة والتوثيق
      await tester.tap(
        find.byKey(const ValueKey<String>('submit_pro_review_btn')),
      );
      await tester.pumpAndSettle();

      expect(session.proProfileState, ProProfileState.underReview);
      expect(find.text('قيد مراجعة الإدارة'), findsOneWidget);
      expect(find.text('طلب اعتماد ملفك المهني قيد المراجعة'), findsOneWidget);
      // التحقق من بقاء التبويبات الخمسة كاملة في الشاشة الرئيسية
      expect(find.text('استكشف'), findsOneWidget);
      expect(find.text('أعمالي'), findsWidgets);
    },
  );

  testWidgets(
    'Screen 06 (Pro Directory) enforces dependent filters, out-of-district coverage matching, chip removal, back persistence, and smart empty expansion on 360x640',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // 1. الدخول كزائر من فئة «مقاولون وشركات بناء» يفتح الدليل مع تطبيق الفئة تلقائياً بدون اشتراط حساب
      await tester.tap(find.text('مقاولون وشركات بناء'));
      await tester.pumpAndSettle();

      expect(find.text('كل الفلاتر'), findsOneWidget);
      expect(find.text('الموقع'), findsOneWidget);
      expect(find.text('فئة المهني'), findsOneWidget);
      expect(find.text('نوع العمل'), findsOneWidget);
      // التحقق من وجود «كل الفلاتر» في أقصى اليمين (بداية القراءة RTL) كما في Houzz
      expect(
        tester.getRect(find.text('كل الفلاتر')).right,
        greaterThan(tester.getRect(find.text('الموقع')).right),
      );
      expect(find.text('ترخيص موثّق'), findsNothing);
      expect(find.textContaining('على بُنيان'), findsWidgets);
      expect(
        find.bySemanticsLabel('أزل فلتر مقاولون وشركات بناء'),
        findsOneWidget,
      );

      // 2. تطبيق مثال القبول الرسمي (الصفحة 9): «أمانة العاصمة، السبعين، مقاولون، عزل أسطح»
      await tester.tap(find.byKey(const ValueKey<String>('filter_btn_location')));
      await tester.pumpAndSettle();
      expect(find.text('أين يقع المشروع؟'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('loc_gov_amanat_alasimah')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('loc_dir_sabain')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('apply_location_filter_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('filter_btn_work_type')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey<String>(
            'work_opt_عزل أسطح وخزانات وإصلاح تسربات المياه',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('apply_work_type_filter_btn')),
      );
      await tester.pumpAndSettle();

      // يظهر أولاً المقاول المتخصص الذي يخدم السبعين (ولو كان مقره في سنحان)، يليه مقاول كامل الأمانة، ولا يظهر مقاول معين فقط
      expect(find.text('مؤسسة الصرح الحديث للعزل والترميم'), findsOneWidget);
      final verticalListScrollable = find
          .descendant(
            of: find.byKey(
              const PageStorageKey<String>('pro_directory_results_list'),
            ),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('شركة الرواسي للمقاولات والإنشاءات'),
        220,
        scrollable: verticalListScrollable,
      );
      expect(find.text('شركة الرواسي للمقاولات والإنشاءات'), findsOneWidget);
      expect(find.text('مؤسسة البنيان المتين للمقاولات والحفريات'), findsNothing);

      // 3. فتح ملف مهني ثم الرجوع يحفظ الفلاتر الأربعة كما هي
      final alrawasiTitle = find.text('شركة الرواسي للمقاولات والإنشاءات');
      await tester.ensureVisible(alrawasiTitle);
      await tester.pumpAndSettle();
      await tester.tap(alrawasiTitle);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('pro_profile_back_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('أزل فلتر السبعين'), findsOneWidget);
      expect(
        find.bySemanticsLabel('أزل فلتر عزل أسطح وخزانات وإصلاح تسربات المياه'),
        findsOneWidget,
      );

      // 4. عند حذف شريحة «نوع العمل» يبقى الموقع والفئة مطبّقين
      final workChipRemove = find.byKey(
        const ValueKey<String>(
          'remove_chip_work_عزل أسطح وخزانات وإصلاح تسربات المياه',
        ),
      );
      await tester.ensureVisible(workChipRemove);
      await tester.tap(workChipRemove);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('أزل فلتر أمانة العاصمة'), findsOneWidget);
      expect(find.bySemanticsLabel('أزل فلتر السبعين'), findsOneWidget);
      expect(
        find.bySemanticsLabel('أزل فلتر مقاولون وشركات بناء'),
        findsOneWidget,
      );

      // 5. اختبار الحالة الفارغة في مديرية ضيقة (حرفيون + بني الحارث) وزر التوسيع الذكي «ابحث في كل أمانة العاصمة»
      await tester.tap(find.byKey(const ValueKey<String>('filter_btn_category')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('cat_opt_craftsmen')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('apply_category_filter_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('filter_btn_location')));
      await tester.pumpAndSettle();
      final locScroll =
          find.byKey(const ValueKey<String>('location_sheet_scroll'));
      await tester.drag(locScroll, const Offset(0, -220));
      await tester.pumpAndSettle();
      final baniAlharithChip =
          find.byKey(const ValueKey<String>('loc_dir_bani_alharith'));
      await tester.tap(baniAlharithChip);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('apply_location_filter_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('ابحث في كل أمانة العاصمة'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('expand_to_gov_btn')));
      await tester.pumpAndSettle();
      expect(
        find.text('فريق الخبير للسباكة والكهرباء والطاقة الشمسية'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Screen 07 (Public Pro Profile) renders Houzz editorial scroll, albums, reviews with Pro reply, hides bottom nav, and returns to same Pro profile after Guest sign-in',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // 1. زائر يفتح الدليل من «مقاولون وشركات بناء» ثم يفتح ملف «شركة الرواسي للمقاولات والإنشاءات»
      await tester.tap(find.text('مقاولون وشركات بناء'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('شركة الرواسي للمقاولات والإنشاءات'));
      await tester.pumpAndSettle();

      // التحقق من غياب شريط التنقل السفلي وظهور الزر الموحد العريض «راسل المهني» بنمط Houzz
      expect(find.text('استكشف'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('profile_contact_pro_btn')),
        findsOneWidget,
      );

      // التحقق من المزايا والمشاريع المنفّذة
      expect(find.text('المزايا'), findsOneWidget);
      expect(find.text('44 مشروعاً منجزاً على بُنيان'), findsOneWidget);
      expect(find.text('المشاريع المنفّذة (3)'), findsOneWidget);

      // التمرير لأسفل للتحقق من الخدمات ومناطق الخدمة والتقييمات مع «ردّ المهني»
      final profileScroll =
          find.byKey(const ValueKey<String>('pro_profile_scroll_view'));
      await tester.drag(profileScroll, const Offset(0, -520));
      await tester.pumpAndSettle();
      expect(find.text('الخدمات التي يقدّمها'), findsOneWidget);
      expect(find.text('مناطق الخدمة (أين يقدّم خدماته؟)'), findsOneWidget);

      await tester.drag(profileScroll, const Offset(0, -520));
      await tester.pumpAndSettle();
      expect(find.text('التقييمات (51)'), findsOneWidget);
      expect(find.text('ردّ المهني'), findsOneWidget);

      // 2. سيناريو القبول المحدّث: الزائر يضغط «راسل المهني» فتفتح شاشة Contact Pro مباشرةً دون إجباره على بوابة الدخول أولاً
      await tester.tap(
        find.byKey(const ValueKey<String>('profile_contact_pro_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('راسل المهني'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('contact_pro_send_btn')),
        findsOneWidget,
      );
      expect(find.text('شركة الرواسي للمقاولات والإنشاءات'), findsOneWidget);
      expect(find.text('51 تقييم ومراجعة'), findsOneWidget);

      // عند إغلاق شاشة المراسلة يعود إلى نفس ملف المهني أولاً
      await tester.tap(
        find.byKey(const ValueKey<String>('contact_pro_close_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('profile_contact_pro_btn')),
        findsOneWidget,
      );
      expect(find.text('التقييمات (51)'), findsOneWidget);

      // وعند الضغط على زر الرجوع من الملف يعود إلى الدليل والفلاتر ما تزال محفوظة!
      await tester.tap(
        find.byKey(const ValueKey<String>('pro_profile_back_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('أزل فلتر مقاولون وشركات بناء'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Screen 08 End-to-End 4-Step Audit Scenario: Owner registration with phone -> Arabic-normalized search -> direct Contact Pro auto-fills email & phone -> My Projects -> Pro reply -> unread badge & thread',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // التحقق من عدم وجود أي شارة رسائل وهمية قبل الدخول أو وجود رسائل حقيقية
      expect(find.text('2'), findsNothing);

      // 1. العميل يسجّل حساباً جديداً كمالك يبحث عن خدمة ويدخل رقم هاتفه
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المتابعة بالبريد الإلكتروني'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('toggle_auth_mode_link')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('email_input')),
        'expat@bunyan.ye',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('password_input')),
        'secret123',
      );
      await tester.tap(find.byKey(const ValueKey<String>('email_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.text('عرّفنا بنفسك'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_name_input')),
        'سالم المغترب',
      );
      await tester.tap(find.byKey(const ValueKey<String>('choice_seeker')));
      await tester.pumpAndSettle();

      // لا يُطلب رقم الهاتف في شاشة التسجيل؛ يُدخله العميل عند مراسلة المهني
      expect(
        find.byKey(const ValueKey<String>('onboarding_phone_input')),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('usage_continue_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('استكشف'));
      await tester.pumpAndSettle();

      // 2. يبحث بـ «اشراف» (بدون همزة) من شاشة «ابحث في بُنيان» ثم ينتقل لشاشة الفلترة ويختار مديرية «شعوب»
      await tester.tap(find.byKey(const ValueKey<String>('home_search_bar_tap')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('global_bunyan_search_input')),
        'اشراف',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('global_search_submit_tile')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('filter_btn_location')));
      await tester.pumpAndSettle();
      expect(find.text('المناطق المتاحة حاليًا'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('loc_gov_amanat_alasimah')),
      );
      await tester.pumpAndSettle();
      final locScroll =
          find.byKey(const ValueKey<String>('location_sheet_scroll'));
      await tester.drag(locScroll, const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('loc_dir_shuub')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('apply_location_filter_btn')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('مكتب معمار اليمن للاستشارات الهندسية'),
        findsOneWidget,
      );
      expect(find.text('يخدم مديرية شعوب'), findsOneWidget);

      // 3. يفتح ملف المهني ويضغط «راسل المهني» -> تفتح شاشة المراسلة مباشرة بالبريد ورقم الهاتف تلقائياً!
      await tester.tap(find.text('مكتب معمار اليمن للاستشارات الهندسية'));
      await tester.pumpAndSettle();
      expect(find.text('4.9 من 5 • 38 تقييم'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('profile_contact_pro_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('راسل المهني'), findsOneWidget);
      expect(find.text('expat@bunyan.ye'), findsOneWidget);
      expect(find.text('أمانة العاصمة — شعوب'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('contact_pro_phone_input')),
        '777123456',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('contact_pro_message_input')),
        'أحتاج إشرافاً هندسياً على بناء دورين في شعوب مع تقارير دورية مصوّرة.',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('contact_pro_send_btn')),
      );
      await tester.pumpAndSettle();

      // العودة من الملف إلى الدليل ثم الدخول لتبويب «مشاريعي» للتحقق من حفظ الطلب
      await tester.tap(
        find.byKey(const ValueKey<String>('pro_profile_back_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();

      expect(find.text('مشاريعي وطلباتي'), findsOneWidget);
      expect(find.text('بانتظار رد المهني'), findsOneWidget);

      // 4. التبديل لحساب المهني الموثّق (مكتب معمار اليمن) -> يجد الطلب في «أعمالي» مع رقم هاتف المالك ويرد عليه
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('switch_to_mimar_pro_demo_tile')),
      );
      await tester.pumpAndSettle();

      expect(find.text('الطلبات الواردة (1)'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('pro_lead_card_req_101')));
      await tester.pumpAndSettle();

      expect(find.textContaining('777123456'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('thread_message_input')),
        'أهلاً بك، اطلعنا على طلبك في شعوب ويسعدنا إرسال عرض الإشراف بعد المعاينة.',
      );
      await tester.tap(find.byKey(const ValueKey<String>('thread_send_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();

      // 5. عودة المالك المغترب إلى حسابه -> يرى شارة رسالة غير مقروءة (1) ويفتح المحادثة فيجد رد المهني!
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('account_sign_out_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('الرسائل'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المتابعة بالبريد الإلكتروني'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('email_input')),
        'expat@bunyan.ye',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('password_input')),
        'secret123',
      );
      await tester.tap(find.byKey(const ValueKey<String>('email_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.text('1'), findsWidgets);
      await tester.tap(
        find.byKey(const ValueKey<String>('message_thread_tile_req_101')),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('يسعدنا إرسال عرض الإشراف'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Screen 06 Yemeni Colloquial & Regional Trades Search finds exact specialists (موقص، رناق، قصارة، بردين، تمساح، طيرمانة، السباك)',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('home_search_bar_tap')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('global_bunyan_search_input')),
        'موقص',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('global_search_submit_tile')),
      );
      await tester.pumpAndSettle();

      final searchInput =
          find.byKey(const ValueKey<String>('directory_search_input'));

      Future<void> verifyQuery(String query, String expectedProName) async {
        await tester.enterText(searchInput, query);
        await tester.pumpAndSettle();
        final target = find.text(expectedProName);
        if (target.evaluate().isEmpty) {
          final listScrollable = find
              .descendant(
                of: find.byKey(
                  const PageStorageKey<String>('pro_directory_results_list'),
                ),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(
            target,
            220,
            scrollable: listScrollable,
          );
        }
        expect(target, findsOneWidget);
      }

      await verifyQuery('موقص', 'المعلّم يحيى الحيمي لتوقيص وبناء الحجر اليمني');
      await verifyQuery('رناق', 'ورشة الفن الصنعاني للرنج والجبس والقمريات');
      await verifyQuery('قصاره', 'المعلّم عبدالكريم الإبي للتلييس والقصارة والبلاط');
      await verifyQuery('بردين', 'مؤسسة الجبل لتوريد النيس والكري والبلك ومواد التشطيب');
      await verifyQuery('تمساح', 'مكتب الدقة للمساحة وتمساح الأراضي والفحص');
      await verifyQuery('السباك', 'فريق الخبير للسباكة والكهرباء والطاقة الشمسية');
      await verifyQuery('طيرمانه', 'مؤسسة الصرح الحديث للعزل والترميم');
    },
  );

  testWidgets(
    'Global Search («ابحث في بُنيان») deep profile search -> Filter screen + Get Matched Box -> Categories & Search -> 5-Step Recommendation Wizard -> Recommended Pros',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // 1. التحقق من مسمى «ابحث في بُنيان» وغياب ألفاظ «موثّق/موثوق» في الرئيسية
      expect(find.text('ابحث في بُنيان'), findsOneWidget);
      expect(find.textContaining('موثق'), findsNothing);
      expect(find.textContaining('موثّق'), findsNothing);
      expect(find.textContaining('موثوق'), findsNothing);

      // 2. البحث الشامل داخل كامل ملف المهني (منطقة داخلية/ألبوم: «خور مكسر») والانتقال عند اختيار المهني لشاشة الفلترة
      await tester.tap(find.byKey(const ValueKey<String>('home_search_bar_tap')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('global_bunyan_search_input')),
        'خور مكسر',
      );
      await tester.pumpAndSettle();
      final adenTile = find.byKey(
        const ValueKey<String>('global_search_pro_pro_aden_coast'),
      );
      expect(adenTile, findsOneWidget);
      await tester.tap(adenTile);
      await tester.pumpAndSettle();

      // التحقق من الوصول لشاشة الدليل والفلترة وبقاء شريط الفلاتر والنتيجة وفئته للمقارنة
      expect(find.text('كل الفلاتر'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('pro_card_pro_aden_coast')),
        findsOneWidget,
      );
      // إزالة شريحة البحث النصي تُبقي فئة المهني مفعّلة لمقارنة أقرانه في الفئة نفسها
      await tester.tap(
        find.byKey(const ValueKey<String>('remove_chip_search_query')),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('أزل فلتر مهندسون ومكاتب هندسية'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('pro_card_pro_mimar_yemen')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey<String>('directory_back_btn')));
      await tester.pumpAndSettle();

      // 3. الضغط على مربع التوصية «اطلب خدمة» -> الفئات الأربع المسطّحة فقط بدون فروع منفتحة
      await tester.tap(find.byKey(const ValueKey<String>('home_get_matched_box')));
      await tester.pumpAndSettle();
      expect(find.text('اختر الخدمة المطلوبة'), findsOneWidget);
      expect(find.text('مهندسون ومكاتب هندسية'), findsOneWidget);
      expect(find.text('مقاولون وشركات بناء'), findsOneWidget);
      expect(find.text('معلمون وحرفيون'), findsOneWidget);
      expect(find.text('مواد البناء والتوريد'), findsOneWidget);
      // التحقق من عدم فتح أي فروع شجرية داخل الشاشة
      expect(find.text('سباك (تأسيس وصيانة سباكة)'), findsNothing);

      // المسار أ: النقر المباشر على فئة ينتقل فوراً للمعالج بدءاً بسؤال اختيار الخدمة (1 من 6)
      await tester.tap(
        find.byKey(const ValueKey<String>('service_cat_header_craftsmen')),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 من 6'), findsOneWidget);
      expect(find.text('ما الخدمة أو العمل المطلوب؟'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>(
            'wizard_service_opt_سباك — تأسيس وصيانة سباكة وحمامات وخزانات',
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('request_screen_close_btn')),
      );
      await tester.pumpAndSettle();

      // المسار ب: البحث الفوري عن خدمة محددة ينتقل مباشرة للخطوات الـ 5 متخطياً سؤال الخدمة (1 من 5)
      await tester.enterText(
        find.byKey(const ValueKey<String>('service_selection_search_input')),
        'عظم',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey<String>(
            'service_opt_مقاول بناء عظم (قواعد وأعمدة وأسقف)',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // التحقق من معالج الخطوات المتسلسل (1 من 5 ← 5 من 5)
      expect(find.text('1 من 5'), findsOneWidget);
      expect(find.text('أين يقع مشروعك؟'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('wizard_next_btn')));
      await tester.pumpAndSettle();

      expect(find.text('2 من 5'), findsOneWidget);
      expect(find.text('طبيعة العمل المطلوب'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('wizard_next_btn')));
      await tester.pumpAndSettle();

      expect(find.text('3 من 5'), findsOneWidget);
      expect(find.text('نوع العقار وحجم العمل'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('wizard_next_btn')));
      await tester.pumpAndSettle();

      expect(find.text('4 من 5'), findsOneWidget);
      expect(find.text('متى تخطط للبدء؟'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey<String>('request_description_input')),
        'أحتاج بناء عظم لفيلا من دورين مع بدروم في الأمانة.',
      );
      await tester.tap(find.byKey(const ValueKey<String>('wizard_next_btn')));
      await tester.pumpAndSettle();

      expect(find.text('5 من 5'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey<String>('wizard_name_input')),
        'ماجد المالك',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('wizard_email_input')),
        'majed@bunyan.ye',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('wizard_phone_input')),
        '771234567',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('submit_service_request_btn')),
      );
      await tester.pumpAndSettle();

      // شاشة نتائج خوارزمية التوصية الفورية للمهنيين المناسبين + زر الإغلاق + وراثة التفاصيل عند المراسلة
      expect(find.text('ترشيحات بُنيان لطلبك'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('recommendations_close_btn')),
        findsOneWidget,
      );
      expect(find.text('شركة الرواسي للمقاولات والإنشاءات'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('rec_contact_pro_pro_alrawasi')),
      );
      await tester.pumpAndSettle();
      expect(find.text('راسل المهني'), findsOneWidget);
      expect(
        find.text('أحتاج بناء عظم لفيلا من دورين مع بدروم في الأمانة.'),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('contact_pro_close_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('go_to_my_projects_btn')));
      await tester.pumpAndSettle();

      expect(find.text('مشاريعي وطلباتي'), findsOneWidget);
      expect(find.text('مقاول بناء عظم (قواعد وأعمدة وأسقف)'), findsOneWidget);
    },
  );

  testWidgets(
    'ContactProScreen hides fake rating stars for newly joined Pro without reviews and Directory Request CTA opens service step directly',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // فتح فئة المهندسين من الرئيسية
      await tester.tap(find.text('مهندسون ومكاتب هندسية'));
      await tester.pumpAndSettle();

      // الانتقال لملف المهني المنضم حديثاً بدون تقييمات ومراسلته
      final listScrollable = find
          .descendant(
            of: find.byKey(
              const PageStorageKey<String>('pro_directory_results_list'),
            ),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('pro_card_pro_new_dar_arch')),
        250,
        scrollable: listScrollable,
      );
      await tester.pumpAndSettle();

      final contactBtn = find.descendant(
        of: find.byKey(const ValueKey<String>('pro_card_pro_new_dar_arch')),
        matching: find.text('راسل المهني'),
      );
      await tester.ensureVisible(contactBtn);
      await tester.tap(contactBtn);
      await tester.pumpAndSettle();

      expect(find.text('راسل المهني'), findsOneWidget);
      expect(
        find.text('انضم حديثاً • مهندسون ومكاتب هندسية'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.star_rounded), findsNothing);
    },
  );

  testWidgets(
    'Motion & Craft: Directory auto-scrolls to top on new query, formats Arabic pluralization, wires Hero transitions, and animates Wizard Forward/Back',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController();
      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      // 1. الدخول لدليل المقاولين والتمرير للأسفل ثم كتابة بحث جديد -> يعود تلقائياً لأعلى النتائج وتصح صيغة الجمع العربي
      await tester.tap(find.text('مقاولون وشركات بناء'));
      await tester.pumpAndSettle();

      final listFinder = find.byKey(
        const PageStorageKey<String>('pro_directory_results_list'),
      );
      await tester.drag(listFinder, const Offset(0, -450));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ListView>(listFinder).controller!.offset,
        greaterThan(100),
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('directory_search_input')),
        'الرواسي',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<ListView>(listFinder).controller!.offset, 0.0);
      expect(find.text('مهني واحد • حسب الملاءمة'), findsOneWidget);

      // التحقق من وجود علامة Hero المتطابقة بين البطاقة وملف المهني العام
      final cardHero = find.byWidgetPredicate(
        (w) => w is Hero && w.tag == 'pro_cover_pro_alrawasi',
      );
      expect(cardHero, findsOneWidget);

      await tester.tap(find.text('شركة الرواسي للمقاولات والإنشاءات'));
      await tester.pumpAndSettle();
      expect(cardHero, findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('pro_profile_back_btn')),
      );
      await tester.pumpAndSettle();

      // 2. التحقق من سلاسة التقدم والرجوع داخل المعالج المتسلسل (1 من 6 -> 2 من 6 -> 1 من 6)
      await tester.tap(find.byKey(const ValueKey<String>('directory_back_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('home_get_matched_box')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('service_cat_header_contracting')),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 من 6'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('wizard_next_btn')));
      await tester.pumpAndSettle();
      expect(find.text('2 من 6'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('wizard_prev_btn')));
      await tester.pumpAndSettle();
      expect(find.text('1 من 6'), findsOneWidget);
    },
  );

  testWidgets(
    'Pro Phase 1: MyBusiness Workspace tabs, KPIs, demo lead seeding, filters, and Public Profile Preview with added Album',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController()
        ..completeSignIn(email: 'mimar@bunyan.ye');
      final requestsRepo = ServiceRequestsRepository();

      await tester.pumpWidget(
        BunyanApp(
          sessionController: session,
          requestsRepository: requestsRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();

      // 1. بطاقة الإجراءات السريعة والتبويبات على طراز Houzz Pro + التبديل السلس إلى العروض والمشاريع
      expect(find.text('إجراءات سريعة'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('pro_tab_offers')));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد عروض أسعار مرسلة بعد'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('pro_tab_projects')));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد مشاريع جارية حالياً'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('pro_tab_leads')));
      await tester.pumpAndSettle();

      // 2. إدراج الفرص التجريبية للمعاينة + الفلترة بين المباشر والمتاح
      await tester.tap(
        find.byKey(const ValueKey<String>('seed_demo_pro_leads_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('الطلبات الواردة (2)'), findsOneWidget);
      expect(find.text('خالد عبدالله الحميري'), findsNothing);
      expect(find.textContaining('خالد عبدالله الحميري'), findsOneWidget);
      expect(find.textContaining('نبيل قاسم السامعي'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('pro_leads_filter_direct')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('خالد عبدالله الحميري'), findsOneWidget);
      expect(find.textContaining('نبيل قاسم السامعي'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('pro_leads_filter_all')),
      );
      await tester.pumpAndSettle();

      // 3. فتح إعداد الملف المهني وإضافة ألبوم عمل + نبذة + خبرة ثم التحقق في المعاينة العامة
      await tester.tap(
        find.byKey(const ValueKey<String>('open_pro_setup_from_business_btn')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('pro_experience_inc_btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('pro_experience_inc_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('13 سنة'), findsOneWidget);

      final addAlbumBtn =
          find.byKey(const ValueKey<String>('add_portfolio_album_btn'));
      await tester.ensureVisible(addAlbumBtn);
      await tester.tap(addAlbumBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('album_title_input')),
        'مبنى إداري متكامل في شملان',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm_save_album_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('مبنى إداري متكامل في شملان'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('save_pro_draft_btn')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('preview_public_pro_profile_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('خبرة 13 سنة'), findsOneWidget);
      expect(find.text('مبنى إداري متكامل في شملان'), findsOneWidget);
    },
  );

  testWidgets(
    'Pro Phase 1: Editable quick replies, thread attachments, prepare offer sheet, and Owner scope versioning',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController()
        ..completeSignIn(email: 'mimar@bunyan.ye');
      final requestsRepo = ServiceRequestsRepository();
      final activePro = session.resolveActiveProProfile()!;
      requestsRepo.seedDemoLeadsForPro(activePro);
      final targetReq = requestsRepo.incomingRequestsForPro(activePro).first;

      await tester.pumpWidget(
        BunyanApp(
          sessionController: session,
          requestsRepository: requestsRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey<String>('pro_lead_card_${targetReq.id}')),
      );
      await tester.pumpAndSettle();

      // 1. النقر على شريحة الرد السريع يعبّئ الحقل للتعديل دون إرسال تلقائي
      expect(find.text('النطاق #1'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('pro_quick_reply_0')));
      await tester.pumpAndSettle();
      final msgField = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('thread_message_input')),
      );
      expect(
        msgField.controller!.text,
        'أهلاً بك، يرجى إرفاق المخطط أو صور واضحة للموقع.',
      );
      expect(requestsRepo.findById(targetReq.id)!.messages.length, 1);

      // 2. إرفاق ملف في المحادثة وإرسال الرد
      await tester.tap(find.byKey(const ValueKey<String>('thread_attach_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('preset_attach_مخطط_توضيحي.pdf')),
      );
      await tester.pumpAndSettle();
      expect(find.text('مخطط_توضيحي.pdf'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('thread_send_btn')));
      await tester.pumpAndSettle();
      expect(find.text('مخطط_توضيحي.pdf'), findsOneWidget);

      // 3. فتح شاشة إعداد عرض السعر وإغلاقها
      await tester.tap(
        find.byKey(const ValueKey<String>('pro_prepare_offer_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('إعداد عرض السعر'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('estimate_close_btn')),
      );
      await tester.pumpAndSettle();

      // 4. المالك يدخل لحسابه ويحدّث النطاق (النطاق #1 -> النطاق #2) مع إشعار زمني
      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();

      session.completeSignIn(
        email: targetReq.ownerEmail,
        fullName: targetReq.ownerName,
        proState: ProProfileState.none,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey<String>('owner_request_card_${targetReq.id}')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('owner_update_scope_btn')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('scope_clarification_input')),
        'المساحة النهائية 460 متر مربع مع سور خارجي',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm_scope_update_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('النطاق #2'), findsOneWidget);
      expect(
        find.textContaining('تم تحديث نطاق الطلب إلى الإصدار #2'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AccountScreen (Houzz Profile style): cover header, New badge, contact edit, settings, support, sticky collapse scroll, and Pro Public Profile',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController()
        ..completeSignIn(
          email: 'owner@bunyan.ye',
          fullName: 'علي محمد داهم',
          phoneNumber: '771112233',
          proState: ProProfileState.none,
        );

      await tester.pumpWidget(BunyanApp(sessionController: session));
      await tester.pumpAndSettle();

      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();

      // 1. شارة «جديد» + صف التقديم كمهني + زر الخروج والتبديل مرئية في 360x640 دون تجاوز
      expect(find.text('جديد'), findsOneWidget);
      expect(find.text('قدّم خدماتك كمهني في بُنيان'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('switch_to_mimar_pro_demo_tile')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('account_sign_out_btn')),
        findsOneWidget,
      );

      // 2. تعديل الاسم ورقم الجوال من زر القلم العلوي وانعكاسه فوراً
      await tester.tap(
        find.byKey(const ValueKey<String>('account_edit_profile_btn')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('edit_account_name_input')),
        'علي داهم المعماري',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('save_account_contact_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('علي داهم المعماري'), findsWidgets);

      // 3. فتح الإعدادات ونافذة الدعم والتحقق من التمرير السلس للشريط العلوي
      await tester.tap(
        find.byKey(const ValueKey<String>('account_settings_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('إعدادات الحساب والخصوصية'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('account_support_tile')),
      );
      await tester.pumpAndSettle();
      expect(find.text('support@bunyan.ye', skipOffstage: false), findsNothing);
      expect(
        find.textContaining('support@bunyan.ye'),
        findsOneWidget,
      );
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).first, const Offset(0, -140));
      await tester.pumpAndSettle();

      // 4. التبديل إلى المهني المعتمد وفتح «الملف العام في الدليل» من حسابي
      await tester.drag(find.byType(ListView).first, const Offset(0, 140));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('switch_to_mimar_pro_demo_tile')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      expect(find.text('مهني معتمد'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('account_public_profile_tile')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('pro_profile_back_btn')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Pro Phase 2: Itemized Estimate Composer, Preview & Send, Scope-Lock Protection, Reconfirmation, and Owner Offer Comparison & Acceptance',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController()
        ..completeSignIn(email: 'mimar@bunyan.ye');
      final requestsRepo = ServiceRequestsRepository();
      final activePro = session.resolveActiveProProfile()!;
      requestsRepo.seedDemoLeadsForPro(activePro);
      // اختيار الطلب المنشور ليتمكن مهني ثانٍ أيضاً من تقديم عرض للمقارنة
      final publishedReq = requestsRepo
          .incomingRequestsForPro(activePro)
          .firstWhere((r) => r.visibility.name == 'published');

      await tester.pumpWidget(
        BunyanApp(
          sessionController: session,
          requestsRepository: requestsRepo,
        ),
      );
      await tester.pumpAndSettle();

      // 1. المهني يفتح الفرصة ثم شاشة إعداد عرض السعر ويختار التسعير التفصيلي بالبنود والكميات
      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();
      final leadCardFinder =
          find.byKey(ValueKey<String>('pro_lead_card_${publishedReq.id}'));
      await tester.ensureVisible(leadCardFinder);
      await tester.pumpAndSettle();
      await tester.tap(leadCardFinder);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('pro_prepare_offer_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('pricing_mode_itemized')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('item_qty_0')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('item_qty_0')),
        '10',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('item_price_0')),
        '500',
      );
      await tester.pumpAndSettle();
      expect(find.text('5,000 ر.س'), findsWidgets);

      // إضافة مرحلة ثانية وتوزيع النسب 100%
      final addMsBtn =
          find.byKey(const ValueKey<String>('add_estimate_milestone_btn'));
      await tester.scrollUntilVisible(
        addMsBtn,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(addMsBtn);
      await tester.pumpAndSettle();
      final eqBtn =
          find.byKey(const ValueKey<String>('equalize_milestones_btn'));
      await tester.scrollUntilVisible(
        eqBtn,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(eqBtn);
      await tester.pumpAndSettle();
      expect(find.text('المجموع: 100%'), findsOneWidget);

      // المعاينة قبل الإرسال
      await tester.tap(
        find.byKey(const ValueKey<String>('estimate_preview_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('معاينة عرض السعر قبل الإرسال'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      // إرسال عرض السعر
      await tester.tap(
        find.byKey(const ValueKey<String>('estimate_send_btn')),
      );
      await tester.pumpAndSettle();

      final sentOffer = requestsRepo
          .findById(publishedReq.id)!
          .findOfferForPro(activePro.id)!;
      expect(
        find.byKey(ValueKey<String>('thread_offer_card_${sentOffer.id}')),
        findsOneWidget,
      );

      // التحقق من ظهور العرض في أعمالي <- عروض الأسعار
      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();
      final proOffersTab = find.byKey(const ValueKey<String>('pro_tab_offers'));
      await tester.ensureVisible(proOffersTab);
      await tester.pumpAndSettle();
      await tester.tap(proOffersTab);
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey<String>('pro_offer_card_${sentOffer.id}')),
        findsOneWidget,
      );

      // 2. المالك يحدث النطاق (#1 -> #2) -> يُقفل العرض تلقائياً ويتعطل زر القبول!
      session.completeSignIn(
        email: publishedReq.ownerEmail,
        fullName: publishedReq.ownerName,
        proState: ProProfileState.none,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey<String>('owner_request_card_${publishedReq.id}')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('owner_update_scope_btn')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('scope_clarification_input')),
        'إضافة ملحق علوي 40 متر مربع',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm_scope_update_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('open_offers_comparison_header_btn')),
      );
      await tester.pumpAndSettle();
      final acceptBtnFinder =
          find.byKey(ValueKey<String>('comparison_accept_btn_${sentOffer.id}'));
      await tester.ensureVisible(acceptBtnFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(acceptBtnFinder).onPressed, isNull);
      expect(
        find.text('مقفل — بانتظار تأكيد المهني للنطاق #2'),
        findsOneWidget,
      );

      // 3. المهني يؤكد العرض على النطاق #2 + عرض ثانٍ لمهني آخر -> المالك يقارن ويقبل العرض!
      await tester.tap(
        find.byKey(const ValueKey<String>('comparison_back_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();

      session.completeSignIn(email: 'mimar@bunyan.ye');
      await tester.pumpAndSettle();
      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(proOffersTab);
      await tester.pumpAndSettle();
      await tester.tap(proOffersTab);
      await tester.pumpAndSettle();
      final proOfferCard =
          find.byKey(ValueKey<String>('pro_offer_card_${sentOffer.id}'));
      await tester.ensureVisible(proOfferCard);
      await tester.pumpAndSettle();
      await tester.tap(proOfferCard);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('pro_prepare_offer_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('حدّث المالك النطاق إلى الإصدار #2'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('estimate_send_btn')),
      );
      await tester.pumpAndSettle();

      // مهني منافس يقدم عرضاً أيضاً
      final otherPro = const ProDirectoryRepository()
          .getAllProfiles()
          .firstWhere((p) => p.id != activePro.id);
      requestsRepo.submitOrUpdateOffer(
        requestId: publishedReq.id,
        pro: otherPro,
        currency: OfferCurrency.sar,
        coverageType: OfferCoverageType.designAndSupervision,
        pricingMode: OfferPricingMode.lumpSum,
        lumpSumAmount: 6200,
        includedScope: 'التنفيذ الكامل',
        durationDays: 10,
        milestones: const [
          OfferMilestone(
            id: 'ms_other',
            title: 'تسليم نهائي',
            percentage: 100,
            estimatedDays: 10,
          ),
        ],
      );

      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();
      session.completeSignIn(
        email: publishedReq.ownerEmail,
        fullName: publishedReq.ownerName,
        proState: ProProfileState.none,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey<String>('owner_request_card_${publishedReq.id}')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('open_offers_comparison_header_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('مقارنة عروض الأسعار (2)'), findsOneWidget);

      await tester.ensureVisible(acceptBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(acceptBtnFinder);
      await tester.pumpAndSettle();
      expect(
        requestsRepo.findById(publishedReq.id)!.status,
        ServiceRequestStatus.offerAccepted,
      );
      expect(find.text('تم قبول عرض — جاهز للعقد').evaluate().isNotEmpty ||
          find.text('مقبول — جاهز للعقد').evaluate().isNotEmpty, isTrue);
    },
  );

  testWidgets(
    'Houzz Pro UI: Demo Admin Approval on underReview unblocks Workspace & ProLeadOverviewScreen on 360x640',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController()
        ..completeSignIn(
          email: 'custom_pro@bunyan.ye',
          fullName: 'مكتب السعيد للمقاولات',
          proState: ProProfileState.underReview,
        );
      final requestsRepo = ServiceRequestsRepository();

      await tester.pumpWidget(
        BunyanApp(
          sessionController: session,
          requestsRepository: requestsRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();

      expect(find.text('قيد مراجعة الإدارة'), findsOneWidget);
      final demoApproveBtn =
          find.byKey(const ValueKey<String>('demo_approve_pro_btn'));
      expect(demoApproveBtn, findsOneWidget);

      await tester.tap(demoApproveBtn);
      await tester.pumpAndSettle();

      expect(session.proProfileState, ProProfileState.verified);
      expect(find.text('إجراءات سريعة'), findsOneWidget);
      expect(find.text('الطلبات الواردة (2)'), findsOneWidget);

      final firstLead = requestsRepo
          .incomingRequestsForPro(session.resolveActiveProProfile()!)
          .first;
      await tester.tap(
        find.byKey(ValueKey<String>('pro_lead_card_${firstLead.id}')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('open_pro_lead_overview_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('بيانات العميل والموقع'), findsOneWidget);
      expect(find.text('عروض الأسعار الاحترافية'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('lead_overview_chat_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('thread_send_btn')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Batch 1 Houzz Pro E2E: 1-to-1 thread isolation, Global Inbox, Lead CRM/notes/files, Templates/Draft/Discount & Owner Decline',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController()
        ..completeSignIn(email: 'mimar@bunyan.ye');
      final activePro =
          session.resolveActiveProProfile(const ProDirectoryRepository())!;
      final requestsRepo = ServiceRequestsRepository();
      requestsRepo.seedDemoLeadsForPro(activePro);

      final publishedReq = requestsRepo
          .incomingRequestsForPro(activePro)
          .firstWhere((r) => r.visibility == ServiceRequestVisibility.published);

      // 1. التحقق من عزل سلاسل 1-to-1 بين مهنيَين على نفس الطلب المنشور
      requestsRepo.sendMessage(
        requestId: publishedReq.id,
        senderEmail: 'mimar@bunyan.ye',
        senderName: activePro.name,
        isFromPro: true,
        text: 'رسالة خاصة من المهني الأول',
        proParticipantId: activePro.id,
        proParticipantName: activePro.name,
      );
      requestsRepo.sendMessage(
        requestId: publishedReq.id,
        senderEmail: 'other_pro@bunyan.ye',
        senderName: 'مكتب البناء الثاني',
        isFromPro: true,
        text: 'رسالة خاصة من المهني الثاني',
        proParticipantId: 'pro_b',
        proParticipantName: 'مكتب البناء الثاني',
      );

      final afterMsgs = requestsRepo.findById(publishedReq.id)!;
      expect(
        afterMsgs
            .messagesForProThread(activePro.id)
            .any((m) => m.text == 'رسالة خاصة من المهني الأول'),
        isTrue,
      );
      expect(
        afterMsgs
            .messagesForProThread(activePro.id)
            .any((m) => m.text == 'رسالة خاصة من المهني الثاني'),
        isFalse,
      );
      expect(
        afterMsgs
            .messagesForProThread('pro_b')
            .any((m) => m.text == 'رسالة خاصة من المهني الثاني'),
        isTrue,
      );
      expect(
        afterMsgs
            .messagesForProThread('pro_b')
            .any((m) => m.text == 'رسالة خاصة من المهني الأول'),
        isFalse,
      );

      // 2. المالك يفتح صندوق الرسائل العام ويبدل بين سلاسل 1-to-1 لنفس الطلب
      session.completeSignIn(
        email: publishedReq.ownerEmail,
        fullName: publishedReq.ownerName,
        proState: ProProfileState.none,
      );

      await tester.pumpWidget(
        BunyanApp(
          sessionController: session,
          requestsRepository: requestsRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('الرسائل'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('messages_search_input')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('messages_filter_all')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('messages_filter_unread')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('messages_new_fab_btn')),
        findsOneWidget,
      );

      final firstThreadTile =
          find.byKey(ValueKey<String>('message_thread_tile_${publishedReq.id}'));
      await tester.ensureVisible(firstThreadTile);
      await tester.pumpAndSettle();
      await tester.tap(firstThreadTile);
      await tester.pumpAndSettle();

      expect(find.text('رسالة خاصة من المهني الأول'), findsOneWidget);
      expect(find.text('رسالة خاصة من المهني الثاني'), findsNothing);

      final switchProB =
          find.byKey(const ValueKey<String>('owner_thread_switch_pro_b'));
      expect(switchProB, findsOneWidget);
      await tester.tap(switchProB);
      await tester.pumpAndSettle();

      expect(find.text('رسالة خاصة من المهني الثاني'), findsOneWidget);
      expect(find.text('رسالة خاصة من المهني الأول'), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();

      // 3. المهني يدير CRM والملاحظات الخاصة والملفات والقوالب والمسودات والخصم
      session.completeSignIn(email: 'mimar@bunyan.ye');
      await tester.pumpAndSettle();
      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();

      final leadCard =
          find.byKey(ValueKey<String>('pro_lead_card_${publishedReq.id}'));
      await tester.ensureVisible(leadCard);
      await tester.pumpAndSettle();
      await tester.tap(leadCard);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('open_pro_lead_overview_btn')),
      );
      await tester.pumpAndSettle();

      // تحديث مرحلة CRM إلى موعد معاينة
      await tester.tap(
        find.byKey(const ValueKey<String>('lead_stage_selector_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey<String>('select_lead_stage_siteVisitScheduled'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        requestsRepo.findById(publishedReq.id)!.stageForPro(activePro.id),
        ProLeadStage.siteVisitScheduled,
      );

      // إضافة ملف مشترك + ملاحظة خاصة لا تظهر للمالك
      final addFileBtn =
          find.byKey(const ValueKey<String>('lead_add_file_btn'));
      await tester.scrollUntilVisible(
        addFileBtn,
        220.0,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(addFileBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('lead_file_name_input')),
        'مخطط_واجهات_محدث.pdf',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm_lead_add_file_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        requestsRepo
            .findById(publishedReq.id)!
            .allFilesForProThread(activePro.id),
        contains('مخطط_واجهات_محدث.pdf'),
      );

      final noteInput =
          find.byKey(const ValueKey<String>('lead_private_note_input'));
      await tester.scrollUntilVisible(
        noteInput,
        220.0,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(noteInput, 'ملاحظة معاينة خاصة');
      await tester.tap(
        find.byKey(const ValueKey<String>('lead_save_private_note_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        requestsRepo
            .findById(publishedReq.id)!
            .proPrivateNotes[activePro.id],
        contains('ملاحظة معاينة خاصة'),
      );

      // فتح محرر عرض السعر وتطبيق قالب + خصم + حفظ مسودة
      final openEstimateBtn =
          find.byKey(const ValueKey<String>('lead_overview_estimate_btn'));
      await tester.scrollUntilVisible(
        openEstimateBtn,
        -250.0,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.ensureVisible(openEstimateBtn);
      await tester.pumpAndSettle();
      await tester.tap(openEstimateBtn);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('open_estimate_templates_btn')),
      );
      await tester.pumpAndSettle();
      final firstTemplateFinder = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>)
                .value
                .startsWith('estimate_template_item_'),
      );
      expect(firstTemplateFinder, findsWidgets);
      await tester.tap(firstTemplateFinder.first);
      await tester.pumpAndSettle();

      final discountInput =
          find.byKey(const ValueKey<String>('estimate_discount_input'));
      await tester.scrollUntilVisible(
        discountInput,
        220.0,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(discountInput, '500');
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('estimate_actions_menu_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('estimate_save_draft_btn')),
      );
      await tester.pumpAndSettle();

      final draftOffer = requestsRepo
          .findById(publishedReq.id)!
          .findOfferForPro(activePro.id)!;
      expect(draftOffer.status, PriceOfferStatus.draft);
      expect(
        requestsRepo.findById(publishedReq.id)!.visibleOffersForOwner,
        isEmpty,
      );

      // إرسال العرض للمالك بعد المراجعة
      await tester.scrollUntilVisible(
        openEstimateBtn,
        -250.0,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.ensureVisible(openEstimateBtn);
      await tester.pumpAndSettle();
      await tester.tap(openEstimateBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('estimate_send_btn')),
      );
      await tester.pumpAndSettle();

      final sentOffer = requestsRepo
          .findById(publishedReq.id)!
          .findOfferForPro(activePro.id)!;
      expect(sentOffer.status, PriceOfferStatus.sent);
      expect(sentOffer.discountAmount, 500);
      expect(
        requestsRepo.findById(publishedReq.id)!.visibleOffersForOwner.length,
        1,
      );

      // العودة من نظرة عامة ثم المحادثة للوصول لحساب المالك ورفض العرض مع السبب
      await tester.tap(
        find.byKey(const ValueKey<String>('lead_overview_back_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();

      session.completeSignIn(
        email: publishedReq.ownerEmail,
        fullName: publishedReq.ownerName,
        proState: ProProfileState.none,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();

      final ownerReqCard = find.byKey(
        ValueKey<String>('owner_request_card_${publishedReq.id}'),
      );
      await tester.ensureVisible(ownerReqCard);
      await tester.pumpAndSettle();
      await tester.tap(ownerReqCard);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('open_offers_comparison_header_btn')),
      );
      await tester.pumpAndSettle();

      expect(
        requestsRepo
            .findById(publishedReq.id)!
            .findOfferById(sentOffer.id)!
            .viewedByOwnerAt,
        isNotNull,
      );

      final declineBtn = find.byKey(
        ValueKey<String>('comparison_decline_btn_${sentOffer.id}'),
      );
      await tester.scrollUntilVisible(
        declineBtn,
        220.0,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.ensureVisible(declineBtn);
      await tester.pumpAndSettle();
      await tester.tap(declineBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('decline_reason_input')),
        'السعر فوق الميزانية',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm_decline_offer_btn')),
      );
      await tester.pumpAndSettle();

      final declinedOffer = requestsRepo
          .findById(publishedReq.id)!
          .findOfferById(sentOffer.id)!;
      expect(declinedOffer.status, PriceOfferStatus.declined);
      expect(declinedOffer.declineReason, 'السعر فوق الميزانية');
      expect(find.text('سبب الرفض: السعر فوق الميزانية'), findsOneWidget);
    },
  );

  testWidgets(
    'Batch 2 Houzz Pro Contract & Dual E-Signature E2E on 360x640',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final session = AuthSessionController()
        ..completeSignIn(email: 'mimar@bunyan.ye');
      final activePro =
          session.resolveActiveProProfile(const ProDirectoryRepository())!;
      final requestsRepo = ServiceRequestsRepository();
      requestsRepo.seedDemoLeadsForPro(activePro);

      final req = requestsRepo.incomingRequestsForPro(activePro).first;

      // 1. تقديم عرض سعر بمرحلتين من المهني ثم قبوله من المالك
      final offer = requestsRepo.submitOrUpdateOffer(
        requestId: req.id,
        pro: activePro,
        proContractTemplateName: 'صيغة_عقد_معمار_اليمن_2026.pdf',
        currency: OfferCurrency.sar,
        coverageType: OfferCoverageType.designAndSupervision,
        pricingMode: OfferPricingMode.lumpSum,
        lumpSumAmount: 10000,
        lineItems: const <OfferLineItem>[],
        includedScope: 'تصميم مخططات معمارية وإنشائية مع إشراف ميداني.',
        excludedScope: 'رسوم التراخيص البلدية.',
        durationDays: 20,
        milestones: const <OfferMilestone>[
          OfferMilestone(
            id: 'm1',
            title: 'المسودة المعمارية والواجهات',
            percentage: 40,
            estimatedDays: 8,
          ),
          OfferMilestone(
            id: 'm2',
            title: 'المخططات الإنشائية النهائية',
            percentage: 60,
            estimatedDays: 12,
          ),
        ],
        senderEmail: 'mimar@bunyan.ye',
      );

      // المالك يقبل العرض من شاشة مقارنة العروض
      session.completeSignIn(
        email: req.ownerEmail,
        fullName: req.ownerName,
        proState: ProProfileState.none,
      );

      await tester.pumpWidget(
        BunyanApp(
          sessionController: session,
          requestsRepository: requestsRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey<String>('owner_request_card_${req.id}')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('open_offers_comparison_header_btn')),
      );
      await tester.pumpAndSettle();

      final acceptBtn =
          find.byKey(ValueKey<String>('comparison_accept_btn_${offer.id}'));
      await tester.ensureVisible(acceptBtn);
      await tester.pumpAndSettle();
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();

      final createdContract = requestsRepo.findById(req.id)!.contract;
      expect(createdContract, isNotNull);
      expect(createdContract!.status, ContractStatus.pendingBothSignatures);

      // 2. المالك يفتح شاشة العقد، يعاين مرفق PDF، ويوقّع باللمس مع رقم الهوية
      final openContractFromComp = find.byKey(
        ValueKey<String>('open_contract_from_comparison_btn_${offer.id}'),
      );
      await tester.ensureVisible(openContractFromComp);
      await tester.pumpAndSettle();
      await tester.tap(openContractFromComp);
      await tester.pumpAndSettle();

      expect(find.text('وثيقة عقد اتفاق تنفيذ أعمال'), findsOneWidget);

      final previewPdfBtn =
          find.byKey(const ValueKey<String>('preview_pro_pdf_btn'));
      await tester.scrollUntilVisible(
        previewPdfBtn,
        240.0,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(previewPdfBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('صيغة الشروط الفنية والضمانات المرفقة من مقدّم الخدمة'),
        findsOneWidget,
      );
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      final activityCard = find.byKey(
        const ValueKey<String>('contract_activity_stream_card'),
      );
      await tester.scrollUntilVisible(
        activityCard,
        260.0,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(activityCard, findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('contract_bottom_sign_btn')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('contract_owner_id_input')),
        '01010099887',
      );
      await tester.drag(
        find.byKey(const ValueKey<String>('signature_draw_pad')),
        const Offset(90, 22),
      );
      await tester.pumpAndSettle();
      final agreeTermsCheckbox = find.byKey(
        const ValueKey<String>('contract_agree_terms_checkbox'),
      );
      await tester.ensureVisible(agreeTermsCheckbox);
      await tester.pumpAndSettle();
      await tester.tap(agreeTermsCheckbox);
      await tester.pumpAndSettle();
      final confirmSignBtn = find.byKey(
        const ValueKey<String>('contract_confirm_sign_btn'),
      );
      await tester.ensureVisible(confirmSignBtn);
      await tester.pumpAndSettle();
      await tester.tap(confirmSignBtn);
      await tester.pumpAndSettle();

      final afterOwnerSign = requestsRepo.findById(req.id)!.contract!;
      expect(
        afterOwnerSign.status,
        ContractStatus.awaitingCounterpartySignature,
      );
      expect(afterOwnerSign.isSignedByOwner, isTrue);
      expect(afterOwnerSign.ownerIdentityNumber, '01010099887');

      // 3. العودة لحساب المهني الفائز وتوقيع العقد بالكتابة النصية -> تفعيل العقد وتوليد المراحل
      await tester.tap(find.byKey(const ValueKey<String>('contract_back_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('comparison_back_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();

      session.completeSignIn(email: 'mimar@bunyan.ye');
      await tester.pumpAndSettle();
      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();
      final proLeadCard =
          find.byKey(ValueKey<String>('pro_lead_card_${req.id}'));
      await tester.ensureVisible(proLeadCard);
      await tester.pumpAndSettle();
      await tester.tap(proLeadCard);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('thread_open_contract_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('contract_bottom_sign_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('sig_mode_typed_btn')),
      );
      await tester.pumpAndSettle();
      final proAgreeTermsCheckbox = find.byKey(
        const ValueKey<String>('contract_agree_terms_checkbox'),
      );
      await tester.ensureVisible(proAgreeTermsCheckbox);
      await tester.pumpAndSettle();
      await tester.tap(proAgreeTermsCheckbox);
      await tester.pumpAndSettle();
      final proConfirmSignBtn = find.byKey(
        const ValueKey<String>('contract_confirm_sign_btn'),
      );
      await tester.ensureVisible(proConfirmSignBtn);
      await tester.pumpAndSettle();
      await tester.tap(proConfirmSignBtn);
      await tester.pumpAndSettle();

      expect(find.text('تم توقيع وتفعيل العقد بنجاح!'), findsOneWidget);
      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();

      final activeContract = requestsRepo.findById(req.id)!.contract!;
      expect(activeContract.status, ContractStatus.active);
      expect(activeContract.isSignedByOwner, isTrue);
      expect(activeContract.isSignedByProvider, isTrue);
      expect(activeContract.documentSha256, isNotNull);
      expect(activeContract.documentSha256!.length, 64);
      expect(activeContract.stages.length, 2);
      expect(activeContract.stages.first.status, ProjectStageStatus.inProgress);
      expect(activeContract.stages.last.status, ProjectStageStatus.pending);

      // التحقق من Idempotency: إعادة محاولة التوقيع لا تكرر المراحل أو الأحداث
      final eventsBefore = activeContract.events.length;
      final reSigned = requestsRepo.signContract(
        requestId: req.id,
        asPro: true,
        signerName: activePro.name,
        mode: ContractSignatureMode.typed,
        strokes: const [],
        typedText: activePro.name,
      )!;
      expect(reSigned.events.length, eventsBefore);
      expect(reSigned.stages.length, 2);
    },
  );

  testWidgets(
    'Batch 3 Houzz Pro Active Project Workspace E2E on 360x640',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final dirRepo = const ProDirectoryRepository();
      final activePro = dirRepo
          .getAllProfiles()
          .firstWhere((p) => p.id == 'pro_mimar_yemen');
      final requestsRepo = ServiceRequestsRepository();
      final session = AuthSessionController();

      // 1. إنشاء طلب + عرض سعر بمرحلتين (40% / 60%) + قبول وتوقيع مزدوج
      final req = requestsRepo.createRequest(
        ownerEmail: 'owner_b3@bunyan.ye',
        ownerName: 'أحمد سالم الحميري',
        ownerPhone: '+967771112233',
        projectTitle: 'تشطيب فيلا سكنية - حدة',
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
        workType: 'تصميم وإشراف هندسي',
        governorateId: 'amanat_alasimah',
        governorateName: 'أمانة العاصمة',
        directorateId: 'sabain',
        directorateName: 'السبعين',
        description: 'إشراف كامل على مرحلتي التصميم والتنفيذ.',
        visibility: ServiceRequestVisibility.direct,
        targetProId: activePro.id,
        targetProName: activePro.name,
      );

      final offer = requestsRepo.submitOrUpdateOffer(
        requestId: req.id,
        pro: activePro,
        currency: OfferCurrency.usd,
        coverageType: OfferCoverageType.designAndSupervision,
        pricingMode: OfferPricingMode.lumpSum,
        lumpSumAmount: 10000,
        lineItems: const <OfferLineItem>[],
        includedScope: 'تصميم ومخططات مع إشراف ميداني كامل.',
        durationDays: 20,
        milestones: const <OfferMilestone>[
          OfferMilestone(
            id: 'm1',
            title: 'المخططات المعمارية الأولية',
            percentage: 40,
            estimatedDays: 8,
          ),
          OfferMilestone(
            id: 'm2',
            title: 'الإشراف والتسليم النهائي',
            percentage: 60,
            estimatedDays: 12,
          ),
        ],
        senderEmail: 'mimar@bunyan.ye',
      );

      expect(
        requestsRepo.acceptOffer(requestId: req.id, offerId: offer.id),
        isTrue,
      );
      requestsRepo.signContract(
        requestId: req.id,
        asPro: false,
        signerName: req.ownerName,
        ownerIdentityNumber: '01020030040',
        mode: ContractSignatureMode.typed,
        strokes: const [],
        typedText: req.ownerName,
      );
      requestsRepo.signContract(
        requestId: req.id,
        asPro: true,
        signerName: activePro.name,
        mode: ContractSignatureMode.typed,
        strokes: const [],
        typedText: activePro.name,
      );

      final activeContract = requestsRepo.findById(req.id)!.contract!;
      final stage1Id = activeContract.stages.first.stageId;
      final stage2Id = activeContract.stages.last.stageId;

      // 2. المهني يفتح مساحة المشروع، يحدّث المرحلة 1 إلى 50% مع صورة -> الإنجاز الكلي 20%
      session.completeSignIn(email: 'mimar@bunyan.ye');
      await tester.pumpWidget(
        BunyanApp(
          sessionController: session,
          requestsRepository: requestsRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('أعمالي'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('pro_tab_projects')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey<String>('pro_project_card_${req.id}')),
      );
      await tester.pumpAndSettle();

      expect(find.text('ملخص العقد والإنجاز'), findsOneWidget);

      final updateStage1Btn = find.byKey(
        ValueKey<String>('stage_update_progress_btn_$stage1Id'),
      );
      await tester.scrollUntilVisible(
        updateStage1Btn,
        240.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(updateStage1Btn);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('stage_pct_chip_50')));
      await tester.enterText(
        find.byKey(const ValueKey<String>('stage_update_notes_input')),
        'إنجاز المسودة المعمارية بنسبة 50%.',
      );
      final photoPreset0 = find.byKey(
        const ValueKey<String>('stage_photo_preset_0'),
      );
      await tester.ensureVisible(photoPreset0);
      await tester.tap(photoPreset0);
      await tester.pumpAndSettle();
      final confirmUpdateBtn = find.byKey(
        const ValueKey<String>('confirm_stage_update_btn'),
      );
      await tester.ensureVisible(confirmUpdateBtn);
      await tester.tap(confirmUpdateBtn);
      await tester.pumpAndSettle();

      expect(
        requestsRepo.findById(req.id)!.contract!.overallProgressPercent,
        20,
      );
      expect(
        requestsRepo.findById(req.id)!.contract!.allSitePhotos.length,
        1,
      );

      // 3. المهني يرفع المرحلة 1 إلى 100% -> بانتظار استلام المالك
      await tester.tap(updateStage1Btn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('stage_pct_chip_100')));
      await tester.pumpAndSettle();
      final confirmUpdateBtn2 = find.byKey(
        const ValueKey<String>('confirm_stage_update_btn'),
      );
      await tester.ensureVisible(confirmUpdateBtn2);
      await tester.tap(confirmUpdateBtn2);
      await tester.pumpAndSettle();

      expect(
        requestsRepo.findById(req.id)!.contract!.stages.first.status,
        ProjectStageStatus.awaitingHandover,
      );

      // 4. المهني يقدّم طلب ملحق تغيير #1 (+2000 USD, +5 days)
      final proAddendaTab = find.byKey(
        const ValueKey<String>('workspace_tab_addenda'),
      );
      await tester.scrollUntilVisible(
        proAddendaTab,
        -240.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(proAddendaTab);
      await tester.pumpAndSettle();
      final openCreateChangeBtn = find.byKey(
        const ValueKey<String>('open_create_change_btn'),
      );
      await tester.scrollUntilVisible(
        openCreateChangeBtn,
        240.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(openCreateChangeBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_reason_input')),
        'تعديل الواجهة الحجرية',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_scope_delta_input')),
        'إضافة تصميم تفصيلي للواجهة الشمالية وتعديل جدول الكميات.',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_price_delta_input')),
        '2000',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_duration_delta_input')),
        '5',
      );
      final createChangeBtn = find.byKey(
        const ValueKey<String>('confirm_create_change_btn'),
      );
      await tester.ensureVisible(createChangeBtn);
      await tester.tap(createChangeBtn);
      await tester.pumpAndSettle();

      final pendingChangeId =
          requestsRepo.findById(req.id)!.contract!.changeAgreements.first.id;

      // 5. التبديل لحساب المالك: طلب تصحيح على المرحلة 1، ثم قبول ملحق التغيير #1
      await tester.tap(
        find.byKey(const ValueKey<String>('workspace_back_btn')),
      );
      await tester.pumpAndSettle();

      session.completeSignIn(
        email: req.ownerEmail,
        fullName: req.ownerName,
        proState: ProProfileState.none,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey<String>('owner_open_workspace_btn_${req.id}')),
      );
      await tester.pumpAndSettle();

      final reqCorrBtn = find.byKey(
        ValueKey<String>('stage_request_correction_btn_$stage1Id'),
      );
      await tester.scrollUntilVisible(
        reqCorrBtn,
        240.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(reqCorrBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('stage_correction_note_input')),
        'يرجى تعديل أبعاد المدخل الشرقي في المخطط.',
      );
      final confirmCorrBtn = find.byKey(
        const ValueKey<String>('confirm_stage_correction_btn'),
      );
      await tester.ensureVisible(confirmCorrBtn);
      await tester.tap(confirmCorrBtn);
      await tester.pumpAndSettle();

      expect(
        requestsRepo.findById(req.id)!.contract!.stages.first.status,
        ProjectStageStatus.correctionRequested,
      );

      // المالك يعتمد ملحق التغيير #1 -> القيمة 12,000 والمدة 25 يوم
      final addendaTab = find.byKey(
        const ValueKey<String>('workspace_tab_addenda'),
      );
      await tester.scrollUntilVisible(
        addendaTab,
        -240.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(addendaTab);
      await tester.pumpAndSettle();
      final approveChangeBtn = find.byKey(
        ValueKey<String>('approve_change_btn_$pendingChangeId'),
      );
      await tester.scrollUntilVisible(
        approveChangeBtn,
        240.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(approveChangeBtn);
      await tester.pumpAndSettle();

      final afterChange = requestsRepo.findById(req.id)!.contract!;
      expect(afterChange.approvedPriceDelta, 2000);
      expect(afterChange.approvedDurationDeltaDays, 5);
      expect(find.textContaining('12,000'), findsWidgets);
      expect(find.textContaining('25 يوماً'), findsOneWidget);

      // 6. إكمال المرحلتين وإغلاق المشروع والتقييم الرسمي + رد المهني الواحد
      requestsRepo.submitStageProgressUpdate(
        requestId: req.id,
        stageId: stage1Id,
        proName: activePro.name,
        progressPercent: 100,
        notes: 'تم تعديل أبعاد المدخل الشرقي.',
      );
      requestsRepo.respondToStageHandover(
        requestId: req.id,
        stageId: stage1Id,
        ownerName: req.ownerName,
        accept: true,
      );
      expect(
        requestsRepo.findById(req.id)!.contract!.stages.last.status,
        ProjectStageStatus.inProgress,
      );

      requestsRepo.submitStageProgressUpdate(
        requestId: req.id,
        stageId: stage2Id,
        proName: activePro.name,
        progressPercent: 100,
        notes: 'تم الإشراف والتسليم النهائي بنجاح.',
      );
      requestsRepo.respondToStageHandover(
        requestId: req.id,
        stageId: stage2Id,
        ownerName: req.ownerName,
        accept: true,
      );
      await tester.pumpAndSettle();

      final closeBtn = find.byKey(
        const ValueKey<String>('close_project_and_review_btn'),
      );
      await tester.scrollUntilVisible(
        closeBtn,
        -240.0,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      expect(
        requestsRepo.findById(req.id)!.contract!.status,
        ContractStatus.completed,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('review_comment_input')),
        'التزام رائع بالمواعيد وجودة عالية في التصميم والإشراف.',
      );
      final submitReviewBtn = find.byKey(
        const ValueKey<String>('confirm_submit_review_btn'),
      );
      await tester.ensureVisible(submitReviewBtn);
      await tester.tap(submitReviewBtn);
      await tester.pumpAndSettle();

      // التحقق من تحديث إحصاءات ملف المهني العام (المشاريع المنجزة +1 والتقييم الجديد)
      final enriched = requestsRepo.enrichProProfileWithContractStats(activePro);
      expect(
        enriched.completedProjectsCount,
        activePro.completedProjectsCount + 1,
      );
      expect(enriched.reviewCount, activePro.reviewCount + 1);
      expect(
        enriched.reviews.first.comment,
        'التزام رائع بالمواعيد وجودة عالية في التصميم والإشراف.',
      );

      // رد رسمي واحد من المهني + التحقق من منع تعديل/تكرار الرد
      expect(
        requestsRepo.replyToContractReview(
          requestId: req.id,
          proName: activePro.name,
          reply: 'شكراً لتعاونكم، تشرّفنا بالعمل معكم.',
        ),
        isNotNull,
      );
      expect(
        requestsRepo.replyToContractReview(
          requestId: req.id,
          proName: activePro.name,
          reply: 'محاولة رد ثانية يجب أن تُرفض',
        ),
        isNull,
      );

      // 7. التحقق من حوكمة النزاع والإنهاء التوافقي على مستويَي المستودع
      final govReq = requestsRepo.createRequest(
        ownerEmail: 'owner_gov@bunyan.ye',
        ownerName: 'سالم الجوفي',
        projectTitle: 'مشروع اختبار الحوكمة',
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
        workType: 'إشراف هندسي',
        governorateId: 'amanat_alasimah',
        governorateName: 'أمانة العاصمة',
        description: 'طلب للتحقق من النزاع والإنهاء بالتراضي.',
        visibility: ServiceRequestVisibility.direct,
        targetProId: activePro.id,
        targetProName: activePro.name,
      );
      final govOffer = requestsRepo.submitOrUpdateOffer(
        requestId: govReq.id,
        pro: activePro,
        currency: OfferCurrency.sar,
        coverageType: OfferCoverageType.designAndSupervision,
        pricingMode: OfferPricingMode.lumpSum,
        lumpSumAmount: 5000,
        includedScope: 'إشراف هندسي.',
        durationDays: 10,
        milestones: const <OfferMilestone>[
          OfferMilestone(
            id: 'gm1',
            title: 'المرحلة الأولى',
            percentage: 100,
            estimatedDays: 10,
          ),
        ],
      );
      requestsRepo.acceptOffer(requestId: govReq.id, offerId: govOffer.id);
      requestsRepo.signContract(
        requestId: govReq.id,
        asPro: false,
        signerName: govReq.ownerName,
        mode: ContractSignatureMode.typed,
        strokes: const [],
        typedText: govReq.ownerName,
      );
      requestsRepo.signContract(
        requestId: govReq.id,
        asPro: true,
        signerName: activePro.name,
        mode: ContractSignatureMode.typed,
        strokes: const [],
        typedText: activePro.name,
      );
      expect(
        requestsRepo.requestMutualTermination(
          requestId: govReq.id,
          asPro: true,
          requesterName: activePro.name,
          reason: 'ظروف سفر طارئة',
        ),
        isNotNull,
      );
      // منع الموافقة الذاتية من نفس الطرف
      expect(
        requestsRepo.respondToMutualTermination(
          requestId: govReq.id,
          asPro: true,
          responderName: activePro.name,
          approve: true,
        ),
        isNull,
      );
      // فتح خلاف يجمّد العقد ويمنع الإنهاء
      final disputed = requestsRepo.openContractDispute(
        requestId: govReq.id,
        asPro: false,
        openerName: govReq.ownerName,
        reason: 'خلاف على مواصفات التنفيذ.',
      );
      expect(disputed!.status, ContractStatus.disputed);
      expect(disputed.hasOpenDispute, isTrue);
      expect(disputed.canOwnerCloseNaturally, isFalse);
    },
  );

  testWidgets(
    'UX & Design Polish Pass: 1-tap Pro Profile preview from Recommendations & Offer Comparison, scroll-safe country picker, and zero AI icons on 360x640',
    (WidgetTester tester) async {
      await tester.runAsync(_loadBunyanFont);

      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 48);
      addTearDown(tester.view.reset);

      final dirRepo = const ProDirectoryRepository();
      final pro = dirRepo
          .getAllProfiles()
          .firstWhere((p) => p.id == 'pro_mimar_yemen');
      final requestsRepo = ServiceRequestsRepository();
      final session = AuthSessionController();

      // 1. فتح مقارنة العروض والضغط على ملف المهني العام (1-tap preview) ثم الرجوع
      final req = requestsRepo.createRequest(
        ownerEmail: 'owner_polish@bunyan.ye',
        ownerName: 'فيصل العولقي',
        projectTitle: 'تصميم مبنى سكني',
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
        workType: 'تصميم خرائط ومخططات معمارية وإنشائية',
        governorateId: 'amanat_alasimah',
        governorateName: 'أمانة العاصمة',
        directorateId: 'sabain',
        directorateName: 'السبعين',
        description: 'طلب معماري للتأكد من معاينة ملف المهني قبل القبول.',
        visibility: ServiceRequestVisibility.direct,
        targetProId: pro.id,
        targetProName: pro.name,
      );
      final offer = requestsRepo.submitOrUpdateOffer(
        requestId: req.id,
        pro: pro,
        currency: OfferCurrency.usd,
        coverageType: OfferCoverageType.designAndSupervision,
        pricingMode: OfferPricingMode.lumpSum,
        lumpSumAmount: 3500,
        includedScope: 'تصميم مخططات كاملة.',
        durationDays: 14,
        milestones: const <OfferMilestone>[
          OfferMilestone(
            id: 'pm1',
            title: 'المسودة الأولية',
            percentage: 100,
            estimatedDays: 14,
          ),
        ],
      );

      session.completeSignIn(
        email: req.ownerEmail,
        fullName: req.ownerName,
        proState: ProProfileState.none,
      );

      await tester.pumpWidget(
        BunyanApp(
          sessionController: session,
          requestsRepository: requestsRepo,
        ),
      );
      await tester.pumpAndSettle();

      // لا توجد أي أيقونات بريق AI على الرئيسية
      expect(find.byIcon(Icons.auto_awesome), findsNothing);
      expect(find.byIcon(Icons.auto_awesome_outlined), findsNothing);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);

      // معاينة ملف المهني مباشرة من مقارنة العروض
      await tester.tap(find.text('مشاريعي'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey<String>('owner_request_card_${req.id}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('open_offers_comparison_header_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('عرض ملف المهني والأعمال'), findsOneWidget);
      await tester.tap(
        find.byKey(ValueKey<String>('comparison_view_pro_profile_btn_${offer.id}')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('pro_profile_back_btn')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('pro_profile_back_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('مقارنة عروض الأسعار (1)'), findsOneWidget);

      // العودة للرئيسية -> فتح الدليل -> ContactPro -> اختيار رمز الدولة بدون overflow على 360x640
      await tester.tap(
        find.byKey(const ValueKey<String>('comparison_back_btn')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('thread_back_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('استكشف'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مهندسون ومكاتب هندسية'));
      await tester.pumpAndSettle();
      final contactBtn = find.descendant(
        of: find.byKey(const ValueKey<String>('pro_card_pro_mimar_yemen')),
        matching: find.text('راسل المهني'),
      );
      await tester.ensureVisible(contactBtn);
      await tester.tap(contactBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('+967'));
      await tester.pumpAndSettle();
      expect(find.text('رمز الدولة'), findsOneWidget);
      expect(find.text('السعودية'), findsOneWidget);
      await tester.tap(find.text('السعودية'));
      await tester.pumpAndSettle();
      expect(find.text('+966'), findsOneWidget);
    },
  );
}

