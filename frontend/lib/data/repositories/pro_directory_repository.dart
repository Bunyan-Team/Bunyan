import '../../domain/models/directory_pro_profile.dart';
import '../../domain/models/yemen_location.dart';

/// مستودع ملفات المهنيين في الدليل العام والملف التفصيلي (الشاشتان 06 و 07)
/// مزوّد بألبومات مشاريع منفّذة ومراجعات عملاء وردود مهنيين واقعية في السوق اليمني.
class ProDirectoryRepository {
  const ProDirectoryRepository();

  List<DirectoryProProfile> getAllProfiles() {
    return const [
      // 1. هندسة ومكاتب هندسية — يغطي كامل أمانة العاصمة ومحافظة صنعاء
      DirectoryProProfile(
        id: 'pro_mimar_yemen',
        name: 'مكتب معمار اليمن للاستشارات الهندسية',
        categoryId: 'engineering',
        categoryTitle: 'هندسة ومكاتب هندسية',
        foundedYear: 2014,
        servicesProvided: [
          'تصميم مخططات معمارية وإنشائية',
          'إشراف هندسي ميداني على التنفيذ',
          'حصر كميات ومواصفات فنية',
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
            'مكتب استشاري هندسي متخصص في التصميم المعماري الذي يجمع الأصالة اليمنية بالوظيفة العصرية، مع إعداد المخططات الإنشائية التنفيذية الدقيقة، جداول الكميات والمواصفات، والإشراف الهندسي الميداني المرحلي لضمان جودة التنفيذ ومطابقته للمخططات المعتمدة.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_mimar_1',
            title: 'تصميم وإشراف فيلا سكنية بحجر الواجهات',
            locationLabel: 'حدة، السبعين',
            workType: 'تصميم مخططات معمارية وإنشائية',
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
            workType: 'إشراف هندسي ميداني على التنفيذ',
            photos: [
              'assets/images/pro_cover_2.jpg',
              'assets/images/cat_engineering.jpg',
            ],
            declaredPhotoCount: 8,
            summary:
                'تطوير الفراغات المعيشية واستغلال الإضاءة الطبيعية مع متابعة استلام مراحل التشطيب.',
          ),
          ProPortfolioAlbum(
            id: 'alb_mimar_3',
            title: 'مخططات إنشائية لمبنى تجاري سكني',
            locationLabel: 'بيت بوس، سنحان',
            workType: 'حصر كميات ومواصفات فنية',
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
            projectContext: 'تصميم مخططات معمارية وإنشائية • السبعين',
            rating: 5.0,
            dateLabel: 'نوفمبر 2026',
            comment:
                'تعامل راقٍ ودقة عالية في فهم احتياجات الأسرة وتوزيع الغرف. سلّمونا المخططات المعمارية والإنشائية وحصر الكميات في الموعد المحدد في العقد، ووفّر علينا حصر الكميات الكثير من الهدر أثناء التنفيذ.',
            proReply:
                'تشرّفنا بخدمتكم أستاذ خالد، ونسعد دائماً بأن تكون مخططاتنا أساساً متيناً وواضحاً لمشروعكم المبارك.',
            proReplyDate: 'نوفمبر 2026',
          ),
          ProClientReview(
            id: 'rev_mimar_2',
            clientName: 'نبيل محمد الشامي',
            projectContext: 'إشراف هندسي ميداني • سنحان',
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

      // 2. مقاولات وشركات — يغطي كامل أمانة العاصمة
      DirectoryProProfile(
        id: 'pro_alrawasi',
        name: 'شركة الرواسي للمقاولات والإنشاءات',
        categoryId: 'contracting',
        categoryTitle: 'مقاولات وشركات',
        foundedYear: 2012,
        servicesProvided: [
          'بناء عظم أو تسليم مفتاح',
          'ترميم وتوسعة مبنى سكني',
          'إصلاح تسربات الأسطح والعزل المائي',
          'تشطيبات متكاملة للواجهات والداخل',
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
            'شركة مقاولات عامة متخصصة في تنفيذ المباني السكنية والتجارية (عظم وتسليم مفتاح)، وأعمال العزل المائي والحراري للأسطح والخزانات، وترميم وتوسعة المنازل القائمة تحت إشراف طاقم هندسي وفني متكامل مع الالتزام التام بمراحل وجداول التسليم التعاقدية.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_rawasi_1',
            title: 'بناء وتشطيب فيلا سكنية حديثة تسليم مفتاح',
            locationLabel: 'حدة، السبعين',
            workType: 'بناء عظم أو تسليم مفتاح',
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
            workType: 'إصلاح تسربات الأسطح والعزل المائي',
            photos: [
              'assets/images/cat_contracting.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 9,
            summary:
                'إزالة الطبقات المتضررة، تنفيذ ميول خرسانة الرغوة، وعزل لفائف البيتومين المسلح مع اختبار الغمر بالماء.',
          ),
          ProPortfolioAlbum(
            id: 'alb_rawasi_3',
            title: 'ترميم وتجديد طابق سكني متكامل',
            locationLabel: 'الصافية، أمانة العاصمة',
            workType: 'ترميم وتوسعة مبنى سكني',
            photos: [
              'assets/images/pro_cover_2.jpg',
              'assets/images/cat_finishing.jpg',
            ],
            declaredPhotoCount: 11,
            summary:
                'تحديث شبكات السباكة والكهرباء وأعمال اللياسة والبورسلان والدهانات الداخلية.',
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
                'التزام ممتاز ببنود العقد وجودة المواد المتفق عليها. أعجبني جداً توثيقهم لكل مرحلة بالصور قبل طلب الاستلام، وتجاوب المهندس المشرف مع كل ملاحظاتنا أولاً بأول حتى اكتمل العمل على خير وجه.',
            proReply:
                'بارك الله لكم في منزلكم أستاذ صالح، سررنا جداً بثقتكم وتعاونكم المثمر في جميع مراحل المشروع.',
            proReplyDate: 'نوفمبر 2026',
          ),
          ProClientReview(
            id: 'rev_rawasi_2',
            clientName: 'فؤاد قاسم الحكيمي',
            projectContext: 'إصلاح تسربات الأسطح والعزل المائي • معين',
            rating: 4.8,
            dateLabel: 'سبتمبر 2026',
            comment:
                'كان لدينا تسرب مزمن في السطح بعد الأمطار، قام فريق الرواسي بمعالجة الميول والعزل واختبار السطح بالماء لمدة 48 ساعة قبل التسليم. عمل متقن ونظيف.',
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
        categoryTitle: 'مقاولات وشركات',
        foundedYear: 2017,
        servicesProvided: [
          'إصلاح تسربات الأسطح والعزل المائي',
          'ترميم وتوسعة مبنى سكني',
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
            'مؤسسة متخصصة في أنظمة العزل المائي والحراري لمعالجة تسربات الأسطح والخزانات الأرضية والعلوية، إضافة إلى ترميم المنازل القائمة وتقوية العناصر الإنشائية المتضررة من الرطوبة في سنحان والسبعين والوحدة.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_sarh_1',
            title: 'عزل سطح فيلا ومعالجة فواصل التمدد',
            locationLabel: 'بيت بوس، سنحان / السبعين',
            workType: 'إصلاح تسربات الأسطح والعزل المائي',
            photos: [
              'assets/images/cat_finishing.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 7,
            summary:
                'معالجة الشقوق الشعرية وتنفيذ عزل إيبوكسي وبولي يوريثان مقاوم للأشعة والأمطار.',
          ),
          ProPortfolioAlbum(
            id: 'alb_sarh_2',
            title: 'ترميم واجهة وتوسعة ملحق علوي',
            locationLabel: 'شارع الجزائر، الوحدة',
            workType: 'ترميم وتوسعة مبنى سكني',
            photos: [
              'assets/images/cat_supervision.jpg',
              'assets/images/cat_finishing.jpg',
            ],
            declaredPhotoCount: 6,
            summary:
                'ترميم الواجهة الحجرية وإضافة ملحق علوي مع عزل متكامل للسقف الجديد.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_sarh_1',
            clientName: 'عبدالملك يحيى السريحي',
            projectContext: 'إصلاح تسربات الأسطح والعزل المائي • السبعين',
            rating: 4.8,
            dateLabel: 'أكتوبر 2026',
            comment:
                'رغم أن مكتبهم في بيت بوس إلا أنهم حضروا للمعاينة في السبعين في نفس اليوم وقدّموا عرض سعر مفصل بالمواد وسماكة العزل، وأنهوا العمل في 5 أيام كما في العقد.',
            proReply:
                'شكراً جزيلاً لثقتكم أستاذ عبدالملك، مديريتا السبعين والوحدة ضمن نطاق عملنا اليومي ونسعد دوماً بخدمتكم.',
            proReplyDate: 'أكتوبر 2026',
          ),
        ],
        isVerified: true,
        rating: 4.7,
        reviewCount: 19,
      ),

      // 4. مقاول يغطي مديرية «معين» والثورة فقط
      DirectoryProProfile(
        id: 'pro_maeen_builders',
        name: 'مؤسسة البنيان المتين للمقاولات',
        categoryId: 'contracting',
        categoryTitle: 'مقاولات وشركات',
        foundedYear: 2019,
        servicesProvided: [
          'بناء عظم أو تسليم مفتاح',
          'تشطيبات متكاملة للواجهات والداخل',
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
            'تنفيذ أعمال العظم الخرساني والتشطيبات السكنية في مديريتي معين والثورة بإشراف مباشر ودقة في المواعيد.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_matin_1',
            title: 'تنفيذ هيكل خرساني لمبنى سكني من 4 طوابق',
            locationLabel: 'السنينة، معين',
            workType: 'بناء عظم أو تسليم مفتاح',
            photos: [
              'assets/images/cat_contracting.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 10,
            summary: 'تنفيذ القواعد والرقاب والأعمدة والأسقف الهوردي وفق المخططات الهندسية.',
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

      // 5. حرفيون — سباكة وكهرباء وتشطيبات
      DirectoryProProfile(
        id: 'pro_crafts_alkhabir',
        name: 'فريق الخبير للتمديدات الصحية والكهربائية',
        categoryId: 'craftsmen',
        categoryTitle: 'حرفيون',
        foundedYear: 2015,
        servicesProvided: [
          'أعمال السباكة والتمديدات الصحية',
          'تأسيس وصيانة الكهرباء المنزلية',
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
            'تنفيذ تأسيسات السباكة الحرارية والكهرباء الحديثة ومنظومات الطاقة الشمسية المنزلية للفلل والشقق مع فحص الضغط قبل التبليط.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_khabir_1',
            title: 'تأسيس شبكة كهرباء ولوحات توزيع لفيلا سكنية',
            locationLabel: 'الصافية، أمانة العاصمة',
            workType: 'تأسيس وصيانة الكهرباء المنزلية',
            photos: [
              'assets/images/cat_MEP.jpg',
              'assets/images/cat_craftsmen.jpg',
            ],
            declaredPhotoCount: 8,
            summary: 'تمديد القواطع الرئيسية والفرعية وتأريض المنظومة بأعلى معايير السلامة.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_khabir_1',
            clientName: 'ياسر أحمد المقطري',
            projectContext: 'تأسيس سباكة وكهرباء • الوحدة',
            rating: 5.0,
            dateLabel: 'نوفمبر 2026',
            comment: 'دقة ممتازة في التمديدات وترتيب الطبلونات واختبار ضغط مواسير المياه.',
          ),
        ],
        isVerified: true,
        rating: 4.9,
        reviewCount: 46,
      ),

      // 6. ملف مهني جديد مؤهل بدون أعمال سابقة أو تقييمات بعد
      DirectoryProProfile(
        id: 'pro_new_dar_arch',
        name: 'مكتب دار الأصالة للتصميم والإشراف',
        categoryId: 'engineering',
        categoryTitle: 'هندسة ومكاتب هندسية',
        foundedYear: 2023,
        servicesProvided: [
          'تصميم مخططات معمارية وإنشائية',
          'فحص وتقييم هندسي لمبنى قائم',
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
            'مكتب هندسي متخصص في التصميم المعماري الاقتصادي المدروس وفحص وتقييم سلامة المباني القائمة قبل الشراء أو التعلية.',
        isVerified: true,
        rating: null,
        reviewCount: 0,
      ),

      // 7. توريد مواد — حديد وإسمنت وأحجار بناء
      DirectoryProProfile(
        id: 'pro_materials_alwafa',
        name: 'شركة الوفاء لتوريد مواد البناء والأحجار',
        categoryId: 'materials',
        categoryTitle: 'توريد مواد',
        foundedYear: 2010,
        servicesProvided: [
          'توريد حديد تسليح وإسمنت وخرسانة',
          'توريد أحجار بناء وبلك وياجور',
          'توريد بلاط ورخام وأخشاب بناء',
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
            'توريد مباشر وموثوق لحديد التسليح والإسمنت وأحجار الواجهات اليمنية والرخام إلى مواقع المشاريع السكنية والتجارية بالكميات والمواصفات المعتمدة.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_wafa_1',
            title: 'توريد حديد تسليح وأحجار واجهات لمجمع سكني',
            locationLabel: 'شارع الستين، السبعين',
            workType: 'توريد حديد تسليح وإسمنت وخرسانة',
            photos: [
              'assets/images/cat_materials.jpg',
              'assets/images/cat_supervision.jpg',
            ],
            declaredPhotoCount: 6,
            summary: 'توريد مرحلي منتظم للحديد المجدول وأحجار الواجهات المنشورة مع شهادات المطابقة.',
          ),
        ],
        reviews: [
          ProClientReview(
            id: 'rev_wafa_1',
            clientName: 'إبراهيم لطف الجنداري',
            projectContext: 'توريد حديد وإسمنت • السبعين',
            rating: 4.8,
            dateLabel: 'أكتوبر 2026',
            comment: 'التزام بالمقاسات والأوزان المتفق عليها وتوصيل الدفعات للموقع في مواعيدها.',
          ),
        ],
        isVerified: true,
        rating: 4.8,
        reviewCount: 34,
      ),

      // 8. مكتب هندسي ومقاولات في عدن
      DirectoryProProfile(
        id: 'pro_aden_coast',
        name: 'مكتب الساحل الهندسي للتصميم والمقاولات',
        categoryId: 'engineering',
        categoryTitle: 'هندسة ومكاتب هندسية',
        foundedYear: 2016,
        servicesProvided: [
          'تصميم مخططات معمارية وإنشائية',
          'إشراف هندسي ميداني على التنفيذ',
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
            'استشارات هندسية وتصميم معماري وإنشائي مقاوم للرطوبة والأملاح الساحلية مع إشراف ميداني في كافة مديريات عدن.',
        albums: [
          ProPortfolioAlbum(
            id: 'alb_aden_1',
            title: 'تصميم وإشراف فيلا ساحلية حديثة',
            locationLabel: 'خور مكسر، عدن',
            workType: 'تصميم مخططات معمارية وإنشائية',
            photos: [
              'assets/images/pro_cover_2.jpg',
              'assets/images/cat_engineering.jpg',
            ],
            declaredPhotoCount: 9,
            summary: 'معالجات معمارية للتهوية الطبيعية وعزل القواعد والخرسانة ضد الرطوبة الساحلية.',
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
