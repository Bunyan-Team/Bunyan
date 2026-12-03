import '../../domain/models/directory_pro_profile.dart';
import '../../domain/models/yemen_location.dart';

/// مستودع ملفات المهنيين في الدليل العام والملف التفصيلي (الشاشتان 06 و 07)
/// مزوّد بتخصصات ومهن السوق اليمني، ألبومات مشاريع منفّذة، ومراجعات موثّقة.
class ProDirectoryRepository {
  const ProDirectoryRepository();

  List<DirectoryProProfile> getAllProfiles() {
    return const [
      // 1. مهندسون ومكاتب هندسية — يغطي كامل أمانة العاصمة ومحافظة صنعاء
      DirectoryProProfile(
        id: 'pro_mimar_yemen',
        name: 'مكتب معمار اليمن للاستشارات الهندسية',
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
        foundedYear: 2014,
        servicesProvided: [
          'تصميم خرائط ومخططات معمارية وإنشائية',
          'إشراف هندسي ومتابعة البناء في الموقع',
          'حصر كميات وحساب تكلفة البناء',
          'تصميم داخلي وديكور وتنسيق مجالس وواجهات',
        ],
        headquarters: 'أمانة العاصمة — حدة (السبعين)',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            coversEntireGovernorate: true,
          ),
          'sanaa_gov': GovernorateCoverage(
            governorateId: 'sanaa_gov',
            governorateName: 'محافظة صنعاء',
            directorateIds: {'sanhan', 'hamdan'},
          ),
        },
        portfolioAssets: [
          'assets/images/cat_engineering.jpg',
          'assets/images/pro_cover_2.jpg',
          'assets/images/pro_cover_1.jpg',
        ],
        yearsExperience: 12,
        completedProjectsCount: 29,
        bio:
            'مكتب استشاري هندسي متخصص في تصميم خرائط البيوت والعمارات بالهوية اليمنية، وإعداد المخططات الإنشائية الدقيقة وجداول الكميات، والإشراف الهندسي الميداني مع تقارير مصوّرة للمغتربين.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_mimar_1',
            title: 'تصميم وإشراف فيلا سكنية بحجر الواجهات',
            locationLabel: 'حدة، السبعين',
            workType: 'تصميم خرائط ومخططات معمارية وإنشائية',
            photos: [
              'assets/images/pro_cover_1.jpg',
              'assets/images/cat_engineering.jpg',
              'assets/images/pro_cover_2.jpg',
            ],
            declaredPhotoCount: 12,
            summary:
                'إعداد المخططات المعمارية والإنشائية وحصر الكميات مع إشراف هندسي على مراحل العظم والتشطيب.',
          ),
          ProPortfolioAlbum(
            id: 'alb_mimar_2',
            title: 'إعادة توزيع داخلي وإشراف شقة عائلية',
            locationLabel: 'الأصبحي، السبعين',
            workType: 'إشراف هندسي ومتابعة البناء في الموقع',
            photos: [
              'assets/images/pro_cover_2.jpg',
              'assets/images/cat_engineering.jpg',
            ],
            declaredPhotoCount: 8,
            summary:
                'تطوير الفراغات المعيشية والمجالس مع متابعة استلام مراحل التشطيب.',
          ),
          ProPortfolioAlbum(
            id: 'alb_mimar_3',
            title: 'مخططات إنشائية وحساب تكلفة مبنى تجاري سكني',
            locationLabel: 'بيت بوس، سنحان',
            workType: 'حصر كميات وحساب تكلفة البناء',
            photos: [
              'assets/images/cat_engineering.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 9,
            summary:
                'تصميم القواعد والأعمدة والأسقف مع جدول حصر كميات تفصيلي للحديد والخرسانة.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_mimar_1',
            clientName: 'خالد عبدالرحمن المتوكل',
            projectContext: 'تصميم خرائط ومخططات • السبعين',
            rating: 5.0,
            dateLabel: 'نوفمبر 2026',
            comment:
                'تعامل راقٍ ودقة عالية في فهم احتياجات الأسرة وتوزيع الغرف. سلّمونا الخرائط وحصر الكميات في الموعد المحدد في العقد، ووفّر علينا الكثير من الهدر أثناء التنفيذ.',
            proReply:
                'تشرّفنا بخدمتكم أستاذ خالد، ونسعد دائماً بأن تكون مخططاتنا أساساً متيناً وواضحاً لمشروعكم المبارك.',
            proReplyDate: 'نوفمبر 2026',
          ),
          ProClientReview(
            id: 'rev_mimar_2',
            clientName: 'نبيل محمد الشامي',
            projectContext: 'إشراف هندسي في الموقع • سنحان',
            rating: 4.9,
            dateLabel: 'أكتوبر 2026',
            comment:
                'متابعة ميدانية ممتازة عند استلام تسليح الأسقف والصب، مع تقارير مصوّرة واضحة لكل مرحلة عبر المنصة.',
          ),
        ],
        isVerified: true,
        rating: 4.9,
        reviewCount: 38,
      ),

      // 2. مقاولون وشركات بناء — يغطي كامل أمانة العاصمة
      DirectoryProProfile(
        id: 'pro_alrawasi',
        name: 'شركة الرواسي للمقاولات والإنشاءات',
        categoryId: 'contracting',
        categoryTitle: 'مقاولون وشركات بناء',
        foundedYear: 2012,
        servicesProvided: [
          'مقاول بناء عظم (قواعد وأعمدة وأسقف)',
          'مقاول تسليم مفتاح (بناء كامل مع التشطيب)',
          'ترميم بيوت وبناء ملحق أو دور إضافي (تعلية وطيرمانة)',
          'عزل أسطح وخزانات وإصلاح تسربات المياه',
          'تشطيبات كاملة للشقق والفلل والواجهات',
        ],
        headquarters: 'أمانة العاصمة — الأصبحي (السبعين)',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            coversEntireGovernorate: true,
          ),
        },
        portfolioAssets: [
          'assets/images/pro_cover_1.jpg',
          'assets/images/cat_contracting.jpg',
          'assets/images/pro_cover_2.jpg',
        ],
        yearsExperience: 14,
        completedProjectsCount: 44,
        bio:
            'شركة مقاولات عامة متخصصة في بناء العظم والتسليم المفتاح للبيوت والعمارات، ومعالجة تسربات الأسطح بالرولات والبيتومين، وترميم وتعلية المباني مع التزام كامل بجداول التسليم التعاقدية.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_rawasi_1',
            title: 'بناء وتشطيب فيلا سكنية حديثة تسليم مفتاح',
            locationLabel: 'حدة، السبعين',
            workType: 'مقاول تسليم مفتاح (بناء كامل مع التشطيب)',
            photos: [
              'assets/images/pro_cover_1.jpg',
              'assets/images/pro_cover_2.jpg',
              'assets/images/cat_contracting.jpg',
            ],
            declaredPhotoCount: 15,
            summary:
                'تنفيذ كامل من القواعد والهيكل الخرساني حتى التشطيبات الداخلية والواجهات الحجرية.',
          ),
          ProPortfolioAlbum(
            id: 'alb_rawasi_2',
            title: 'معالجة تسربات وعزل مائي وحراري لسطح منزل',
            locationLabel: 'حي الجامعة، معين',
            workType: 'عزل أسطح وخزانات وإصلاح تسربات المياه',
            photos: [
              'assets/images/cat_contracting.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 9,
            summary:
                'إزالة الطبقات المتضررة، تنفيذ ميول، وعزل لفائف البيتومين المسلح مع اختبار الغمر بالماء.',
          ),
          ProPortfolioAlbum(
            id: 'alb_rawasi_3',
            title: 'ترميم وتجديد طابق سكني وإضافة طيرمانة',
            locationLabel: 'الصافية، أمانة العاصمة',
            workType: 'ترميم بيوت وبناء ملحق أو دور إضافي (تعلية وطيرمانة)',
            photos: [
              'assets/images/pro_cover_2.jpg',
              'assets/images/cat_finishing.jpg',
            ],
            declaredPhotoCount: 11,
            summary:
                'تحديث شبكات السباكة والكهرباء وأعمال التلييس والبلاط والرنج وإضافة ملحق علوي.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_rawasi_1',
            clientName: 'صالح علي الآنسي',
            projectContext: 'بناء عظم وتشطيب واجهات • السبعين',
            rating: 5.0,
            dateLabel: 'نوفمبر 2026',
            comment:
                'التزام ممتاز ببنود العقد وجودة المواد المتفق عليها. أعجبني جداً توثيقهم لكل مرحلة بالصور قبل طلب الاستلام، وتجاوب المهندس المشرف مع كل ملاحظاتنا أولاً بأول.',
            proReply:
                'بارك الله لكم في منزلكم أستاذ صالح، سررنا جداً بثقتكم وتعاونكم المثمر في جميع مراحل المشروع.',
            proReplyDate: 'نوفمبر 2026',
          ),
          ProClientReview(
            id: 'rev_rawasi_2',
            clientName: 'فؤاد قاسم الحكيمي',
            projectContext: 'عزل أسطح وإصلاح تسربات • معين',
            rating: 4.8,
            dateLabel: 'سبتمبر 2026',
            comment:
                'كان لدينا خرير وتسرب مزمن في السطح بعد الأمطار، قام فريق الرواسي بالعزل واختبار السطح بالماء لمدة 48 ساعة قبل التسليم.',
          ),
        ],
        isVerified: true,
        rating: 4.8,
        reviewCount: 51,
      ),

      // 3. مقاول مقره في محافظة صنعاء (سنحان) لكنه يغطي السبعين والوحدة في أمانة العاصمة!
      DirectoryProProfile(
        id: 'pro_sanhan_waterproofing',
        name: 'مؤسسة الصرح الحديث للعزل والترميم',
        categoryId: 'contracting',
        categoryTitle: 'مقاولون وشركات بناء',
        foundedYear: 2017,
        servicesProvided: [
          'عزل أسطح وخزانات وإصلاح تسربات المياه',
          'ترميم بيوت وبناء ملحق أو دور إضافي (تعلية وطيرمانة)',
          'بناء أسوار وأحواش وخزانات أرضية وبيارات',
        ],
        headquarters: 'محافظة صنعاء — سنحان (بيت بوس)',
        coverages: {
          'sanaa_gov': GovernorateCoverage(
            governorateId: 'sanaa_gov',
            governorateName: 'محافظة صنعاء',
            directorateIds: {'sanhan'},
          ),
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            directorateIds: {'sabain', 'wahdah'},
          ),
        },
        portfolioAssets: [
          'assets/images/cat_finishing.jpg',
          'assets/images/cat_supervision.jpg',
        ],
        yearsExperience: 9,
        completedProjectsCount: 21,
        bio:
            'مؤسسة متخصصة في عزل الأسطح والخزانات بالبيتومين والفوم ومنع التسربات والخرير، وترميم المنازل وبناء الملاحق والطيرمانات والأسوار في سنحان والسبعين والوحدة.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_sarh_1',
            title: 'عزل سطح فيلا ومعالجة فواصل التمدد',
            locationLabel: 'بيت بوس، سنحان / السبعين',
            workType: 'عزل أسطح وخزانات وإصلاح تسربات المياه',
            photos: [
              'assets/images/cat_finishing.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 7,
            summary:
                'معالجة الشقوق وتنفيذ عزل إيبوكسي وبولي يوريثان مقاوم للأشعة والأمطار.',
          ),
          ProPortfolioAlbum(
            id: 'alb_sarh_2',
            title: 'ترميم واجهة وبناء طيرمانة وملحق علوي',
            locationLabel: 'شارع الجزائر، الوحدة',
            workType: 'ترميم بيوت وبناء ملحق أو دور إضافي (تعلية وطيرمانة)',
            photos: [
              'assets/images/cat_supervision.jpg',
              'assets/images/cat_finishing.jpg',
            ],
            declaredPhotoCount: 6,
            summary:
                'ترميم الواجهة الحجرية وإضافة طيرمانة علوية مع عزل متكامل للسقف الجديد.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_sarh_1',
            clientName: 'عبدالملك يحيى السريحي',
            projectContext: 'عزل أسطح وتسربات • السبعين',
            rating: 4.8,
            dateLabel: 'أكتوبر 2026',
            comment:
                'رغم أن مكتبهم في بيت بوس إلا أنهم حضروا للمعاينة في السبعين في نفس اليوم وقدّموا عرض سعر مفصل بالمواد وسماكة العزل، وأنهوا العمل في 5 أيام.',
            proReply:
                'شكراً جزيلاً لثقتكم أستاذ عبدالملك، مديريتا السبعين والوحدة ضمن نطاق عملنا اليومي ونسعد دوماً بخدمتكم.',
            proReplyDate: 'أكتوبر 2026',
          ),
        ],
        isVerified: true,
        rating: 4.7,
        reviewCount: 19,
      ),

      // 4. مقاول بناء عظم وحفر قواعد — يغطي معين والثورة
      DirectoryProProfile(
        id: 'pro_maeen_builders',
        name: 'مؤسسة البنيان المتين للمقاولات والحفريات',
        categoryId: 'contracting',
        categoryTitle: 'مقاولون وشركات بناء',
        foundedYear: 2019,
        servicesProvided: [
          'مقاول بناء عظم (قواعد وأعمدة وأسقف)',
          'حفر قواعد وبيارات وتكسير صخر وردم (بوكلين وكمبريسر)',
          'تشطيبات كاملة للشقق والفلل والواجهات',
        ],
        headquarters: 'أمانة العاصمة — السنينة (معين)',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            directorateIds: {'maeen', 'thawrah'},
          ),
        },
        portfolioAssets: [
          'assets/images/cat_contracting.jpg',
          'assets/images/cat_supervision.jpg',
        ],
        yearsExperience: 7,
        completedProjectsCount: 13,
        bio:
            'تنفيذ حفر القواعد والبيارات بالبوكلين والكمبريسر، وبناء العظم الخرساني (قواعد وميدة وأعمدة وهوردي) والتشطيبات السكنية في معين والثورة.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_matin_1',
            title: 'تنفيذ هيكل خرساني لمبنى سكني من 4 طوابق',
            locationLabel: 'السنينة، معين',
            workType: 'مقاول بناء عظم (قواعد وأعمدة وأسقف)',
            photos: [
              'assets/images/cat_contracting.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 10,
            summary:
                'حفر القواعد وتنفيذ الرقاب والأعمدة والأسقف الهوردي وفق المخططات الهندسية.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_matin_1',
            clientName: 'ماجد حمود العريقي',
            projectContext: 'بناء عظم • معين',
            rating: 4.5,
            dateLabel: 'أغسطس 2026',
            comment: 'فريق عمل منظم وأمين في كميات الحديد والخرسانة.',
          ),
        ],
        isVerified: true,
        rating: 4.5,
        reviewCount: 12,
      ),

      // 5. معلمون وحرفيون — سباك وكهربائي وطاقة شمسية
      DirectoryProProfile(
        id: 'pro_crafts_alkhabir',
        name: 'فريق الخبير للسباكة والكهرباء والطاقة الشمسية',
        categoryId: 'craftsmen',
        categoryTitle: 'معلمون وحرفيون',
        foundedYear: 2015,
        servicesProvided: [
          'سباك — تأسيس وصيانة سباكة وحمامات وخزانات',
          'كهربائي منازل وتمديدات ومنظومات طاقة شمسية',
        ],
        headquarters: 'أمانة العاصمة — الصافية',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            directorateIds: {'sabain', 'safiyah', 'wahdah', 'maeen'},
          ),
        },
        portfolioAssets: [
          'assets/images/cat_MEP.jpg',
          'assets/images/cat_craftsmen.jpg',
        ],
        yearsExperience: 11,
        completedProjectsCount: 63,
        bio:
            'معلم سباكة وكهربائي محترف لتأسيس البيبات والمواسير الحراري، تركيب الخزانات والدينموات، تسليك الكهرباء والطبلونات، وتركيب منظومات الطاقة الشمسية والانفرترات.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_khabir_1',
            title: 'تأسيس شبكة كهرباء وسباكة حراري لفيلا سكنية',
            locationLabel: 'الصافية، أمانة العاصمة',
            workType: 'كهربائي منازل وتمديدات ومنظومات طاقة شمسية',
            photos: [
              'assets/images/cat_MEP.jpg',
              'assets/images/cat_craftsmen.jpg',
            ],
            declaredPhotoCount: 8,
            summary:
                'تمديد القواطع الرئيسية والفرعية واختبار ضغط مواسير السباكة قبل التبليط.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_khabir_1',
            clientName: 'ياسر أحمد المقطري',
            projectContext: 'تأسيس سباكة وكهرباء • الوحدة',
            rating: 5.0,
            dateLabel: 'نوفمبر 2026',
            comment:
                'دقة ممتازة في التمديدات وترتيب الطبلونات واختبار ضغط مواسير المياه.',
          ),
        ],
        isVerified: true,
        rating: 4.9,
        reviewCount: 46,
      ),

      // 6. معلمون وحرفيون — موقّص وبنّاء حجر يمني وبلك وبردين وياجور
      DirectoryProProfile(
        id: 'pro_crafts_muwaqqis',
        name: 'المعلّم يحيى الحيمي لتوقيص وبناء الحجر اليمني',
        categoryId: 'craftsmen',
        categoryTitle: 'معلمون وحرفيون',
        foundedYear: 2013,
        servicesProvided: [
          'موقّص وبنّاء حجر واجهات وبلك وياجور',
        ],
        headquarters: 'أمانة العاصمة — شعوب',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            directorateIds: {'shuub', 'sabain', 'azal'},
          ),
          'sanaa_gov': GovernorateCoverage(
            governorateId: 'sanaa_gov',
            governorateName: 'محافظة صنعاء',
            directorateIds: {'sanhan', 'hamdan'},
          ),
        },
        portfolioAssets: [
          'assets/images/cat_craftsmen.jpg',
          'assets/images/pro_cover_1.jpg',
        ],
        yearsExperience: 13,
        completedProjectsCount: 39,
        bio:
            'معلم وموقّص حجر واجهات يمنية (حجر حبش، هراني، أبيض، حجر دق ومشطوف) وبنّاء بلك وبردين وياجور وتكحيل الواجهات الحجرية بإتقان أصيل.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_muwaqqis_1',
            title: 'تلبيس وتوقيص واجهة حجر هراني وحبش لفيلا',
            locationLabel: 'شعوب، أمانة العاصمة',
            workType: 'موقّص وبنّاء حجر واجهات وبلك وياجور',
            photos: [
              'assets/images/cat_craftsmen.jpg',
              'assets/images/pro_cover_1.jpg',
            ],
            declaredPhotoCount: 10,
            summary: 'توقيص الحجر وبناء العقود والمداميك المتساوية مع كحلة الواجهة.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_muwaqqis_1',
            clientName: 'عبدالله صالح الجوفي',
            projectContext: 'بناء وتوقيص حجر واجهة • شعوب',
            rating: 4.9,
            dateLabel: 'أكتوبر 2026',
            comment: 'دقة عالية في ميزان الحجر والزوايا وتخفيض الفاقد من الحجر.',
          ),
        ],
        isVerified: true,
        rating: 4.9,
        reviewCount: 31,
      ),

      // 7. معلمون وحرفيون — مليّس ومقصّر ومبلّط سيراميك وبورسلان ورخام
      DirectoryProProfile(
        id: 'pro_crafts_plaster_tile',
        name: 'المعلّم عبدالكريم الإبي للتلييس والقصارة والبلاط',
        categoryId: 'craftsmen',
        categoryTitle: 'معلمون وحرفيون',
        foundedYear: 2016,
        servicesProvided: [
          'مليّس — أعمال تلييس ولياسة وقصارة داخلية وخارجية',
          'مبلّط — تركيب بلاط وسيراميك وبورسلان ورخام',
        ],
        headquarters: 'أمانة العاصمة — الوحدة',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            directorateIds: {'wahdah', 'sabain', 'maeen', 'safiyah'},
          ),
          'ibb': GovernorateCoverage(
            governorateId: 'ibb',
            governorateName: 'إب',
            coversEntireGovernorate: true,
          ),
        },
        portfolioAssets: [
          'assets/images/cat_finishing.jpg',
          'assets/images/cat_craftsmen.jpg',
        ],
        yearsExperience: 10,
        completedProjectsCount: 48,
        bio:
            'معلم مليّس ومقصّر للمباني بالبؤج والأوتار وطشاش الجدران، وتركيب البلاط والسيراميك والبورسلان والرخام للدرج والحمامات والمطابخ بالليزر.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_plaster_1',
            title: 'تلييس بالبؤج وتبليط بورسلان ورخام درج',
            locationLabel: 'الوحدة، أمانة العاصمة',
            workType: 'مبلّط — تركيب بلاط وسيراميك وبورسلان ورخام',
            photos: [
              'assets/images/cat_finishing.jpg',
            ],
            declaredPhotoCount: 8,
            summary: 'استقامة جدران بالقدة والليزر وتبليط بدون تطبيل أو فروقات.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_plaster_1',
            clientName: 'توفيق محمد الزبيدي',
            projectContext: 'تلييس وقصارة وتبليط • السبعين',
            rating: 4.8,
            dateLabel: 'نوفمبر 2026',
            comment: 'قصارة نظيفة جداً وبلاط موزون بالميلي، يسلّم عمله في الوقت.',
          ),
        ],
        isVerified: true,
        rating: 4.8,
        reviewCount: 27,
      ),

      // 8. معلمون وحرفيون — رنّاق وبوية وجبس وقمريات يمنية
      DirectoryProProfile(
        id: 'pro_crafts_painter_gypsum',
        name: 'ورشة الفن الصنعاني للرنج والجبس والقمريات',
        categoryId: 'craftsmen',
        categoryTitle: 'معلمون وحرفيون',
        foundedYear: 2015,
        servicesProvided: [
          'رنّاق ودهّان — ضرب رنج وبوية ومعجون وديكورات طلاء',
          'معلم جبس وديكورات أسقف وقمريات يمنية',
        ],
        headquarters: 'أمانة العاصمة — صنعاء القديمة',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            directorateIds: {'old_sanaa', 'sabain', 'safiyah', 'thawrah'},
          ),
        },
        portfolioAssets: [
          'assets/images/pro_cover_2.jpg',
          'assets/images/cat_finishing.jpg',
        ],
        yearsExperience: 11,
        completedProjectsCount: 35,
        bio:
            'معلم رنّاق لضرب الرنج والبوية وسحب المعجون والرشات الخارجية، مع معلم جبس وديكورات جبس بورد وأسقف مستعارة وتخريم العقود والقمريات الصنعانية.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_painter_1',
            title: 'رنج مجالس وديكور جبس بورد وقمريات يمنية',
            locationLabel: 'صنعاء القديمة / الصافية',
            workType: 'رنّاق ودهّان — ضرب رنج وبوية ومعجون وديكورات طلاء',
            photos: [
              'assets/images/pro_cover_2.jpg',
              'assets/images/cat_finishing.jpg',
            ],
            declaredPhotoCount: 11,
            summary: 'سحب 3 أوجه معجون ورنج ناعم مطفي مع أسقف جبس وإضاءة مخفية.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_painter_1',
            clientName: 'هشام عبدالغني العاقل',
            projectContext: 'رنج وجبس بورد • الصافية',
            rating: 4.9,
            dateLabel: 'أكتوبر 2026',
            comment: 'رنج ناعم بدون آثار رول ودقة عالية في الجبس والقمريات.',
          ),
        ],
        isVerified: true,
        rating: 4.9,
        reviewCount: 24,
      ),

      // 9. معلمون وحرفيون — نجّار مسلح، نجّار أبواب، حدّاد مسلح، حدّاد أبواب، وألمنيوم
      DirectoryProProfile(
        id: 'pro_crafts_metal_alum_wood',
        name: 'ورشة الإتقان للحدادة والألمنيوم والنجارة',
        categoryId: 'craftsmen',
        categoryTitle: 'معلمون وحرفيون',
        foundedYear: 2014,
        servicesProvided: [
          'نجّار مسلح (شدة خشبية للقواعد والأعمدة والأسقف)',
          'نجّار أبواب وشبابيك وموبيليا وخزائن خشب',
          'حدّاد مسلح (تجهيز وتسليح حديد القواعد والأسقف)',
          'حدّاد أبواب وشبابيك وهناجر ومظلات ودرابزين',
          'معلم ألمنيوم وزجاج — شبابيك ومطابخ وواجهات',
        ],
        headquarters: 'أمانة العاصمة — الثورة',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            directorateIds: {'thawrah', 'maeen', 'sabain', 'tahrir'},
          ),
        },
        portfolioAssets: [
          'assets/images/cat_craftsmen.jpg',
          'assets/images/cat_contracting.jpg',
        ],
        yearsExperience: 12,
        completedProjectsCount: 41,
        bio:
            'طاقم متكامل يضم نجّار وحدّاد مسلح لتجهيز القواعد والأسقف، وورشة تفصيل أبواب وشبابيك الخشب والحديد والهناجر والشينكو وشبابيك ومطابخ الألمنيوم والزجاج.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_metal_1',
            title: 'تفصيل بوابات حديد وشبابيك ألمنيوم دبل جلاس',
            locationLabel: 'الثورة، أمانة العاصمة',
            workType: 'معلم ألمنيوم وزجاج — شبابيك ومطابخ وواجهات',
            photos: [
              'assets/images/cat_craftsmen.jpg',
            ],
            declaredPhotoCount: 7,
            summary: 'تركيب نوافذ ألمنيوم عازلة للصوت والغبار مع درابزين حديد.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_metal_1',
            clientName: 'رضوان محمد الدبعي',
            projectContext: 'ألمنيوم وحدادة • معين',
            rating: 4.7,
            dateLabel: 'سبتمبر 2026',
            comment: 'شبابيك محكمة الإغلاق وبوابة قوية ولحام نظيف.',
          ),
        ],
        isVerified: true,
        rating: 4.7,
        reviewCount: 22,
      ),

      // 10. مهندسون — مكتب مساحة وتمساح أراضي وحصر كميات وفحص مباني
      DirectoryProProfile(
        id: 'pro_eng_surveyor',
        name: 'مكتب الدقة للمساحة وتمساح الأراضي والفحص',
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
        foundedYear: 2018,
        servicesProvided: [
          'مسّاح أراضي وتمساح وتحديد الحدود (باللبنة والمتر)',
          'فحص مبنى جاهز أو قديم قبل الشراء أو التعلية',
          'حصر كميات وحساب تكلفة البناء',
        ],
        headquarters: 'أمانة العاصمة — معين',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            coversEntireGovernorate: true,
          ),
          'sanaa_gov': GovernorateCoverage(
            governorateId: 'sanaa_gov',
            governorateName: 'محافظة صنعاء',
            coversEntireGovernorate: true,
          ),
        },
        portfolioAssets: [
          'assets/images/cat_supervision.jpg',
          'assets/images/cat_engineering.jpg',
        ],
        yearsExperience: 8,
        completedProjectsCount: 33,
        bio:
            'مسّاح أراضي معتمد بأجهزة الرفع المساحي لتمساح الأراضي وتثبيت الحدود باللبنة العشاري والذماري والمتر، إسقاط القواعد، وفحص المباني القائمة وحساب تكلفة البناء.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_surv_1',
            title: 'رفع مساحي وإسقاط قواعد أرض سكنية',
            locationLabel: 'همدان، صنعاء',
            workType: 'مسّاح أراضي وتمساح وتحديد الحدود (باللبنة والمتر)',
            photos: [
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 5,
            summary: 'تحديد الزوايا والحدود طبقاً للبصيرة وإسقاط محاور الأعمدة بدقة.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_surv_1',
            clientName: 'صادق يحيى العزي',
            projectContext: 'تمساح أرض وتحديد حدود • همدان',
            rating: 4.9,
            dateLabel: 'نوفمبر 2026',
            comment: 'حساب دقيق باللبنة العشاري وإسقاط واضح لمواقع القواعد.',
          ),
        ],
        isVerified: true,
        rating: 4.8,
        reviewCount: 20,
      ),

      // 11. مهندسون — ملف جديد مؤهل بدون أعمال سابقة
      DirectoryProProfile(
        id: 'pro_new_dar_arch',
        name: 'مكتب دار الأصالة للتصميم وفحص المباني',
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
        foundedYear: 2023,
        servicesProvided: [
          'تصميم خرائط ومخططات معمارية وإنشائية',
          'فحص مبنى جاهز أو قديم قبل الشراء أو التعلية',
        ],
        headquarters: 'أمانة العاصمة — الوحدة',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            directorateIds: {'wahdah', 'sabain', 'maeen'},
          ),
        },
        portfolioAssets: [],
        albums: [],
        reviews: [],
        yearsExperience: 4,
        completedProjectsCount: 0,
        bio:
            'مكتب هندسي متخصص في تصميم خرائط البيوت الاقتصادية وفحص وتقييم سلامة المباني القائمة قبل الشراء أو إضافة أدوار جديدة.',
        isVerified: true,
        rating: null,
        reviewCount: 0,
      ),

      // 12. مواد البناء والتوريد — حديد وإسمنت وحجر وبلك وأخشاب
      DirectoryProProfile(
        id: 'pro_materials_alwafa',
        name: 'شركة الوفاء لتوريد الحديد والإسمنت والأحجار',
        categoryId: 'materials',
        categoryTitle: 'مواد البناء والتوريد',
        foundedYear: 2010,
        servicesProvided: [
          'توريد حديد تسليح وإسمنت وخرسانة جاهزة',
          'توريد حجر بناء يمني وبلك وبردين وياجور',
          'توريد بلاط وسيراميك وبورسلان ورخام',
          'توريد أخشاب بناء وبليود ومرابيع ومسامير',
        ],
        headquarters: 'أمانة العاصمة — شارع الستين (السبعين)',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            coversEntireGovernorate: true,
          ),
          'sanaa_gov': GovernorateCoverage(
            governorateId: 'sanaa_gov',
            governorateName: 'محافظة صنعاء',
            coversEntireGovernorate: true,
          ),
        },
        portfolioAssets: [
          'assets/images/cat_materials.jpg',
          'assets/images/cat_supervision.jpg',
        ],
        yearsExperience: 16,
        completedProjectsCount: 92,
        bio:
            'توريد مباشر لحديد التسليح والإسمنت والخرسانة الجاهزة وأحجار الواجهات اليمنية (حبش، هراني، أبيض) والبلك والياجور والبليود ومرابيع الخشب للموقع.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_wafa_1',
            title: 'توريد حديد تسليح وأحجار واجهات لمجمع سكني',
            locationLabel: 'شارع الستين، السبعين',
            workType: 'توريد حديد تسليح وإسمنت وخرسانة جاهزة',
            photos: [
              'assets/images/cat_materials.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 6,
            summary:
                'توريد مرحلي منتظم للحديد المجدول وأحجار الواجهات المنشورة مع شهادات المطابقة.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_wafa_1',
            clientName: 'إبراهيم لطف الجنداري',
            projectContext: 'توريد حديد وإسمنت • السبعين',
            rating: 4.8,
            dateLabel: 'أكتوبر 2026',
            comment:
                'التزام بالمقاسات والأوزان المتفق عليها وتوصيل الدفعات للموقع في مواعيدها.',
          ),
        ],
        isVerified: true,
        rating: 4.8,
        reviewCount: 34,
      ),

      // 13. مواد البناء والتوريد — قلابات نيس وكري وبلك وبردين ومواد سباكة وكهرباء ورنج
      DirectoryProProfile(
        id: 'pro_materials_aggregates',
        name: 'مؤسسة الجبل لتوريد النيس والكري والبلك ومواد التشطيب',
        categoryId: 'materials',
        categoryTitle: 'مواد البناء والتوريد',
        foundedYear: 2015,
        servicesProvided: [
          'توريد نيس وكري وحصى ودفان (قلابات للموقع)',
          'توريد حجر بناء يمني وبلك وبردين وياجور',
          'توريد مواد سباكة وخزانات ومواطير مياه',
          'توريد مواد كهرباء وإنارة وألواح طاقة شمسية',
          'توريد رنج ودهانات ومعجون ومواد عزل',
        ],
        headquarters: 'أمانة العاصمة — شملان / معين',
        coverages: {
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            coversEntireGovernorate: true,
          ),
          'taiz': GovernorateCoverage(
            governorateId: 'taiz',
            governorateName: 'تعز',
            coversEntireGovernorate: true,
          ),
          'aden': GovernorateCoverage(
            governorateId: 'aden',
            governorateName: 'عدن',
            coversEntireGovernorate: true,
          ),
        },
        portfolioAssets: [
          'assets/images/cat_materials.jpg',
          'assets/images/cat_MEP.jpg',
        ],
        yearsExperience: 11,
        completedProjectsCount: 54,
        bio:
            'قلابات نيس تلييس وبناء وكري صب ودفان، وبلك وبردين وياجور، مع توريد مواد السباكة والكهرباء والألواح الشمسية والرنج ومواد العزل.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_jabal_1',
            title: 'توريد بلك أوتوماتيك وبردين وقلابات نيس وكري',
            locationLabel: 'شملان، معين',
            workType: 'توريد نيس وكري وحصى ودفان (قلابات للموقع)',
            photos: [
              'assets/images/cat_materials.jpg',
            ],
            declaredPhotoCount: 6,
            summary: 'نيس ناعم مغربل للتلييس وكري صب نظيف وتوريد سريع بالقلاب للموقع.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_jabal_1',
            clientName: 'بشير محمد المخلافي',
            projectContext: 'نيس وكري وبردين • تعز / معين',
            rating: 4.8,
            dateLabel: 'أكتوبر 2026',
            comment: 'نيس نظيف جداً بدون شوائب والتوصيل في نفس اليوم.',
          ),
        ],
        isVerified: true,
        rating: 4.8,
        reviewCount: 29,
      ),

      // 14. مهندسون ومكاتب هندسية — عدن
      DirectoryProProfile(
        id: 'pro_aden_coast',
        name: 'مكتب الساحل الهندسي للتصميم والإشراف',
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
        foundedYear: 2016,
        servicesProvided: [
          'تصميم خرائط ومخططات معمارية وإنشائية',
          'إشراف هندسي ومتابعة البناء في الموقع',
        ],
        headquarters: 'عدن — خور مكسر',
        coverages: {
          'aden': GovernorateCoverage(
            governorateId: 'aden',
            governorateName: 'عدن',
            coversEntireGovernorate: true,
          ),
        },
        portfolioAssets: [
          'assets/images/pro_cover_2.jpg',
          'assets/images/cat_engineering.jpg',
        ],
        yearsExperience: 10,
        completedProjectsCount: 27,
        bio:
            'استشارات هندسية وتصميم خرائط معمارية وإنشائية مقاومة للرطوبة والأملاح الساحلية مع إشراف ميداني في كافة مديريات عدن.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_aden_1',
            title: 'تصميم وإشراف فيلا ساحلية حديثة',
            locationLabel: 'خور مكسر، عدن',
            workType: 'تصميم خرائط ومخططات معمارية وإنشائية',
            photos: [
              'assets/images/pro_cover_2.jpg',
              'assets/images/cat_engineering.jpg',
            ],
            declaredPhotoCount: 9,
            summary:
                'معالجات معمارية للتهوية الطبيعية وعزل القواعد والخرسانة ضد الرطوبة الساحلية.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_aden_1',
            clientName: 'سالم عوض باوزير',
            projectContext: 'تصميم وإشراف • خور مكسر',
            rating: 4.9,
            dateLabel: 'سبتمبر 2026',
            comment: 'خبرة واضحة بظروف البناء في عدن ومتابعة دقيقة لكل تفاصيل التنفيذ.',
          ),
        ],
        isVerified: true,
        rating: 4.8,
        reviewCount: 23,
      ),
    ];
  }
}
