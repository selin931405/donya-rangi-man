import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart' as pdfLib;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'admin_dashboard.dart';

Color _appAccentColor = const Color(0xFF7656A5);
String _appFontFamily = '';
String _appLayoutStyle = 'soft';
final ValueNotifier<int> _appearanceRevision = ValueNotifier<int>(0);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DonyaRangiManApp());
}

String _uiText(String language, String fa, String en, String ar) {
  switch (language) { case 'en': return en; case 'ar': return ar; default: return fa; }
}
const List<String> _libraryCategories = [
  'علمی و آموزشی', 'علمی‌تخیلی', 'ادبیات و رمان', 'عاشقانه', 'تاریخی',
  'معمایی و جنایی', 'فانتزی و ماجراجویی', 'ترسناک و هیجانی',
  'روان‌شناسی و خودشناسی', 'موفقیت و انگیزشی', 'کودک و نوجوان',
  'قصه کودکانه', 'شعر کودکانه', 'ادبیات خارجی', 'شعر و ادبیات کلاسیک',
  'زندگی‌نامه و خاطرات', 'داستان کوتاه', 'طنز و سرگرمی',
];
String _categoryTitle(String category, String language) {
  if (language == 'fa') return category;
  const labels = <String, List<String>>{
    'علمی و آموزشی': ['Science & Learning', 'العلوم والتعلّم'],
    'علمی‌تخیلی': ['Science Fiction', 'الخيال العلمي'],
    'ادبیات و رمان': ['Literature & Novels', 'الأدب والروايات'],
    'عاشقانه': ['Romance', 'رومانسي'], 'تاریخی': ['History', 'تاريخي'],
    'معمایی و جنایی': ['Mystery & Detective', 'غموض وتحقيق'],
    'فانتزی و ماجراجویی': ['Fantasy & Adventure', 'خيال ومغامرة'],
    'ترسناک و هیجانی': ['Thriller', 'إثارة وتشويق'],
    'روان‌شناسی و خودشناسی': ['Psychology & Self-knowledge', 'علم النفس ومعرفة الذات'],
    'موفقیت و انگیزشی': ['Success & Motivation', 'النجاح والتحفيز'],
    'کودک و نوجوان': ['Children & Teens', 'الأطفال واليافعون'],
    'قصه کودکانه': ['Children’s Stories', 'قصص الأطفال'],
    'شعر کودکانه': ['Children’s Poems', 'شعر الأطفال'],
    'ادبیات خارجی': ['World Literature', 'الأدب العالمي'],
    'شعر و ادبیات کلاسیک': ['Poetry & Classics', 'الشعر والأدب الكلاسيكي'],
    'زندگی‌نامه و خاطرات': ['Biography & Memoir', 'السير والمذكرات'],
    'داستان کوتاه': ['Short Stories', 'قصص قصيرة'],
    'طنز و سرگرمی': ['Humor & Entertainment', 'الفكاهة والترفيه'],
  };
  final values = labels[category];
  if (values == null) return category;
  return language == 'en' ? values[0] : values[1];
}
Color _coverColor(String style) {
  switch (style) { case 'black': return const Color(0xFF29252D); case 'green': return const Color(0xFF3F765B); case 'floral': return const Color(0xFFB85D83); default: return const Color(0xFFD98EAE); }
}

Color _pageColor(String style) {
  switch (style) {
    case 'pink': return const Color(0xFFFFF0F5);
    case 'green': return const Color(0xFFEFF7EF);
    case 'floral': return const Color(0xFFFFF5F8);
    case 'lavender': return const Color(0xFFF2EDFF);
    case 'blue': return const Color(0xFFEDF6FF);
    case 'mint': return const Color(0xFFE8F7F1);
    case 'peach': return const Color(0xFFFFF0E7);
    case 'gray': return const Color(0xFFF1F2F4);
    default: return const Color(0xFFFFFCF2);
  }
}

const List<Map<String, String>> _editorFontOptions = [
  {'id': 'vazir', 'name': 'معمولی فارسی', 'family': ''},
  {'id': 'serif', 'name': 'سریف کلاسیک', 'family': 'serif'},
  {'id': 'round', 'name': 'گرد و دوستانه', 'family': 'sans-serif-rounded'},
  {'id': 'sans', 'name': 'ساده و خوانا', 'family': 'sans-serif'},
  {'id': 'condensed', 'name': 'باریک', 'family': 'sans-serif-condensed'},
  {'id': 'light', 'name': 'ظریف', 'family': 'sans-serif-light'},
  {'id': 'medium', 'name': 'متوسط و پررنگ', 'family': 'sans-serif-medium'},
  {'id': 'mono', 'name': 'تک‌فاصله', 'family': 'monospace'},
  {'id': 'serif-bold', 'name': 'سریف برجسته', 'family': 'serif'},
  {'id': 'sans-black', 'name': 'ساده برجسته', 'family': 'sans-serif-black'},
];

String? _bookFontFamily(String style) {
  final option = _editorFontOptions.where((item) => item['id'] == style);
  if (option.isEmpty || option.first['family']!.isEmpty) return null;
  return option.first['family'];
}

class Book {
  Book({required this.id, required this.title, this.description = '',
    this.readPrice = 0, this.pdfPrice = 0, this.author = '', this.coverStyle = 'pink', this.pageStyle = 'cream', this.pageBorderStyle = 'b31', this.fontStyle = 'vazir', this.coverImageBase64, List<Chapter> chapters = const []})
      : chapters = chapters;
  final String id;
  String title;
  String description;
  int readPrice;
  int pdfPrice;
  String author;
  String coverStyle;
  String pageStyle;
  String pageBorderStyle;
  String fontStyle;
  String? coverImageBase64;
  List<Chapter> chapters;

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'description': description,
    'readPrice': readPrice, 'pdfPrice': pdfPrice, 'author': author,
    'coverStyle': coverStyle, 'pageStyle': pageStyle, 'pageBorderStyle': pageBorderStyle, 'fontStyle': fontStyle,
    'coverImageBase64': coverImageBase64,
    'chapters': chapters.map((e) => e.toJson()).toList(),
  };

  factory Book.fromJson(Map<String, dynamic> j) => Book(
    id: j['id'] as String,
    title: j['title'] as String? ?? 'بدون عنوان',
    description: j['description'] as String? ?? '',
    readPrice: j['readPrice'] as int? ?? 0,
    pdfPrice: j['pdfPrice'] as int? ?? 0,
    author: j['author'] as String? ?? '', coverStyle: j['coverStyle'] as String? ?? 'pink',
    pageStyle: j['pageStyle'] as String? ?? 'cream', pageBorderStyle: j['pageBorderStyle'] as String? ?? 'b31', fontStyle: j['fontStyle'] as String? ?? 'vazir',
    coverImageBase64: j['coverImageBase64'] as String?,
    chapters: (j['chapters'] as List<dynamic>? ?? [])
      .map((e) => Chapter.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
  );
}

class Chapter {
  Chapter({required this.id, required this.title, this.body = ''});
  final String id;
  String title;
  String body;
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body};
  factory Chapter.fromJson(Map<String, dynamic> j) => Chapter(
    id: j['id'] as String,
    title: j['title'] as String? ?? 'فصل بدون عنوان',
    body: j['body'] as String? ?? '',
  );
}

class DonyaRangiManApp extends StatelessWidget {
  const DonyaRangiManApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: _appearanceRevision,
    builder: (context, revision, child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'دنیای رنگی من',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _appAccentColor),
        scaffoldBackgroundColor: const Color(0xFFF8F5FC),
        fontFamily: _appFontFamily.isEmpty ? null : _appFontFamily,
      ),
      home: const LibraryPage(),
    ),
  );
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  static const _adminPinKey = 'donya_admin_pin_v2';
  static const _defaultAdminPin = '12345678';
  static const _storageKey = 'donya_rangi_books_v1';
  List<Book> books = [];
  bool loading = true;
  bool isAdmin = false;
  String appLanguage = 'fa';
  String? selectedCategory;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    appLanguage = prefs.getString('donya_app_language_v1') ?? 'fa';
    _appAccentColor = Color(prefs.getInt('donya_app_accent_v1') ?? 0xFF7656A5);
    _appFontFamily = prefs.getString('donya_app_font_v1') ?? '';
    _appLayoutStyle = prefs.getString('donya_app_layout_v1') ?? 'soft';
    _appearanceRevision.value++;
    final raw = prefs.getString(_storageKey);
    final deletedBookIds = (prefs.getStringList('donya_deleted_book_ids_v1') ?? <String>[]).toSet();
    if (raw != null) {
      try {
        books = (jsonDecode(raw) as List<dynamic>)
          .map((e) => Book.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) { books = []; }
    }
    if (raw == null) {
      books = [Book(
        id: 'welcome-book',
        title: 'کتاب اول من',
        description: 'این اولین کتاب کتابخانه توست. می‌توانی آن را ویرایش کنی.',
        chapters: [Chapter(
          id: 'welcome-chapter',
          title: 'فصل اول',
          body: 'به دنیای رنگی من خوش آمدی.\n\nاز اینجا می‌توانی کتاب بسازی، فصل اضافه کنی و نوشته‌هایت را ویرایش کنی.',
        )],
      )];
    }
    // کتاب‌هایی که مدیر قبلاً حذف کرده، در اجرای بعدی دوباره اضافه نمی‌شوند.
    books.removeWhere((book) => deletedBookIds.contains(book.id));
    // حذف فقط دو مجموعه شعر نمونه قبلی؛ کتاب‌های شخصی دست‌نخورده می‌مانند.
    books.removeWhere((book) => const {'kids-poems-garden', 'kids-lullabies'}.contains(book.id));

    // کتاب‌های نمونه و آثار بازنویسی‌شده با متن اختصاصی؛ فقط یک‌بار افزوده می‌شوند.
    final curatedBooks = <Book>[
      Book(id: 'kids-sparrow-seed', title: 'گنجشک و دانه آفتابگردان', author: 'داستان اختصاصی دنیای رنگی من',
        description: 'قصه کودکانه؛ مهربانی، صبر و دوستی',
        chapters: [
          Chapter(id: 'kids-sparrow-seed-1', title: 'دانه کوچک', body: 'گنجشک کوچکی کنار باغ، دانه‌ای آفتابگردان پیدا کرد. دانه را برداشت تا خودش بخورد، اما صدای جوجه‌ای گرسنه را از لانه شنید.\n\nگنجشک لحظه‌ای فکر کرد و دانه را به لانه برد. مادر جوجه از مهربانی او تشکر کرد.'),
          Chapter(id: 'kids-sparrow-seed-2', title: 'باغ مهربانی', body: 'روز بعد، پرنده‌ها برای گنجشک دانه‌های زیادی آوردند. گنجشک فهمید مهربانی مثل دانه‌ای است که اگر بکاری، روزی در باغی بزرگ سبز می‌شود.')
        ]),
      Book(id: 'kids-little-fish', title: 'ماهی کوچولو و رود مهربان', author: 'داستان اختصاصی دنیای رنگی من',
        description: 'قصه کودکانه؛ طبیعت، کمک کردن و شجاعت',
        chapters: [
          Chapter(id: 'kids-little-fish-1', title: 'راه باریک آب', body: 'ماهی کوچولو در برکه‌ای آرام زندگی می‌کرد. یک روز دید برگ بزرگی راه آب را بسته است. آب کم‌کم آرام و کم‌جان شد.'),
          Chapter(id: 'kids-little-fish-2', title: 'کمک دوستان', body: 'ماهی از لاک‌پشت و قورباغه کمک خواست. آن‌ها با هم برگ را کنار زدند و آب دوباره روان شد. از آن روز همه می‌دانستند کارهای بزرگ با همکاری آسان‌تر می‌شوند.')
        ]),
      Book(id: 'kids-blue-kite', title: 'بادبادک آبی', author: 'داستان اختصاصی دنیای رنگی من',
        description: 'قصه کودکانه؛ امید، تلاش و دوستی',
        chapters: [
          Chapter(id: 'kids-blue-kite-1', title: 'بادبادک تازه', body: 'نیما بادبادکی آبی ساخت و به تپه رفت. باد نمی‌وزید و بادبادک روی زمین می‌ماند. نیما ناراحت شد، اما پدربزرگ گفت: گاهی باید کمی صبر کنیم.'),
          Chapter(id: 'kids-blue-kite-2', title: 'پرواز در آسمان', body: 'کمی بعد نسیم آرامی وزید. نیما دوید و بادبادک بالا رفت. او فهمید تلاش و صبر، هر دو برای رسیدن به آرزوها لازم‌اند.')
        ]),
      Book(id: 'kids-lantern', title: 'روباه و فانوس کوچک', author: 'داستان اختصاصی دنیای رنگی من',
        description: 'قصه کودکانه؛ راستگویی و مسئولیت‌پذیری',
        chapters: [
          Chapter(id: 'kids-lantern-1', title: 'نور در جنگل', body: 'روباه کوچولو فانوسی پیدا کرد که صاحبش را نمی‌شناخت. دلش می‌خواست آن را برای خودش نگه دارد، اما تصمیم گرفت صاحب فانوس را پیدا کند.'),
          Chapter(id: 'kids-lantern-2', title: 'هدیه دوستی', body: 'فانوس متعلق به جغد پیر بود. جغد از پیدا شدن آن خوشحال شد و به روباه گفت: راستگویی از هر گنجی باارزش‌تر است.')
        ]),
      Book(id: 'kids-poems-garden', title: 'باغ شعرهای کوچک', author: 'شعرهای اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه؛ شعرهای کوتاه درباره طبیعت، رنگ‌ها و مهربانی',
        chapters: [
          Chapter(id: 'kids-poems-garden-1', title: 'رنگین‌کمان', body: 'باران آمد، نرم و آرام\nخندید گل، بیدار شد باغ\nهفت رنگ زیبا در آسمان\nهدیه‌ای از ابر و باران'),
          Chapter(id: 'kids-poems-garden-2', title: 'دوست خوب', body: 'دست من در دست تو\nراه ما روشن شود\nبا محبت، با امید\nخانه‌مان گلشن شود')
        ]),
      Book(id: 'kids-lullabies', title: 'لالایی‌های رنگی', author: 'شعرهای اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه؛ لالایی و شعرهای آرام پیش از خواب',
        chapters: [
          Chapter(id: 'kids-lullabies-1', title: 'ماه مهربان', body: 'ماه اومده پشت پنجره\nستاره خوابش می‌بره\nچشماتو آروم روی هم بذار\nشب قصه‌هاست، ای گل بهار'),
          Chapter(id: 'kids-lullabies-2', title: 'شب آرام', body: 'باد آروم لالایی می‌خونه\nگل توی باغ خواب می‌مونه\nفردا دوباره صبح می‌شه\nدنیا پر از لبخند می‌شه')
        ]),
      Book(id: 'foreign-aesop-retold', title: 'Aesop’s Fables | حکایت‌های ازوپ', author: 'ازوپ؛ بازنویسی اختصاصی فارسی',
        description: 'ادبیات خارجی؛ بازگویی کوتاه حکایت‌های کلاسیکِ در مالکیت عمومی، با متن فارسی تازه',
        chapters: [
          Chapter(id: 'foreign-aesop-1', title: 'شیر و موش', body: 'شیری در سایه درخت خوابیده بود. موشی کوچک از کنار او گذشت و شیر را بیدار کرد. شیر خواست او را بگیرد، اما موش قول داد روزی جبران کند. مدتی بعد شیر در تور شکارچی گرفتار شد. موش با دندان‌های کوچک خود طناب‌ها را جوید و شیر را آزاد کرد.\n\nپیام داستان: هیچ‌کس را به خاطر کوچکی‌اش دست‌کم نگیریم.'),
          Chapter(id: 'foreign-aesop-2', title: 'لاک‌پشت و خرگوش', body: 'خرگوش به سرعت خود می‌بالید و لاک‌پشت را به مسابقه دعوت کرد. خرگوش در میانه راه استراحت طولانی کرد، اما لاک‌پشت آهسته و پیوسته پیش رفت و به پایان رسید.\n\nپیام داستان: پشتکار و ادامه دادن ارزشمند است.')
        ]),
      Book(id: 'foreign-alice-retold', title: 'Alice’s Adventures in Wonderland | آلیس در سرزمین عجایب', author: 'لوئیس کارول؛ بازگویی کوتاه اختصاصی فارسی',
        description: 'ادبیات خارجی؛ بازگویی تازه و کوتاه از اثر کلاسیکِ در مالکیت عمومی',
        chapters: [
          Chapter(id: 'foreign-alice-1', title: 'خرگوش سفید', body: 'آلیس در یک روز آرام، خرگوش سفیدی دید که با شتاب از کنار او گذشت و ساعت کوچکی در دست داشت. آلیس از روی کنجکاوی دنبالش رفت و به دنیایی عجیب و پر از درهای کوچک رسید.'),
          Chapter(id: 'foreign-alice-2', title: 'باغ شگفت‌انگیز', body: 'آلیس در آن سرزمین با شخصیت‌های عجیب و گفت‌وگوهای خنده‌دار روبه‌رو شد. هر دیدار پرسش تازه‌ای برایش داشت. او کم‌کم فهمید خیال‌پردازی می‌تواند دریچه‌ای برای دیدن دنیا از زاویه‌ای تازه باشد.')
        ]),
      Book(id: 'general-stars', title: 'راز ستاره‌های آسمان', author: 'گروه محتوای دنیای رنگی من',
        description: 'علمی و آموزشی؛ آشنایی ساده با آسمان و ستاره‌ها',
        chapters: [
          Chapter(id: 'general-stars-1', title: 'چراغ‌های دوردست', body: 'ستاره‌ها کره‌های بسیار داغی از گاز هستند که از خود نور و گرما تولید می‌کنند. خورشید هم یک ستاره است؛ چون به ما نزدیک‌تر است، بزرگ‌تر و روشن‌تر دیده می‌شود.'),
          Chapter(id: 'general-stars-2', title: 'تماشای آسمان', body: 'برای تماشای ستاره‌ها بهتر است جایی دور از نورهای زیاد شهر برویم. با یک نقشه آسمان می‌توان صورت‌های فلکی را پیدا کرد و درباره جهان بیشتر آموخت.')
        ]),
      Book(id: 'general-friendship', title: 'دوستی در کلاس آبی', author: 'داستان اختصاصی دنیای رنگی من',
        description: 'داستان کوتاه؛ دوستی، احترام و همکاری',
        chapters: [
          Chapter(id: 'general-friendship-1', title: 'هم‌گروهی تازه', body: 'در کلاس آبی، دانش‌آموزان باید یک باغچه کوچک می‌ساختند. سارا دوست داشت همه کارها را خودش انجام دهد، اما دید که هرکس توانایی متفاوتی دارد.'),
          Chapter(id: 'general-friendship-2', title: 'باغچه همه', body: 'یکی خاک را آماده کرد، دیگری بذر کاشت و چند نفر آب آوردند. باغچه با همکاری همه سبز شد و کلاس فهمید تفاوت‌ها می‌توانند گروه را قوی‌تر کنند.')
        ]),
    ];
    curatedBooks.addAll([
      Book(id: 'romance-letter-tomorrow', title: 'نامه‌ای برای فردا', author: 'داستان اختصاصی دنیای رنگی من',
        description: 'رمان و داستان عاشقانه؛ روایت پاک و نوجوانانه از دوستی، احترام و امید',
        chapters: [Chapter(id: 'romance-letter-1', title: 'دفتر آبی', body: 'رها در دفتر آبی‌اش برای دوست قدیمی خود نامه می‌نوشت؛ دوستی که به شهر دیگری رفته بود. او از روزهای مدرسه، کتاب‌هایی که با هم خوانده بودند و آرزوهای آینده می‌گفت.\n\nاین نامه‌ها به رها کمک می‌کرد احساس دلتنگی‌اش را بهتر بشناسد و برای دوستی ارزشمندش احترام قائل بماند.')]),
      Book(id: 'history-blue-pottery', title: 'راز سفال آبی', author: 'داستان تاریخی اختصاصی',
        description: 'تاریخی؛ داستانی الهام‌گرفته از هنر و زندگی در شهرهای کهن ایران',
        chapters: [Chapter(id: 'history-blue-1', title: 'نقش روی کوزه', body: 'شاگرد سفالگری در کارگاه قدیمی، کوزه‌ای با نقش آبی پیدا کرد. استاد توضیح داد که نقش‌ها و شیوه ساخت سفال، بخشی از خاطره مردم هر دوره است.\n\nآن‌ها تصمیم گرفتند درباره هنر سفالگری شهرشان تحقیق کنند و نمایشگاهی کوچک برپا کنند.')]),
      Book(id: 'mystery-silent-clock', title: 'معمای ساعت خاموش', author: 'داستان اختصاصی دنیای رنگی من',
        description: 'معمایی و جنایی؛ معمایی دوستانه و بدون صحنه‌های خشن',
        chapters: [Chapter(id: 'mystery-clock-1', title: 'ساعت هفت', body: 'در کتابخانه مدرسه، ساعت دیواری هر روز درست در ساعت هفت می‌ایستاد. سه دوست تصمیم گرفتند دلیلش را پیدا کنند. آن‌ها زمان نظافت، باز و بسته شدن پنجره و صدای زنگ را یادداشت کردند.\n\nسرانجام فهمیدند پرده بلند پنجره به عقربه‌ها گیر می‌کند. با یک بررسی ساده، راز ساعت حل شد.')]),
      Book(id: 'fantasy-moon-garden', title: 'دروازه باغ مهتاب', author: 'داستان فانتزی اختصاصی',
        description: 'فانتزی و ماجراجویی؛ سفر خیالی در باغی جادویی',
        chapters: [Chapter(id: 'fantasy-moon-1', title: 'دروازه نقره‌ای', body: 'یک شب، نیلوفر در باغ خانه دروازه‌ای نقره‌ای دید که فقط زیر نور ماه پیدا می‌شد. پشت دروازه، درختانی بودند که با وزش باد آواز می‌خواندند.\n\nنگهبان باغ از او خواست سه دانه نورانی را به درخت امید برساند؛ سفری که با کمک دوستان تازه‌اش ممکن شد.')]),
      Book(id: 'thriller-wind-window', title: 'صدای باد پشت پنجره', author: 'داستان کوتاه اختصاصی',
        description: 'ترسناک و هیجانی؛ داستانی رازآلود و ملایم، مناسب نوجوانان',
        chapters: [Chapter(id: 'thriller-wind-1', title: 'سایه در حیاط', body: 'در شبی بارانی، صدای آرامی از حیاط می‌آمد. آوا چراغ را روشن کرد و از پشت پنجره نگاه کرد. سایه‌ای بلند روی دیوار تکان می‌خورد.\n\nصبح فهمیدند شاخه درخت با باد به دیوار می‌خورد و سایه‌اش شکل عجیبی می‌ساخت. آوا خندید و یاد گرفت پیش از نتیجه‌گیری، دلیل اتفاق‌ها را بررسی کند.')]),
      Book(id: 'psychology-feelings-map', title: 'نقشه احساسات من', author: 'محتوای آموزشی اختصاصی',
        description: 'روان‌شناسی و خودشناسی؛ شناخت احساسات و راه‌های سالم بیان آن‌ها',
        chapters: [Chapter(id: 'psychology-map-1', title: 'نام احساس‌ها', body: 'گاهی می‌دانیم ناراحتیم، اما نمی‌دانیم دقیقاً چه احساسی داریم. می‌توانیم مکث کنیم و از خود بپرسیم: خسته‌ام، نگرانم، دلخورم یا ناامید؟ نام گذاشتن روی احساس، قدم اول برای شناخت آن است.\n\nنوشتن چند جمله در دفتر یا گفت‌وگو با فردی قابل اعتماد می‌تواند کمک‌کننده باشد.')]),
      Book(id: 'success-small-steps', title: 'قدم‌های کوچک، راه‌های بزرگ', author: 'محتوای انگیزشی اختصاصی',
        description: 'موفقیت و انگیزشی؛ برنامه‌ریزی و رسیدن به هدف با قدم‌های کوچک',
        chapters: [Chapter(id: 'success-steps-1', title: 'یک هدف روشن', body: 'هدف بزرگ وقتی به کارهای کوچک تقسیم شود، دست‌یافتنی‌تر به نظر می‌رسد. به‌جای اینکه بگوییم «می‌خواهم همه چیز را یاد بگیرم»، می‌توانیم تصمیم بگیریم امروز ده دقیقه تمرین کنیم.\n\nپیشرفت آرام هم پیشرفت است؛ مهم این است که برنامه واقع‌بینانه و قابل ادامه باشد.')]),
      Book(id: 'memoir-painter-notes', title: 'یادداشت‌های یک نقاش کوچک', author: 'داستان زندگی‌نامه‌ای خیالی',
        description: 'زندگی‌نامه و خاطرات؛ روایت خیالی از تجربه‌ها، یادگیری و خاطره‌نویسی',
        chapters: [Chapter(id: 'memoir-painter-1', title: 'اولین دفتر', body: 'من از کودکی رنگ‌ها را دوست داشتم. در دفتر کوچکم، شکل ابرها، پنجره خانه و گلدان مادربزرگ را می‌کشیدم. همه نقاشی‌هایم کامل نبودند، اما هر صفحه خاطره‌ای از روزهای من بود.\n\nسال‌ها بعد فهمیدم همین یادداشت‌های کوچک، داستان رشد و یادگیری من را نگه داشته‌اند.')]),
      Book(id: 'short-last-button', title: 'آخرین دکمه', author: 'داستان کوتاه اختصاصی',
        description: 'داستان کوتاه؛ قصه‌ای درباره توجه به جزئیات و مهربانی',
        chapters: [Chapter(id: 'short-button-1', title: 'دکمه گمشده', body: 'پیرمرد خیاط هر روز دکمه‌های رنگی را در شیشه‌ای مرتب می‌کرد. یک روز دکمه آبی کوچکی گم شد. شاگردش همه کارگاه را گشت و آن را زیر میز پیدا کرد. پیرمرد گفت: همین دقت‌های کوچک است که کار خوب را می‌سازد.')]),
      Book(id: 'humor-cat-manager', title: 'گربه‌ای که مدیر شد', author: 'داستان طنز اختصاصی',
        description: 'طنز و سرگرمی؛ ماجرایی شاد و بامزه برای همه اعضای خانواده',
        chapters: [Chapter(id: 'humor-cat-1', title: 'جلسه مهم', body: 'گربه محله تصمیم گرفت مدیر خانه شود. روی صندلی نشست، به همه نگاه کرد و با صدای بلند میو کرد. اولین قانونش این بود که همه باید روزی سه بار برایش غذا بیاورند!\n\nاما وقتی نوبت مرتب کردن اتاق رسید، گربه زیر مبل پنهان شد. همه خندیدند و فهمیدند مدیریت یعنی مسئولیت‌پذیری، نه فقط دستور دادن.')]),
      Book(id: 'classic-poetry-morning', title: 'ترانه‌های صبحگاهی', author: 'شعرهای اختصاصی دنیای رنگی من',
        description: 'شعر و ادبیات کلاسیک؛ مجموعه شعرهای تازه با حال‌وهوای طبیعت و زندگی',
        chapters: [Chapter(id: 'classic-poetry-1', title: 'صبح روشن', body: 'صبح آمد و پنجره بیدار شد\nباغ از نفس سبزه سرشار شد\nخورشید بر شانه گل نور ریخت\nشبنم به لبخند گلزار ریخت\n\nراهی شو ای دل، به سوی امید\nفردا رسد با قدم‌های سپید')]),
      Book(id: 'science-curious-world', title: 'جهان شگفت‌انگیز پرسش‌ها', author: 'محتوای علمی اختصاصی',
        description: 'علمی و آموزشی؛ پاسخ‌های ساده به پرسش‌های روزمره درباره جهان',
        chapters: [Chapter(id: 'science-world-1', title: 'چرا آسمان آبی است؟', body: 'نور خورشید از رنگ‌های گوناگون ساخته شده است. وقتی نور وارد جو زمین می‌شود، مولکول‌های هوا نور آبی را بیشتر در جهت‌های مختلف پخش می‌کنند؛ به همین دلیل در روز آسمان آبی دیده می‌شود.\n\nپرسیدن «چرا؟» آغاز یک کشف تازه است.')]),
    ]);
    curatedBooks.addAll([
      Book(id: 'kids-poem-rainbow', title: 'رنگین‌کمان', author: 'شعر اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه مستقل درباره رنگ‌های آسمان', coverStyle: 'floral',
        chapters: [Chapter(id: 'kids-poem-rainbow-1', title: 'رنگین‌کمان', body: 'باران که رفت از آسمان\\nخورشید خندید مهربان\\nهفت رنگ زیبا در هواست\\nرنگین‌کمان مهمان ماست\\n\\nابرها آرام می‌روند\\nگل‌ها دوباره می‌خندند\\nدنیا پر از رنگ و صفاست\\nهر روز ما یک قصه‌هاست')]),
      Book(id: 'kids-poem-friendship', title: 'دوست خوب من', author: 'شعر اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه مستقل درباره دوستی', coverStyle: 'green',
        chapters: [Chapter(id: 'kids-poem-friendship-1', title: 'دوست خوب من', body: 'وقتی که با هم می‌خندیم\\nغم‌ها ز دل بیرون می‌ریم\\nدست تو در دست من است\\nدوستی ما روشن است\\n\\nبا مهربانی، با امید\\nمی‌سازیم فردایی سپید')]),
      Book(id: 'kids-poem-butterfly', title: 'پروانه رنگی', author: 'شعر اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه مستقل درباره پروانه و گل‌ها', coverStyle: 'pink',
        chapters: [Chapter(id: 'kids-poem-butterfly-1', title: 'پروانه رنگی', body: 'پروانه روی گل نشست\\nبالش پر از نقش و رنگ است\\nآرام به باغ پر کشید\\nپیغام شادی با خود آورد\\n\\nگل گفت خوش آمدی عزیز\\nباغ از تو شد پر از تمیز')]),
      Book(id: 'kids-poem-school', title: 'صبح مدرسه', author: 'شعر اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه مستقل درباره مدرسه', coverStyle: 'green',
        chapters: [Chapter(id: 'kids-poem-school-1', title: 'صبح مدرسه', body: 'کیفم را برداشتم امروز\\nبا شوق رفتم سوی آموز\\nدفتر و مداد و کتاب\\nدوستای خوب و آفتاب\\n\\nبا هم می‌خوانیم و باز\\nمی‌سازیم فردایی ناز')]),
      Book(id: 'kids-poem-moon', title: 'ماه مهربان', author: 'شعر اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه مستقل برای شب و ماه', coverStyle: 'black',
        chapters: [Chapter(id: 'kids-poem-moon-1', title: 'ماه مهربان', body: 'ماه آمده بالای بام\\nآرام و روشن، مثل یک جام\\nستاره چشمک می‌زند\\nشب قصه‌ها سر می‌رسد\\n\\nچشمک بزن ای ماه من\\nروشن بمان در راه من')]),
      Book(id: 'kids-poem-garden', title: 'باغ کوچک من', author: 'شعر اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه مستقل درباره طبیعت', coverStyle: 'floral',
        chapters: [Chapter(id: 'kids-poem-garden-1', title: 'باغ کوچک من', body: 'در باغ ما یک گل نشست\\nشبنم به روی برگش نشست\\nگنجشک آوازش بلند\\nخورشید می‌تابد به چند\\n\\nآبش بده با مهربانی\\nتا گل بخندد شادمانی')]),
      Book(id: 'kids-poem-rain', title: 'صدای باران', author: 'شعر اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه مستقل درباره باران', coverStyle: 'blue',
        chapters: [Chapter(id: 'kids-poem-rain-1', title: 'صدای باران', body: 'تق‌تق باران روی شیشه\\nباغچه بیدار است همیشه\\nجوی کوچولو راه افتاد\\nگل خنده‌ای به باغ داد\\n\\nباران بیا آرام و نرم\\nتازه شود خاک و درخت')]),
      Book(id: 'kids-lullaby-star', title: 'لالایی ستاره‌ها', author: 'لالایی اختصاصی دنیای رنگی من',
        description: 'لالایی مستقل کودکانه برای زمان خواب', coverStyle: 'black',
        chapters: [Chapter(id: 'kids-lullaby-star-1', title: 'لالایی ستاره‌ها', body: 'لالا لالا گل نازم\\nماه اومده هم‌رازم\\nستاره‌ها بیدارن\\nبرات قصه می‌بارن\\n\\nچشماتو آروم ببند\\nخوابای خوب و قشنگ ببین')]),
      Book(id: 'kids-poem-kite', title: 'بادبادک من', author: 'شعر اختصاصی دنیای رنگی من',
        description: 'شعر کودکانه مستقل درباره بادبادک', coverStyle: 'blue',
        chapters: [Chapter(id: 'kids-poem-kite-1', title: 'بادبادک من', body: 'بادبادکم رفت آسمان\\nرقصید میان ابرها\\nنخ را گرفتم در دست\\nخندید دل از شادی و شوق\\n\\nبادا ببر آرزوی من\\nتا آسمان آبی و روشن')]),
      Book(id: 'persian-golestan-retold', title: 'حکایت‌هایی از گلستان سعدی', author: 'سعدی؛ بازنویسی و شرح اختصاصی',
        description: 'ادبیات فارسی کلاسیک؛ بازگویی تازه از حکایت‌های اثر در مالکیت عمومی', coverStyle: 'green',
        chapters: [
          Chapter(id: 'persian-golestan-1', title: 'ارزش دانایی', body: 'در روزگاری دور، جوانی نزد دانایی رفت و پرسید: چگونه می‌توانم خردمندتر شوم؟ دانا گفت: پیش از پاسخ دادن، خوب گوش کن؛ پیش از داوری، خوب ببین؛ و هر روز چیزی تازه بیاموز. جوان دریافت که دانایی تنها در داشتن پاسخ نیست، بلکه در پرسیدن و آموختن نیز هست.\\n\\nاین بازگویی با زبان امروز نوشته شده و نقل مستقیم متن سعدی نیست.'),
          Chapter(id: 'persian-golestan-2', title: 'بخشش و بزرگواری', body: 'مردی توانگر از کنار نیازمندی گذشت. دوستش گفت: اگر می‌توانی یاری‌اش کن، زیرا روزگار برای همه یکسان نمی‌ماند. مرد دست یاری دراز کرد و فهمید ارزش بخشش به اندازه هدیه نیست، به نیت و مهربانی آن است.\\n\\nاین حکایت بازآفرینی آزاد با الهام از مضمون‌های اخلاقی ادبیات کلاسیک فارسی است.')
        ]),
      Book(id: 'persian-shahnameh-retold', title: 'قصه‌هایی از شاهنامه', author: 'فردوسی؛ بازگویی اختصاصی',
        description: 'ادبیات حماسی فارسی؛ روایت ساده‌شده و تازه از داستان‌های شاهنامه', coverStyle: 'black',
        chapters: [
          Chapter(id: 'persian-shahnameh-1', title: 'زال و سیمرغ', body: 'زال از کودکی با دیگران تفاوت داشت و همین تفاوت باعث شد روزهای دشواری را بگذراند. سیمرغ او را پناه داد و پرورش داد تا روزی بتواند با دانایی و شجاعت به میان مردم بازگردد. زال آموخت که تفاوت، همیشه نشانه ناتوانی نیست و مهربانی می‌تواند سرنوشت‌ها را دگرگون کند.\\n\\nاین متن بازگویی تازه و خلاصه است، نه متن کامل شاهنامه.'),
          Chapter(id: 'persian-shahnameh-2', title: 'رستم و رخش', body: 'رستم برای سفرهای دشوار به همراهی وفادار نیاز داشت. او رخش را برگزید؛ اسبی نیرومند و هوشیار که در راه‌های سخت همراهش شد. پیوند آن دو بر پایه اعتماد و مراقبت بود و نشان می‌داد همراهی خوب، از توانایی تنها ارزشمندتر است.')
        ]),
      Book(id: 'persian-kalila-retold', title: 'داستان‌هایی از کلیله و دمنه', author: 'بازنویسی اختصاصی از حکایت‌های کهن',
        description: 'ادبیات فارسی و کهن؛ بازگویی امروزی حکایت‌های در مالکیت عمومی', coverStyle: 'floral',
        chapters: [
          Chapter(id: 'persian-kalila-1', title: 'کبوتران همدل', body: 'گروهی کبوتر در دامی گرفتار شدند. هرکدام به تنهایی تلاش کرد رها شود، اما نتیجه‌ای نگرفت. سرانجام با هم بال زدند و تور را از زمین بلند کردند. دوست دانای آن‌ها گره‌ها را باز کرد و همه آزاد شدند. همکاری، راهی را گشود که تلاش تنها نمی‌توانست.'),
          Chapter(id: 'persian-kalila-2', title: 'دوستی و خرد', body: 'دو جانور با یکدیگر دوست شدند، اما هر بار که خبری می‌شنیدند بی‌درنگ آن را باور می‌کردند. پیر خردمند به آن‌ها آموخت پیش از پذیرفتن هر سخن، درباره درستی آن پرس‌وجو کنند. از آن پس دوستی‌شان با اعتماد و اندیشه استوارتر شد.')
        ]),
      Book(id: 'persian-folktales', title: 'قصه‌های کهن ایرانی', author: 'بازآفرینی اختصاصی دنیای رنگی من',
        description: 'قصه‌های سنتی و عامیانه ایرانی با روایت تازه و آزاد', coverStyle: 'pink',
        chapters: [
          Chapter(id: 'persian-folktales-1', title: 'نان و نمک', body: 'مسافری در شبی سرد به خانه پیرزنی رسید. پیرزن با آنکه خوراک اندکی داشت، نان و نمکش را با مهمان قسمت کرد. سال‌ها بعد، مسافر که به توانگری رسیده بود به همان روستا بازگشت و خانه پیرزن را آباد کرد. مهربانی کوچک، خاطره‌ای بزرگ در دل آدم‌ها می‌سازد.'),
          Chapter(id: 'persian-folktales-2', title: 'چراغ همسایه', body: 'در محله‌ای قدیمی، هر شب چراغ خانه مردی روشن می‌ماند تا همسایه‌ای که دیر بازمی‌گردد راه را پیدا کند. مردم از او پرسیدند چرا این کار را می‌کند. پاسخ داد: روشنایی وقتی زیباست که راه دیگری را هم روشن کند.')
        ]),
      Book(id: 'persian-hafez-guide', title: 'آشنایی با شعر حافظ', author: 'شرح و راهنمای اختصاصی؛ شعر کلاسیک در مالکیت عمومی',
        description: 'ادبیات فارسی؛ آشنایی ساده با جهان شعر حافظ و معنی مضمون‌های کلاسیک', coverStyle: 'green',
        chapters: [
          Chapter(id: 'persian-hafez-1', title: 'زبان نمادها', body: 'در شعر حافظ، واژه‌هایی مانند گل، بلبل و سفر می‌توانند بیش از معنای ظاهری خود را برسانند. گل گاهی نشانه زیبایی و ناپایداری است و سفر می‌تواند نماد جست‌وجوی معنا باشد. برای فهم شعر، بهتر است به ارتباط واژه‌ها و فضای کلی غزل توجه کنیم.'),
          Chapter(id: 'persian-hafez-2', title: 'خواندن با تأمل', body: 'هنگام خواندن یک غزل، نخست آن را یک‌بار با صدای آرام بخوان. سپس واژه‌های ناآشنا را پیدا کن و تصویرهایی را که شاعر ساخته در ذهن بیاور. شعر کلاسیک با مکث و دوباره‌خوانی، معناهای تازه‌ای آشکار می‌کند.')
        ]),
    ]);

    // نسخه‌های مجموعه‌ای قبلیِ شعرها فقط برای نصب‌های قدیمی حذف می‌شوند؛ شعرهای مستقل جایگزین شده‌اند.
    books.removeWhere((book) => const {'kids-poems-garden', 'kids-lullabies'}.contains(book.id));

    for (final curatedBook in curatedBooks) {
      if (!deletedBookIds.contains(curatedBook.id) && !books.any((book) => book.id == curatedBook.id)) {
        books.add(curatedBook);
      }
    }

    // کتاب نمونه برای آزمایش ویرایش؛ فقط یک‌بار اضافه می‌شود و کتاب‌های کاربر حفظ می‌شوند.
    if (!deletedBookIds.contains('demo-tarbiyat-bedoon-faryad') && !books.any((book) => book.id == 'demo-tarbiyat-bedoon-faryad')) {
      books.add(Book(
        id: 'demo-tarbiyat-bedoon-faryad',
        title: 'تربیت بدون فریاد',
        author: 'نمونه آزمایشی',
        description: 'کتاب نمونه برای آزمایش ویرایش عنوان، نویسنده، فصل‌ها، جلد، فونت و کادر صفحات. متن‌ها اختصاصی و آزمایشی هستند.',
        coverStyle: 'pink',
        pageStyle: 'cream',
        pageBorderStyle: 'b31',
        chapters: [
          Chapter(
            id: 'demo-tbf-ch1',
            title: 'فصل اول: پیش از واکنش، مکث کنیم',
            body: 'گاهی رفتار کودک ما را خسته یا عصبانی می‌کند. در چنین لحظه‌ای چند نفس آرام می‌تواند فاصله‌ای میان احساس و واکنش ایجاد کند.\n\nهدف این تمرین سرکوب احساسات نیست؛ می‌خواهیم پیش از صحبت کردن، فرصت انتخاب یک پاسخ آرام‌تر را به خودمان بدهیم.\n\nتمرین: وقتی ناراحت شدی، سه نفس آرام بکش و بعد با جمله‌ای کوتاه احساست را بیان کن.',
          ),
          Chapter(
            id: 'demo-tbf-ch2',
            title: 'فصل دوم: احساس کودک را بشنویم',
            body: 'کودک همیشه نمی‌تواند خواسته یا ناراحتی خود را با کلمات روشن بیان کند. گاهی گریه، مخالفت یا بی‌قراری راهی برای نشان دادن یک نیاز است.\n\nمی‌توانیم هم‌زمان با حفظ حد و مرز، احساس او را به رسمیت بشناسیم: «می‌دانم ناراحتی؛ اما الان وقت جمع کردن اسباب‌بازی‌هاست. بیا با هم شروع کنیم.»\n\nتمرین: امروز یک بار احساس کودک را با کلمات خودت بازگو کن.',
          ),
          Chapter(
            id: 'demo-tbf-ch3',
            title: 'فصل سوم: قانون روشن و مهربان',
            body: 'قانونی که کوتاه، روشن و متناسب با سن کودک باشد، بهتر فهمیده می‌شود. به‌جای تهدیدهای طولانی، خواسته را آرام و مشخص بیان کنیم و در اجرای آن ثبات داشته باشیم.\n\nنمونه: «قبل از بیرون رفتن، کفش‌ها را می‌پوشیم.» سپس فرصت بدهیم کودک کار را انجام دهد و در صورت نیاز کمکش کنیم.\n\nیادداشت والد: کدام قانون خانه را می‌توانم ساده‌تر و روشن‌تر بیان کنم؟',
          ),
        ],
      ));
    }
    await _saveBooks();
    if (mounted) setState(() => loading = false);
  }

  Future<void> _saveBooks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(books.map((e) => e.toJson()).toList()));
  }

  Future<String> _getAdminPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_adminPinKey) ?? _defaultAdminPin;
  }

  Future<void> _adminLogin() async {
    final c = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_uiText(appLanguage, 'ورود مدیر', 'Admin sign in', 'دخول المدير')),
        content: TextField(
          controller: c,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 8,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
          decoration: const InputDecoration(labelText: 'رمز ۸ رقمی مدیر', counterText: ''),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('ورود')),
        ],
      ),
    );
    c.dispose();
    if (pin == null) return;
    final savedPin = await _getAdminPin();
    if (pin == savedPin && pin.length == 8 && mounted) {
      setState(() => isAdmin = true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ورود مدیر انجام شد')));
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رمز ورود اشتباه است؛ رمز باید ۸ رقم باشد.')));
    }
  }

  Future<void> _changeAdminPin() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تنظیمات مدیر؛ تغییر رمز'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: current, obscureText: true, keyboardType: TextInputType.number, maxLength: 8,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
              decoration: const InputDecoration(labelText: 'رمز فعلی', counterText: '')),
            TextField(controller: next, obscureText: true, keyboardType: TextInputType.number, maxLength: 8,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
              decoration: const InputDecoration(labelText: 'رمز جدید ۸ رقمی', counterText: '')),
            TextField(controller: confirm, obscureText: true, keyboardType: TextInputType.number, maxLength: 8,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
              decoration: const InputDecoration(labelText: 'تکرار رمز جدید', counterText: '')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'save'), child: const Text('ذخیره رمز')),
        ],
      ),
    );
    if (result == 'save') {
      final savedPin = await _getAdminPin();
      String? error;
      if (current.text != savedPin) {
        error = 'رمز فعلی درست نیست.';
      } else if (next.text.length != 8 || !RegExp(r'^[0-9]{8}').hasMatch(next.text)) {
        error = 'رمز جدید باید دقیقاً ۸ رقم باشد.';
      } else if (next.text != confirm.text) {
        error = 'تکرار رمز جدید با آن مطابقت ندارد.';
      }
      if (error != null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_adminPinKey, next.text);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رمز مدیر با موفقیت تغییر کرد.')));
      }
    }
    current.dispose();
    next.dispose();
    confirm.dispose();
  }
  static const _submissionsKey = 'donya_writer_submissions_v1';
  static const _feedbackKey = 'donya_feedback_v1';
  static const _profileNameKey = 'donya_profile_name_v1';

  Future<void> _showAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final nickname = TextEditingController(text: prefs.getString(_profileNameKey) ?? '');
    final saved = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('حساب کاربری'),
      content: TextField(controller: nickname, maxLength: 30,
        decoration: const InputDecoration(labelText: 'نام نمایشی', hintText: 'مثلاً کتاب‌خوان دنیای رنگی من')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
      ],
    ));
    if (saved == true) {
      await prefs.setString(_profileNameKey, nickname.text.trim());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نام نمایشی ذخیره شد.')));
    }
    nickname.dispose();
  }

  Future<void> _showSubscription() async {
    final choice = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(
      title: const Text('خرید اشتراک'),
      children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'ماهانه'), child: const ListTile(leading: Icon(Icons.calendar_month), title: Text('اشتراک ماهانه'))),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'سالانه'), child: const ListTile(leading: Icon(Icons.calendar_today), title: Text('اشتراک سالانه'))),
      ],
    ));
    if (choice == null || !mounted) return;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text('اشتراک $choice'),
      content: const Text('صفحه انتخاب اشتراک آماده است؛ اما خرید واقعی هنوز فعال نیست. برای دریافت وجه باید درگاه پرداخت امن و سرور تأیید تراکنش به برنامه متصل شود. هیچ مبلغی از شما دریافت نشده است.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
    ));
  }

  Future<void> _showActivity() async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = prefs.getStringList('donya_user_favorites_v1') ?? <String>[];
    final submissions = await _loadSubmissions();
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('فعالیت من'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('کتاب‌های موجود در کتابخانه: ${books.length}'),
        Text('کتاب‌های علاقه‌مندی: ${favorites.length}'),
        Text('نوشته‌های ارسال‌شده: ${submissions.length}'),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))],
    ));
  }

  Future<void> _showWallet() async {
    final amount = TextEditingController();
    final requested = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('شارژ کیف پول'),
      content: TextField(controller: amount, keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(labelText: 'مبلغ موردنظر (تومان)', hintText: 'مثلاً ۵۰۰۰۰')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ادامه')),
      ],
    ));
    if (requested == true && amount.text.trim().isNotEmpty && mounted) {
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('درگاه پرداخت متصل نیست'),
        content: Text('مبلغ ${amount.text} تومان وارد شد، اما شارژ واقعی انجام نشد. برای فعال شدن کیف پول باید درگاه پرداخت و تأیید امن تراکنش راه‌اندازی شود.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
      ));
    }
    amount.dispose();
  }

  Future<void> _showPayments() async {
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('پرداخت‌ها'),
      content: const Text('هنوز پرداختی در این نسخه ثبت نشده است. تاریخچه پرداخت پس از اتصال درگاه امن در این بخش نمایش داده می‌شود.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))],
    ));
  }

  Future<void> _inviteFriends() async {
    const inviteText = 'من از برنامه دنیای رنگی من برای خواندن و نوشتن کتاب استفاده می‌کنم. تو هم می‌توانی امتحانش کنی!';
    await Clipboard.setData(const ClipboardData(text: inviteText));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('متن دعوت کپی شد؛ می‌توانی برای دوستانت بفرستی.')));
  }

  Future<List<Map<String, dynamic>>> _loadSubmissions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_submissionsKey);
    if (raw == null) return [];
    try { return (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(); }
    catch (_) { return []; }
  }

  Future<void> _saveSubmissions(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_submissionsKey, jsonEncode(items));
  }

  Future<void> _writeBookSubmission() async {
    final author = TextEditingController();
    final title = TextEditingController();
    final body = TextEditingController();
    final send = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(_uiText(appLanguage, 'خودت بنویس', 'Write your own book', 'اكتب كتابك')),
      content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('کتابت را بنویس و برای بررسی مدیر بفرست. تا زمان تأیید، برای دیگران منتشر نمی‌شود.'),
        TextField(controller: author, decoration: const InputDecoration(labelText: 'نامی که کتاب با آن منتشر شود')),
        TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان کتاب')),
        TextField(controller: body, minLines: 8, maxLines: 14, decoration: const InputDecoration(labelText: 'متن کتاب یا فصل اول')),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ارسال برای مدیر'))],
    ));
    if (send == true && author.text.trim().isNotEmpty && title.text.trim().isNotEmpty && body.text.trim().isNotEmpty) {
      final items = await _loadSubmissions();
      items.add({'id': DateTime.now().microsecondsSinceEpoch.toString(), 'author': author.text.trim(),
        'title': title.text.trim(), 'body': body.text.trim(), 'status': 'در انتظار بررسی', 'createdAt': DateTime.now().toIso8601String()});
      await _saveSubmissions(items);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نوشته‌ات برای بررسی مدیر ارسال شد.')));
    }
    author.dispose(); title.dispose(); body.dispose();
  }

  Future<void> _sendFeedback() async {
    final name = TextEditingController();
    final message = TextEditingController();
    final send = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('نظرات و پیشنهادات'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'نام (اختیاری)')),
        TextField(controller: message, minLines: 4, maxLines: 8, decoration: const InputDecoration(labelText: 'نظر یا پیشنهاد شما')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ارسال'))],
    ));
    if (send == true && message.text.trim().isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_feedbackKey);
      List items = [];
      try { if (raw != null) items = jsonDecode(raw) as List; } catch (_) {}
      items.add({'name': name.text.trim(), 'message': message.text.trim(), 'date': DateTime.now().toIso8601String()});
      await prefs.setString(_feedbackKey, jsonEncode(items));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نظر شما ثبت شد.')));
    }
    name.dispose(); message.dispose();
  }

  Future<void> _mySubmissions() async {
    final items = await _loadSubmissions();
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('وضعیت نوشته‌های من'),
      content: SizedBox(width: 380, child: items.isEmpty ? const Text('هنوز نوشته‌ای ارسال نشده است.')
        : ListView(shrinkWrap: true, children: items.map((item) => ListTile(
          title: Text(item['title']?.toString() ?? ''),
          subtitle: Text('وضعیت: ${item['status'] ?? 'در انتظار بررسی'}'),
        )).toList())),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))],
    ));
  }

  Future<void> _reviewSubmissions() async {
    final items = await _loadSubmissions();
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('بررسی نوشته‌های ارسالی'),
      content: SizedBox(width: 440, child: items.isEmpty ? const Text('نوشته‌ای برای بررسی وجود ندارد.')
        : ListView(shrinkWrap: true, children: items.map((item) => ListTile(
          title: Text(item['title']?.toString() ?? ''),
          subtitle: Text('${item['author'] ?? ''} • ${item['status'] ?? ''}'),
          onTap: () async {
            Navigator.pop(ctx);
            await _reviewOneSubmission(item);
          },
        )).toList())),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))],
    ));
  }

  Future<void> _reviewOneSubmission(Map<String, dynamic> item) async {
    final choice = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: Text(item['title']?.toString() ?? 'نوشته'),
      content: SingleChildScrollView(child: Text('نویسنده: ${item['author']}\n\n${item['body']}')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, 'reject'), child: const Text('رد نوشته')),
        TextButton(onPressed: () => Navigator.pop(ctx, 'revise'), child: const Text('نیازمند اصلاح')),
        FilledButton(onPressed: () => Navigator.pop(ctx, 'approve'), child: const Text('تأیید و انتشار')),
      ],
    ));
    if (choice == null) return;
    final items = await _loadSubmissions();
    final index = items.indexWhere((e) => e['id'] == item['id']);
    if (index < 0) return;
    if (choice == 'approve') {
      books.add(Book(id: 'submitted-${item['id']}', title: item['title'].toString(),
        author: item['author'].toString(), description: 'اثر ارسالی نویسنده',
        chapters: [Chapter(id: 'chapter-${item['id']}', title: 'فصل اول', body: item['body'].toString())]));
      items[index]['status'] = 'تأیید و منتشر شد';
      await _saveBooks();
    } else {
      items[index]['status'] = choice == 'revise' ? 'نیازمند اصلاح' : 'رد شده';
    }
    await _saveSubmissions(items);
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(choice == 'approve' ? 'کتاب به نام نویسنده منتشر شد.' : 'وضعیت نوشته به‌روزرسانی شد.')));
    }
  }

  Future<void> _importBookFromFile() async {
    if (!isAdmin) return;
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'epub', 'txt'],
        allowMultiple: false,
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) throw Exception('محتوای فایل خوانده نشد.');
      if (bytes.length > 30 * 1024 * 1024) throw Exception('حجم فایل بیشتر از ۳۰ مگابایت است.');

      final extension = (file.extension ?? '').toLowerCase();
      var importedTitle = file.name.replaceFirst(RegExp(r'\.[^.]+
    final title = TextEditingController(text: book?.title ?? '');
    final desc = TextEditingController(text: book?.description ?? '');
    final read = TextEditingController(text: '${book?.readPrice ?? 0}');
    final pdf = TextEditingController(text: '${book?.pdfPrice ?? 0}');
    final author = TextEditingController(text: book?.author ?? '');
    String coverStyle = book?.coverStyle ?? 'pink';
    String pageStyle = book?.pageStyle ?? 'cream';
    String pageBorderStyle = book?.pageBorderStyle ?? 'b31';
    String fontStyle = book?.fontStyle ?? 'vazir';
    String? coverImageBase64 = book?.coverImageBase64;
    final picker = ImagePicker();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(book == null ? 'افزودن کتاب' : 'ویرایش مشخصات کتاب'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'نام کتاب')),
          TextField(controller: desc, maxLines: 2, decoration: const InputDecoration(labelText: 'توضیح کوتاه')),
          TextField(controller: read, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'قیمت مطالعه کامل (تومان؛ صفر یعنی رایگان)')),
          TextField(controller: pdf, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'قیمت PDF (تومان؛ صفر یعنی رایگان)')),
          TextField(controller: author, decoration: const InputDecoration(labelText: 'نام نویسنده')),
          const SizedBox(height: 8),
          StatefulBuilder(builder: (ctx, refresh) => Column(children: [
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1400);
                if (picked != null) {
                  final bytes = await picked.readAsBytes();
                  refresh(() => coverImageBase64 = base64Encode(bytes));
                }
              },
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('انتخاب عکس جلد از گالری'),
            ),
            if (coverImageBase64 != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => refresh(() => coverImageBase64 = null),
                icon: const Icon(Icons.delete_outline),
                label: const Text('حذف عکس انتخاب‌شده'),
              ),
            ],
            DropdownButtonFormField<String>(value: coverStyle, decoration: const InputDecoration(labelText: 'طرح جلد'),
              items: const [DropdownMenuItem(value: 'black', child: Text('مشکی کلاسیک')), DropdownMenuItem(value: 'pink', child: Text('صورتی لطیف')), DropdownMenuItem(value: 'green', child: Text('سبز طبیعت')), DropdownMenuItem(value: 'floral', child: Text('گل‌دار'))],
              onChanged: (v) => refresh(() => coverStyle = v ?? 'pink')),
            DropdownButtonFormField<String>(value: pageStyle, decoration: const InputDecoration(labelText: 'طرح صفحات داخلی'),
              items: const [
                DropdownMenuItem(value: 'cream', child: Text('کرم ساده')),
                DropdownMenuItem(value: 'pink', child: Text('صورتی روشن')),
                DropdownMenuItem(value: 'green', child: Text('سبز روشن')),
                DropdownMenuItem(value: 'floral', child: Text('گل‌دار')),
                DropdownMenuItem(value: 'lavender', child: Text('یاسی ملایم')),
                DropdownMenuItem(value: 'blue', child: Text('آبی آسمانی')),
                DropdownMenuItem(value: 'mint', child: Text('نعنایی')),
                DropdownMenuItem(value: 'peach', child: Text('هلویی')),
                DropdownMenuItem(value: 'gray', child: Text('طوسی روشن')),
              ],
              onChanged: (v) => refresh(() => pageStyle = v ?? 'cream')),
            DropdownButtonFormField<String>(
              value: pageBorderStyle,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'کادر صفحه'),
              items: List.generate(_pageBorderNames.length, (i) => DropdownMenuItem(
                value: _pageBorderIdAt(i),
                child: Text(_pageBorderNames[i]),
              )),
              onChanged: (v) => refresh(() => pageBorderStyle = v ?? 'b01')),
            DropdownButtonFormField<String>(value: fontStyle, decoration: const InputDecoration(labelText: 'فونت نوشته‌ها'),
              items: const [DropdownMenuItem(value: 'vazir', child: Text('وزیرمتن فارسی')), DropdownMenuItem(value: 'serif', child: Text('سریف کلاسیک')), DropdownMenuItem(value: 'round', child: Text('گرد و دوستانه'))],
              onChanged: (v) => refresh(() => fontStyle = v ?? 'vazir')),
            const SizedBox(height: 8),
            Container(
              height: 110, width: double.infinity,
              decoration: BoxDecoration(
                color: _coverColor(coverStyle), borderRadius: BorderRadius.circular(12),
                image: coverImageBase64 == null ? null : DecorationImage(
                  image: MemoryImage(base64Decode(coverImageBase64!)), fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.28), BlendMode.darken),
                ),
              ),
              child: Center(child: Text(title.text.isEmpty ? 'عنوان کتاب' : title.text,
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
            ),
          ])), 
        ])),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx, false);
              _importBookFromFile();
            },
            child: const Text('ورود کتاب از فایل'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
        ],
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty) {
      setState(() {
        if (book == null) {
          books.add(Book(id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title.text.trim(), description: desc.text.trim(),
            readPrice: int.tryParse(read.text) ?? 0, pdfPrice: int.tryParse(pdf.text) ?? 0,
            author: author.text.trim(), coverStyle: coverStyle, pageStyle: pageStyle, pageBorderStyle: pageBorderStyle, fontStyle: fontStyle,
            coverImageBase64: coverImageBase64));
        } else {
          book.title = title.text.trim();
          book.description = desc.text.trim();
          book.author = author.text.trim(); book.coverStyle = coverStyle; book.pageStyle = pageStyle; book.pageBorderStyle = pageBorderStyle; book.fontStyle = fontStyle;
          book.coverImageBase64 = coverImageBase64;
          book.readPrice = int.tryParse(read.text) ?? 0;
          book.pdfPrice = int.tryParse(pdf.text) ?? 0;
        }
      });
      await _saveBooks();
    }
    title.dispose(); desc.dispose(); read.dispose(); pdf.dispose(); author.dispose();
  }


  Future<void> _showLanguagePicker() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(_uiText(appLanguage, 'انتخاب زبان', 'Choose language', 'اختر اللغة')),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'fa'),
            child: const ListTile(leading: Text('🇮🇷'), title: Text('فارسی'))),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'en'),
            child: const ListTile(leading: Text('🇬🇧'), title: Text('English'))),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'ar'),
            child: const ListTile(leading: Text('🇸🇦'), title: Text('العربية'))),
        ],
      ),
    );
    if (selected == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('donya_app_language_v1', selected);
    if (mounted) setState(() => appLanguage = selected);
  }

  void _openManagementSection(String section) {
    if (section == 'تنظیمات ظاهری') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AppearanceSettingsPage()));
      return;
    }
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ManagementSectionPage(
        title: section,
        bookCount: books.length,
        onChangePassword: _changeAdminPin,
      ),
    ));
  }

  Future<void> _deleteBook(Book book) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف کتاب'),
        content: Text('کتاب «${book.title}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (yes == true) {
      setState(() => books.removeWhere((b) => b.id == book.id));
      final prefs = await SharedPreferences.getInstance();
      final deletedIds = prefs.getStringList('donya_deleted_book_ids_v1') ?? <String>[];
      if (!deletedIds.contains(book.id)) deletedIds.add(book.id);
      await prefs.setStringList('donya_deleted_book_ids_v1', deletedIds);
      await _saveBooks();
    }
  }

  Future<void> _chooseBookToEdit() async {
    if (books.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('کتابی برای ویرایش وجود ندارد.')));
      return;
    }
    final selected = await showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold))),
          for (final item in books)
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: Color(0xFF7656A5)),
              title: Text(item.title),
              onTap: () => Navigator.pop(ctx, item),
            ),
        ]),
      ),
    );
    if (selected != null && mounted) await _editBook(book: selected);
  }

  Future<void> _chooseBookToDelete() async {
    if (books.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('کتابی برای حذف وجود ندارد.')));
      return;
    }
    final selected = await showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('کتابی را برای حذف کامل انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold))),
          for (final item in books)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(item.title),
              onTap: () => Navigator.pop(ctx, item),
            ),
        ]),
      ),
    );
    if (selected != null && mounted) await _deleteBook(selected);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: appLanguage == 'en' ? TextDirection.ltr : TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: _appAccentColor,
        foregroundColor: Colors.white,
        title: const Text('دنیای رنگی من', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true,
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: _uiText(appLanguage, 'خروج مدیر', 'Sign out admin', 'تسجيل خروج المدير'),
              onPressed: () => setState(() => isAdmin = false),
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                color: const Color(0xFF7656A5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_stories, color: Colors.white, size: 34),
                    SizedBox(height: 12),
                    Text('دنیای رنگی من', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text(_uiText(appLanguage, 'کتابخانه و دنیای نوشته‌ها', 'Library & your writing world', 'المكتبة وعالم كتاباتك'), style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
                title: Text(_uiText(appLanguage, 'کتابخانه', 'Library', 'المكتبة')),
                onTap: () => Navigator.pop(context),
              ),
              ExpansionTile(
                leading: const Icon(Icons.category_outlined),
                title: Text(_uiText(appLanguage, 'دسته‌بندی کتاب‌ها', 'Book categories', 'تصنيفات الكتب')),
                children: [
                  ListTile(
                    leading: const Icon(Icons.apps),
                    title: Text(_uiText(appLanguage, 'همه کتاب‌ها', 'All books', 'كل الكتب')),
                    onTap: () { Navigator.pop(context); setState(() => selectedCategory = null); },
                  ),
                  for (final category in _libraryCategories)
                    ListTile(
                      dense: true,
                      title: Text(_categoryTitle(category, appLanguage)),
                      selected: selectedCategory == category,
                      onTap: () { Navigator.pop(context); setState(() => selectedCategory = category); },
                    ),
                ],
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(_uiText(appLanguage, 'زبان', 'Language', 'اللغة')),
                subtitle: Text(appLanguage == 'fa' ? 'فارسی' : (appLanguage == 'en' ? 'English' : 'العربية')),
                onTap: () { Navigator.pop(context); _showLanguagePicker(); },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(_uiText(appLanguage, 'حساب کاربری', 'Account', 'الحساب')),
                onTap: () { Navigator.pop(context); _showAccount(); },
              ),
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(_uiText(appLanguage, 'خرید اشتراک', 'Subscription', 'الاشتراك')),
                onTap: () { Navigator.pop(context); _showSubscription(); },
              ),
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: Text(_uiText(appLanguage, 'فعالیت من', 'My activity', 'نشاطي')),
                onTap: () { Navigator.pop(context); _showActivity(); },
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(_uiText(appLanguage, 'شارژ کیف پول', 'Wallet', 'المحفظة')),
                onTap: () { Navigator.pop(context); _showWallet(); },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(_uiText(appLanguage, 'پرداخت‌ها', 'Payments', 'المدفوعات')),
                onTap: () { Navigator.pop(context); _showPayments(); },
              ),
              ListTile(
                leading: const Icon(Icons.group_add_outlined),
                title: Text(_uiText(appLanguage, 'دعوت دوستان', 'Invite friends', 'دعوة الأصدقاء')),
                onTap: () { Navigator.pop(context); _inviteFriends(); },
              ),
              ListTile(
                leading: const Icon(Icons.edit_document),
                title: const Text('خودت بنویس'),
                subtitle: Text(_uiText(appLanguage, 'ارسال کتاب برای بررسی و انتشار', 'Submit a book for review and publication', 'أرسل كتاباً للمراجعة والنشر')),
                onTap: () { Navigator.pop(context); _writeBookSubmission(); },
              ),
              const Divider(),
              if (!isAdmin)
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('ورود مدیر'),
                  subtitle: Text(_uiText(appLanguage, 'بخش مدیریت فقط برای مدیر', 'Management is for the admin only', 'الإدارة مخصصة للمدير فقط')),
                  onTap: () {
                    Navigator.pop(context);
                    _adminLogin();
                  },
                ),
              if (isAdmin) ...[
                ListTile(
                  leading: const Icon(Icons.dashboard_customize_rounded, color: Color(0xFF7656A5)),
                  title: Text(_uiText(appLanguage, 'پنل مدیریت کتابخانه', 'Library admin panel', 'لوحة إدارة المكتبة')),
                  subtitle: Text(_uiText(appLanguage, 'داشبورد مدیریت و پنل مالک', 'Admin dashboard and owner panel', 'لوحة المدير والمالك')),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => AdminDashboardPage(
                        bookTitles: books.map((book) => book.title).toList(),
                        onAddBook: () => _editBook(),
                        onEditBooks: () async {
                          if (books.isEmpty) return;
                          final selected = await showModalBottomSheet<Book>(
                            context: context,
                            builder: (ctx) => SafeArea(
                              child: ListView(shrinkWrap: true, children: [
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                for (final item in books)
                                  ListTile(
                                    leading: const Icon(Icons.menu_book_outlined),
                                    title: Text(item.title),
                                    onTap: () => Navigator.pop(ctx, item),
                                  ),
                              ]),
                            ),
                          );
                          if (selected != null && mounted) await _editBook(book: selected);
                        },
                        onManageChapters: () async {
                          if (books.isEmpty) return;
                          final selected = await showModalBottomSheet<Book>(
                            context: context,
                            builder: (ctx) => SafeArea(
                              child: ListView(shrinkWrap: true, children: [
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text('کتاب موردنظر را انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                for (final item in books)
                                  ListTile(
                                    leading: const Icon(Icons.menu_book_outlined),
                                    title: Text(item.title),
                                    onTap: () => Navigator.pop(ctx, item),
                                  ),
                              ]),
                            ),
                          );
                          if (selected != null && mounted) {
                            await Navigator.push(context, MaterialPageRoute(
                              builder: (_) => BookPage(book: selected, isAdmin: true, onChanged: _saveBooks),
                            ));
                            if (mounted) setState(() {});
                          }
                        },
                        onReviewSubmissions: _reviewSubmissions,
                        onChangePassword: _changeAdminPin,
                        onOpenOwnerPanel: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => OwnerControlPanelPage(
                              onChangePassword: _changeAdminPin,
                              onOpenSection: (section) => _openManagementSection(section),
                            ),
                          ));
                        },
                        onOpenSection: (section) => _openManagementSection(section),
                      ),
                    ));
                  },
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('مدیریت (فقط مدیر)', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7656A5))),
                ),
                ListTile(
                  leading: const Icon(Icons.inbox_outlined),
                  title: Text(_uiText(appLanguage, 'بررسی نوشته‌های کاربران', 'Review user submissions', 'مراجعة مشاركات المستخدمين')),
                  onTap: () { Navigator.pop(context); _reviewSubmissions(); },
                ),
                ListTile(
                  leading: const Icon(Icons.add_box_outlined),
                  title: Text(_uiText(appLanguage, 'افزودن کتاب', 'Add a book', 'إضافة كتاب')),
                  onTap: () {
                    Navigator.pop(context);
                    _editBook();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text(_uiText(appLanguage, 'ویرایش کتاب‌ها و ظاهرشان', 'Edit books and covers', 'تعديل الكتب وأغلفتها')),
                  onTap: () async {
                    Navigator.pop(context);
                    if (books.isEmpty) return;
                    final selected = await showModalBottomSheet<Book>(
                      context: context,
                      builder: (ctx) => SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            for (final item in books)
                              ListTile(
                                leading: const Icon(Icons.menu_book_outlined),
                                title: Text(item.title),
                                onTap: () => Navigator.pop(ctx, item),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (selected != null && mounted) await _editBook(book: selected);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
                  title: Text(_uiText(appLanguage, 'حذف کامل کتاب', 'Delete a complete book', 'حذف كتاب بالكامل')),
                  subtitle: Text(_uiText(appLanguage, 'حذف کتاب و تمام فصل‌های آن', 'Delete a book and all its chapters', 'حذف الكتاب وجميع فصوله')),
                  onTap: () {
                    Navigator.pop(context);
                    _chooseBookToDelete();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.library_add_check_outlined),
                  title: Text(_uiText(appLanguage, 'مدیریت فصل‌ها و متن کتاب', 'Manage chapters and book text', 'إدارة الفصول ونص الكتاب')),
                  onTap: () async {
                    Navigator.pop(context);
                    if (books.isEmpty) return;
                    final selected = await showModalBottomSheet<Book>(
                      context: context,
                      builder: (ctx) => SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('کتاب موردنظر را انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            for (final item in books)
                              ListTile(
                                leading: const Icon(Icons.menu_book_outlined),
                                title: Text(item.title),
                                onTap: () => Navigator.pop(ctx, item),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (selected != null && mounted) {
                      await Navigator.push(context, MaterialPageRoute(
                        builder: (_) => BookPage(book: selected, isAdmin: true, onChanged: _saveBooks),
                      ));
                      if (mounted) setState(() {});
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(_uiText(appLanguage, 'تنظیمات مدیر و تغییر رمز', 'Admin settings & password', 'إعدادات المدير وكلمة المرور')),
                  onTap: () { Navigator.pop(context); _changeAdminPin(); },
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(_uiText(appLanguage, 'خروج از مدیریت', 'Exit admin mode', 'الخروج من وضع المدير')),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => isAdmin = false);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : UserHomeExperience(
              books: books,
              language: appLanguage,
              isAdmin: isAdmin,
              onEditBook: (book) => _editBook(book: book),
              onDeleteBook: _deleteBook,
              selectedCategory: selectedCategory,
              onSelectCategory: (value) => setState(() => selectedCategory = value),
              onOpenBook: (book) async {
                await Navigator.push(context, MaterialPageRoute(
                  builder: (_) => BookPage(book: book, isAdmin: isAdmin, onChanged: _saveBooks),
                ));
                if (mounted) setState(() {});
              },
              onWriteBook: _writeBookSubmission,
              onFeedback: _sendFeedback,
              onMySubmissions: _mySubmissions,
               onAddBook: () => _editBook(),
            ),
    ),
  );
}



class AppearanceSettingsPage extends StatefulWidget {
  const AppearanceSettingsPage({super.key});
  @override
  State<AppearanceSettingsPage> createState() => _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<AppearanceSettingsPage> {
  static const _colors = <(String, Color)>[
    ('بنفش یاسی', Color(0xFF7656A5)), ('سبز زمردی', Color(0xFF287A61)),
    ('آبی اقیانوسی', Color(0xFF286A9B)), ('صورتی گل‌بهی', Color(0xFFB94E78)),
    ('زرشکی', Color(0xFF8D3455)), ('قهوه‌ای گرم', Color(0xFF8B5E3C)),
    ('فیروزه‌ای', Color(0xFF168A91)), ('سرمه‌ای', Color(0xFF35466E)),
  ];
  static const _fonts = <(String, String)>[
    ('پیش‌فرض گوشی', ''), ('سریف کلاسیک', 'serif'),
    ('گرد و دوستانه', 'sans-serif-rounded'), ('ساده و خوانا', 'sans-serif'),
    ('باریک', 'sans-serif-condensed'), ('تک‌فاصله', 'monospace'),
  ];
  late Color selectedColor;
  late String selectedFont;
  String selectedStyle = 'soft';

  @override
  void initState() {
    super.initState();
    selectedColor = _appAccentColor;
    selectedFont = _appFontFamily;
    _loadStyle();
  }

  Future<void> _loadStyle() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => selectedStyle = prefs.getString('donya_app_layout_v1') ?? 'soft');
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('donya_app_accent_v1', selectedColor.toARGB32());
    await prefs.setString('donya_app_font_v1', selectedFont);
    await prefs.setString('donya_app_layout_v1', selectedStyle);
    _appAccentColor = selectedColor;
    _appFontFamily = selectedFont;
    _appLayoutStyle = selectedStyle;
    _appearanceRevision.value++;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تنظیمات ظاهری ذخیره شد.')),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(backgroundColor: selectedColor, foregroundColor: Colors.white,
        title: const Text('تنظیمات ظاهری')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('رنگ اصلی برنامه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final item in _colors)
              InkWell(
                onTap: () => setState(() => selectedColor = item.$2),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 104, padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: item.$2.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: selectedColor == item.$2 ? item.$2 : Colors.black12,
                      width: selectedColor == item.$2 ? 2 : 1),
                  ),
                  child: Column(children: [
                    CircleAvatar(backgroundColor: item.$2, radius: 17),
                    const SizedBox(height: 5), Text(item.$1, style: const TextStyle(fontSize: 11)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 22),
          const Text('فونت برنامه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: selectedFont, isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [for (final font in _fonts) DropdownMenuItem(value: font.$2, child: Text(font.$1))],
            onChanged: (value) => setState(() => selectedFont = value ?? ''),
          ),
          const SizedBox(height: 22),
          const Text('طرح نمایش کتابخانه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          RadioListTile<String>(value: 'soft', groupValue: selectedStyle,
            title: const Text('نرم و گرد'), subtitle: const Text('گوشه‌های گرد و فاصله‌گذاری لطیف'),
            onChanged: (value) => setState(() => selectedStyle = value ?? 'soft')),
          RadioListTile<String>(value: 'classic', groupValue: selectedStyle,
            title: const Text('کلاسیک'), subtitle: const Text('ظاهر ساده و رسمی‌تر'),
            onChanged: (value) => setState(() => selectedStyle = value ?? 'classic')),
          const SizedBox(height: 12),
          Card(color: selectedColor.withValues(alpha: .10), child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              Icon(Icons.auto_stories_rounded, size: 38, color: selectedColor),
              const SizedBox(height: 8),
              Text('پیش‌نمایش دنیای رنگی من',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: selectedColor,
                  fontFamily: selectedFont.isEmpty ? null : selectedFont)),
              const SizedBox(height: 4),
              Text('کتابخانه‌ای با رنگ، طرح و نوشته دلخواه شما', textAlign: TextAlign.center,
                style: TextStyle(fontFamily: selectedFont.isEmpty ? null : selectedFont)),
            ]),
          )),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: selectedColor, minimumSize: const Size.fromHeight(50)),
            onPressed: _save, icon: const Icon(Icons.save_outlined), label: const Text('ذخیره تنظیمات')),
        ],
      ),
    ),
  );
}

class AudioLibraryPage extends StatefulWidget {
  const AudioLibraryPage({super.key, required this.books});
  final List<Book> books;

  @override
  State<AudioLibraryPage> createState() => _AudioLibraryPageState();
}

class _AudioLibraryPageState extends State<AudioLibraryPage> {
  final FlutterTts _tts = FlutterTts();
  static const Color _purple = Color(0xFF5420C8);
  static const Color _deepPurple = Color(0xFF351080);
  static const List<Map<String, dynamic>> _readingStyles = [
    {'id': 'calm', 'title': 'آرام و شمرده', 'rate': 0.38, 'pitch': 0.92},
    {'id': 'normal', 'title': 'معمولی', 'rate': 0.48, 'pitch': 1.0},
    {'id': 'lively', 'title': 'شاد و پرانرژی', 'rate': 0.56, 'pitch': 1.08},
  ];

  List<Map<String, dynamic>> _voices = [];
  String? _voiceKey;
  String _styleId = 'normal';
  String? _bookId;
  String? _chapterId;
  bool _loading = true;
  bool _speaking = false;
  String? _error;

  Book? get _selectedBook {
    for (final book in widget.books) {
      if (book.id == _bookId) return book;
    }
    return widget.books.isEmpty ? null : widget.books.first;
  }

  Chapter? get _selectedChapter {
    final chapters = _selectedBook?.chapters ?? const <Chapter>[];
    for (final chapter in chapters) {
      if (chapter.id == _chapterId) return chapter;
    }
    return chapters.isEmpty ? null : chapters.first;
  }

  Map<String, dynamic>? get _selectedVoice {
    for (final voice in _voices) {
      if ('${voice['name']}|${voice['locale']}' == _voiceKey) return voice;
    }
    return _voices.isEmpty ? null : _voices.first;
  }

  Map<String, dynamic> get _selectedStyle =>
      _readingStyles.firstWhere((style) => style['id'] == _styleId);

  @override
  void initState() {
    super.initState();
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('fa-IR');
      final raw = await _tts.getVoices;
      final voices = <Map<String, dynamic>>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            final voice = Map<String, dynamic>.from(item);
            final locale = (voice['locale'] ?? '').toString().toLowerCase();
            if (locale.startsWith('fa')) voices.add(voice);
          }
        }
      }
      voices.sort((a, b) => (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()));
      if (!mounted) return;
      setState(() {
        _voices = voices;
        if (voices.isNotEmpty) {
          _voiceKey = '${voices.first['name']}|${voices.first['locale']}';
        } else {
          _error = 'صدای فارسی در موتور گفتار این گوشی پیدا نشد. برنامه تلاش می‌کند از تنظیمات پیش‌فرض موتور گفتار استفاده کند؛ نتیجه به پشتیبانی گوشی بستگی دارد.';
        }
        _loading = false;
      });
      if (voices.isNotEmpty) await _applyVoiceAndStyle();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'راه‌اندازی صدای فارسی ممکن نشد. موتور گفتار گوشی را بررسی کن.';
      });
    }
  }

  Future<void> _applyVoiceAndStyle() async {
    final voice = _selectedVoice;
    if (voice != null) {
      await _tts.setVoice({
        'name': voice['name'].toString(),
        'locale': voice['locale'].toString(),
      });
    }
    final style = _selectedStyle;
    await _tts.setSpeechRate(style['rate'] as double);
    await _tts.setPitch(style['pitch'] as double);
  }

  Future<void> _speakText(String text) async {
    if (text.trim().isEmpty) {
      _showMessage('متنی برای خواندن در این فصل وجود ندارد.');
      return;
    }
    try {
      await _tts.stop();
      if (_voices.isNotEmpty) {
        await _applyVoiceAndStyle();
      } else {
        await _tts.setLanguage('fa-IR');
        await _tts.setSpeechRate(_selectedStyle['rate'] as double);
        await _tts.setPitch(_selectedStyle['pitch'] as double);
      }
      if (mounted) setState(() => _speaking = true);
      // متن‌های طولانی به قسمت‌های کوچک‌تر تقسیم می‌شوند تا محدودیت موتور گفتار رعایت شود.
      final chunks = <String>[];
      var remaining = text.trim();
      while (remaining.length > 2500) {
        var cut = remaining.lastIndexOf(' ', 2500);
        if (cut < 1200) cut = 2500;
        chunks.add(remaining.substring(0, cut));
        remaining = remaining.substring(cut).trimLeft();
      }
      if (remaining.isNotEmpty) chunks.add(remaining);
      for (final chunk in chunks) {
        if (!mounted || !_speaking) break;
        await _tts.speak(chunk);
      }
    } catch (_) {
      _showMessage('پخش صدا با خطا روبه‌رو شد. دوباره امتحان کن.');
    } finally {
      if (mounted) setState(() => _speaking = false);
    }
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    if (mounted) setState(() => _speaking = false);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = _selectedBook;
    final chapter = _selectedChapter;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFEDE4FF), Color(0xFFFFE9F3)]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(children: [
            Icon(Icons.headphones_rounded, size: 48, color: _purple),
            SizedBox(height: 8),
            Text('دنیای شنیدنی من', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _deepPurple)),
            SizedBox(height: 5),
            Text('کتاب را با صدای فارسی بشنو. اگر گوشی صدای فارسی نداشته باشد، برنامه تلاش می‌کند از موتور گفتار پیش‌فرض استفاده کند.',
              textAlign: TextAlign.center, style: TextStyle(height: 1.7)),
          ]),
        ),
        const SizedBox(height: 16),
        if (_loading) const Center(child: Padding(
          padding: EdgeInsets.all(18), child: CircularProgressIndicator(),
        )),
        if (_error != null) Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFF3D9), borderRadius: BorderRadius.circular(12)),
          child: Text(_error!, textAlign: TextAlign.right, style: const TextStyle(height: 1.6)),
        ),
        if (_voices.isNotEmpty) ...[
          const Text('انتخاب صدای گوینده', textAlign: TextAlign.right,
            style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            value: _voiceKey,
            isExpanded: true,
            decoration: const InputDecoration(filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
            items: _voices.map((voice) {
              final key = '${voice['name']}|${voice['locale']}';
              final name = (voice['name'] ?? 'صدای فارسی').toString();
              return DropdownMenuItem(value: key, child: Text(name, overflow: TextOverflow.ellipsis));
            }).toList(),
            onChanged: (value) async {
              if (value == null) return;
              setState(() => _voiceKey = value);
              await _applyVoiceAndStyle();
            },
          ),
          const SizedBox(height: 16),
          const Text('سبک خواندن', textAlign: TextAlign.right,
            style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: _readingStyles.map((style) => ChoiceChip(
              label: Text(style['title'] as String),
              selected: _styleId == style['id'],
              onSelected: (_) async {
                setState(() => _styleId = style['id'] as String);
                await _applyVoiceAndStyle();
              },
            )).toList(),
          ),
          const SizedBox(height: 16),
        ],
        const Text('انتخاب کتاب و فصل', textAlign: TextAlign.right,
          style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
        const SizedBox(height: 7),
        if (widget.books.isEmpty)
          const Text('هنوز کتابی در کتابخانه وجود ندارد.')
        else ...[
          DropdownButtonFormField<String>(
            value: book?.id,
            isExpanded: true,
            decoration: const InputDecoration(filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(), labelText: 'کتاب'),
            items: widget.books.map((item) => DropdownMenuItem(
              value: item.id, child: Text(item.title, overflow: TextOverflow.ellipsis),
            )).toList(),
            onChanged: (value) => setState(() {
              _bookId = value;
              _chapterId = null;
            }),
          ),
          const SizedBox(height: 10),
          if (book != null && book.chapters.isNotEmpty)
            DropdownButtonFormField<String>(
              value: chapter?.id,
              isExpanded: true,
              decoration: const InputDecoration(filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(), labelText: 'فصل'),
              items: book.chapters.map((item) => DropdownMenuItem(
                value: item.id, child: Text(item.title, overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (value) => setState(() => _chapterId = value),
            )
          else
            const Text('برای این کتاب هنوز فصلی ثبت نشده است.'),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: FilledButton.icon(
            onPressed: _loading || chapter == null || _speaking
                ? null : () => _speakText(chapter.body),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('خواندن فصل'),
          )),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _speaking ? _stopSpeaking : null,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('توقف'),
          ),
        ]),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _loading || _speaking
              ? null : () => _speakText('سلام! به دنیای شنیدنی من خوش آمدی. این نمونه صدای انتخاب‌شده برای کتاب‌خوانی است.'),
          icon: const Icon(Icons.volume_up_rounded),
          label: const Text('شنیدن نمونه صدا'),
        ),
        const SizedBox(height: 12),
        const Text('توجه: این نسخه هنوز به سرویس آنلاین تبدیل متن به گفتار متصل نیست؛ بنابراین پخش فارسی در گوشی‌هایی که موتور گفتارشان از فارسی پشتیبانی نمی‌کند تضمین‌شده نیست. سبک‌های آرام، معمولی و پرانرژی با تغییر سرعت و زیر و بمی ساخته می‌شوند.',
          textAlign: TextAlign.right, style: TextStyle(fontSize: 11, height: 1.7, color: Colors.black54)),
      ],
    );
  }
}

class UserHomeExperience extends StatefulWidget {
  const UserHomeExperience({
    super.key,
    required this.books,
    required this.language,
    required this.isAdmin,
    required this.onEditBook,
    required this.onDeleteBook,
    required this.selectedCategory,
    required this.onSelectCategory,
    required this.onOpenBook,
    required this.onWriteBook,
    required this.onFeedback,
    required this.onMySubmissions,
    required this.onAddBook,
  });

  final List<Book> books;
  final String language;
  final bool isAdmin;
  final Future<void> Function(Book) onEditBook;
  final Future<void> Function(Book) onDeleteBook;
  final String? selectedCategory;
  final ValueChanged<String?> onSelectCategory;
  final ValueChanged<Book> onOpenBook;
  final VoidCallback onWriteBook;
  final VoidCallback onFeedback;
  final VoidCallback onMySubmissions;
  final Future<void> Function() onAddBook;

  @override
  State<UserHomeExperience> createState() => _UserHomeExperienceState();
}

class _UserHomeExperienceState extends State<UserHomeExperience> {
  static const _favoritesKey = 'donya_user_favorites_v1';
  static const _purple = Color(0xFF5420C8);
  static const _deepPurple = Color(0xFF351080);
  static const _page = Color(0xFFFAF6FF);
  int _tab = 0;
  String _query = '';
  String? _selectedCategory;
  Set<String> _favorites = {};
  bool _favoritesLoaded = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.selectedCategory;
    _loadFavorites();
  }

  @override
  void didUpdateWidget(covariant UserHomeExperience oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory) {
      _selectedCategory = widget.selectedCategory;
    }
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favorites = (prefs.getStringList(_favoritesKey) ?? <String>[]).toSet();
      _favoritesLoaded = true;
    });
  }

  Future<void> _toggleFavorite(Book book) async {
    setState(() {
      if (_favorites.contains(book.id)) {
        _favorites.remove(book.id);
      } else {
        _favorites.add(book.id);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favorites.toList());
  }

  static const Map<String, List<String>> _categoryKeywords = {
    'علمی و آموزشی': ['علم', 'آموزش', 'دانش', 'پژوهش', 'یادگیری'],
    'علمی‌تخیلی': ['تخیلی', 'فضا', 'آینده', 'ربات', 'جهان'],
    'ادبیات و رمان': ['رمان', 'ادبی', 'داستان'],
    'عاشقانه': ['عاشق', 'عشق', 'احساس'],
    'تاریخی': ['تاریخ', 'تاریخی', 'باستان'],
    'معمایی و جنایی': ['معما', 'جنایی', 'راز', 'کارآگاه'],
    'فانتزی و ماجراجویی': ['فانتزی', 'جادو', 'ماجراجویی', 'افسانه'],
    'ترسناک و هیجانی': ['ترسناک', 'وحشت', 'هیجان'],
    'روان‌شناسی و خودشناسی': ['روان', 'خودشناسی', 'شخصیت', 'ذهن'],
    'موفقیت و انگیزشی': ['موفقیت', 'انگیزه', 'هدف', 'پیشرفت'],
    'کودک و نوجوان': ['کودک', 'نوجوان', 'قصه کودک'],
    'قصه کودکانه': ['قصه کودکانه', 'داستان کودکانه', 'قصه'],
    'شعر کودکانه': ['شعر کودکانه', 'شعرهای کودکانه', 'لالایی'],
    'ادبیات خارجی': ['ادبیات خارجی', 'aesop', 'alice', 'ازوپ', 'آلیس'],
    'شعر و ادبیات کلاسیک': ['شعر', 'غزل', 'مثنوی', 'کلاسیک'],
    'زندگی‌نامه و خاطرات': ['زندگی‌نامه', 'خاطرات', 'زندگی نامه'],
    'داستان کوتاه': ['داستان کوتاه', 'داستانک'],
    'طنز و سرگرمی': ['طنز', 'سرگرمی', 'کمدی'],
  };

  List<Book> get _filteredBooks {
    final q = _query.trim().toLowerCase();
    return widget.books.where((b) {
      final searchable = '${b.title} ${b.author} ${b.description}'.toLowerCase();
      final matchesQuery = q.isEmpty || searchable.contains(q);
      final keywords = widget.selectedCategory == null ? null : _categoryKeywords[widget.selectedCategory!];
      final matchesCategory = keywords == null || keywords.any((word) => searchable.contains(word));
      return matchesQuery && matchesCategory;
    }).toList();
  }

  List<Book> get _favoriteBooks =>
      widget.books.where((b) => _favorites.contains(b.id)).toList();

  void _openSpecialOffers() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => SpecialOffersPage(
        books: widget.books,
        onOpenBook: widget.onOpenBook,
        isAdmin: widget.isAdmin,
        onAddBook: widget.onAddBook,
        onDeleteBook: widget.onDeleteBook,
        onEditBook: widget.onEditBook,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _homePage(),
      _booksPage(),
      _favoritesPage(),
      _audioPage(),
      _supportPage(),
    ];
    return Scaffold(
      backgroundColor: _page,
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  Widget _bottomNavigation() {
    final labels = [
      _uiText(widget.language, 'خانه', 'Home', 'الرئيسية'),
      _uiText(widget.language, 'کتاب‌ها', 'Books', 'الكتب'),
      _uiText(widget.language, 'علاقه‌مندی‌ها', 'Favorites', 'المفضلة'),
      _uiText(widget.language, 'کتاب صوتی', 'Audiobooks', 'الكتب الصوتية'),
      _uiText(widget.language, 'پشتیبانی', 'Support', 'الدعم'),
    ];
    const icons = [Icons.home_rounded, Icons.menu_book_rounded, Icons.favorite_rounded, Icons.headphones_rounded, Icons.support_agent_rounded];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        boxShadow: [BoxShadow(color: _purple.withOpacity(.12), blurRadius: 18, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: List.generate(labels.length, (i) {
              final active = _tab == i;
              return Expanded(child: InkWell(
                onTap: () => setState(() => _tab = i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icons[i], size: 25, color: active ? _purple : const Color(0xFF9B91AE)),
                    const SizedBox(height: 4),
                    Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, fontWeight: active ? FontWeight.bold : FontWeight.w500,
                        color: active ? _purple : const Color(0xFF766D84))),
                    if (active) Container(margin: const EdgeInsets.only(top: 4), width: 28, height: 3,
                      decoration: BoxDecoration(color: _purple, borderRadius: BorderRadius.circular(4))),
                  ],
                ),
              ));
            }),
          ),
        ),
      ),
    );
  }

  Widget _homePage() {
    final books = _filteredBooks;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _searchBox()),
        SliverToBoxAdapter(child: _welcomeBanner()),
        SliverToBoxAdapter(child: _shortcutTiles()),
        SliverToBoxAdapter(child: _categorySection()),
        SliverToBoxAdapter(child: _sectionHeader('کتاب‌های پیشنهادی', Icons.star_rounded, onSeeAll: () => setState(() => _tab = 1))),
        SliverToBoxAdapter(child: _horizontalBooks(books)),
        SliverToBoxAdapter(child: _specialOfferBanner()),
        SliverToBoxAdapter(child: _sectionHeader('داستان‌های پرطرفدار', Icons.workspace_premium_rounded, onSeeAll: () => setState(() => _tab = 1))),
        SliverToBoxAdapter(child: _horizontalBooks(books.reversed.toList())),
        const SliverToBoxAdapter(child: SizedBox(height: 18)),
      ],
    );
  }

  Widget _categorySection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Row(children: [
          const Spacer(),
          Text(_uiText(widget.language, 'دسته‌بندی کتاب‌ها', 'Book categories', 'تصنيفات الكتب'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _deepPurple)),
          const SizedBox(width: 6),
          const Icon(Icons.category_rounded, color: _purple),
        ]),
        if (_selectedCategory != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () { setState(() => _selectedCategory = null); widget.onSelectCategory(null); },
              icon: const Icon(Icons.close, size: 16),
              label: Text(_uiText(widget.language, 'دسته انتخاب‌شده: $_selectedCategory  •  نمایش همه', 'Selected: $_selectedCategory  •  Show all', 'المحدد: ${_categoryTitle(_selectedCategory!, widget.language)}  •  عرض الكل')),
            ),
          ),
        if (_selectedCategory != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_uiText(widget.language, 'نتایج دسته «$_selectedCategory» بر اساس عنوان و توضیحات کتاب‌ها نمایش داده می‌شود.', 'Books matching “$_selectedCategory” are shown by title and description.', 'تُعرض الكتب المطابقة لـ «${_categoryTitle(_selectedCategory!, widget.language)}» حسب العنوان والوصف.'),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 10, color: Colors.black54)),
          ),
      ]),
    );
  }

  Widget _searchBox() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: TextField(
      textDirection: widget.language == 'en' ? TextDirection.ltr : TextDirection.rtl,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: _uiText(widget.language, 'جست‌وجو در کتاب‌ها...', 'Search books...', 'ابحث في الكتب...'),
        prefixIcon: const Icon(Icons.search_rounded, color: _purple),
        filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
      ),
    ),
  );

  Widget _welcomeBanner() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
    height: 150,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
        colors: [Color(0xFFFFE6B8), Color(0xFFFFF8E8), Color(0xFFE7F3FF)]),
      border: Border.all(color: const Color(0xFFFFD98A)),
    ),
    child: Stack(children: [
      Positioned(left: 12, bottom: 8, child: Icon(Icons.auto_awesome, color: Colors.orange.shade300, size: 30)),
      Positioned(right: 14, top: 12, child: Icon(Icons.local_florist_rounded, color: Colors.green.shade300, size: 28)),
      Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(_uiText(widget.language, 'به دنیای رنگی من خوش آمدید ❤️', 'Welcome to My Colorful World ❤️', 'أهلاً بك في عالمي الملوّن ❤️'),
            textAlign: TextAlign.right, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: _deepPurple)),
          const SizedBox(height: 8),
          Text(_uiText(widget.language, 'با کتاب‌ها، دنیای بهتری بسازیم', 'Let’s build a better world with books', 'لنبنِ عالماً أجمل بالكتب'),
            style: TextStyle(fontSize: 13, color: _deepPurple)),
          const SizedBox(height: 10),
          Text(_uiText(widget.language, '${widget.books.length} کتاب در کتابخانه', '${widget.books.length} books in the library', '${widget.books.length} كتاب في المكتبة'), style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      ),
    ]),
  );

  Widget _shortcutTiles() {
    final tiles = [
      (_uiText(widget.language, 'کتاب‌های من', 'My books', 'كتبي'), Icons.menu_book_rounded, const Color(0xFFDDF2FF), () => setState(() => _tab = 1)),
      (_uiText(widget.language, 'داستان‌های جدید', 'New stories', 'قصص جديدة'), Icons.star_rounded, const Color(0xFFFFEBCB), () => setState(() => _tab = 1)),
      (_uiText(widget.language, 'علاقه‌مندی‌ها', 'Favorites', 'المفضلة'), Icons.favorite_rounded, const Color(0xFFFFE0F0), () => setState(() => _tab = 2)),
      (_uiText(widget.language, 'کتاب صوتی', 'Audiobooks', 'الكتب الصوتية'), Icons.headphones_rounded, const Color(0xFFECE2FF), () => setState(() => _tab = 3)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Row(children: tiles.map((item) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: item.$4,
            child: Container(
              height: 105,
              decoration: BoxDecoration(color: item.$3, borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _purple.withOpacity(.10))),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(item.$2, color: _purple, size: 31),
                const SizedBox(height: 8),
                Text(item.$1, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: _deepPurple)),
              ]),
            ),
          ),
        ),
      )).toList()),
    );
  }

  Widget _sectionHeader(String title, IconData icon, {VoidCallback? onSeeAll}) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
    child: Row(children: [
      if (onSeeAll != null) TextButton(onPressed: onSeeAll, child: Text(_uiText(widget.language, 'مشاهده همه', 'See all', 'عرض الكل'))),
      const Spacer(),
      Text(title == 'کتاب‌های پیشنهادی' ? _uiText(widget.language, title, 'Recommended books', 'كتب مقترحة') : title == 'داستان‌های پرطرفدار' ? _uiText(widget.language, title, 'Popular stories', 'قصص شائعة') : title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _deepPurple)),
      const SizedBox(width: 6),
      Icon(icon, color: _purple),
    ]),
  );

  Widget _horizontalBooks(List<Book> books) {
    if (books.isEmpty) return Padding(
      padding: const EdgeInsets.all(20), child: Center(child: Text(_uiText(widget.language, 'هنوز کتابی برای نمایش وجود ندارد.', 'No books to display yet.', 'لا توجد كتب للعرض بعد.'))),
    );
    return SizedBox(
      height: 180,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        scrollDirection: Axis.horizontal,
        itemCount: books.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => SizedBox(width: 130, child: _bookCard(books[i], compact: true)),
      ),
    );
  }

  IconData _coverIcon(Book book) {
    final title = book.title.toLowerCase();
    if (title.contains('ماهی') || title.contains('رود')) return Icons.water_rounded;
    if (title.contains('بادبادک') || title.contains('آسمان') || title.contains('ستاره')) return Icons.nights_stay_rounded;
    if (title.contains('گنجشک') || title.contains('پرنده')) return Icons.flutter_dash_rounded;
    if (title.contains('روباه') || title.contains('جنگل')) return Icons.forest_rounded;
    if (title.contains('شعر') || title.contains('لالایی')) return Icons.music_note_rounded;
    if (title.contains('آلیس') || title.contains('عجایب')) return Icons.auto_awesome_rounded;
    if (title.contains('نامه') || title.contains('عاشق')) return Icons.mail_rounded;
    if (title.contains('حکایت') || title.contains('ازوپ')) return Icons.menu_book_rounded;
    return Icons.auto_stories_rounded;
  }

  Widget _bookCard(Book book, {bool compact = false}) {
    final favorite = _favorites.contains(book.id);
    final coverRadius = BorderRadius.circular(_appLayoutStyle == 'classic' ? 5 : 15);
    return InkWell(
      borderRadius: BorderRadius.circular(_appLayoutStyle == 'classic' ? 5 : 17),
      onTap: () => widget.onOpenBook(book),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Stack(children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFE9DDFB),
              borderRadius: coverRadius,
              image: book.coverImageBase64 == null ? null : DecorationImage(
                image: MemoryImage(base64Decode(book.coverImageBase64!)), fit: BoxFit.cover),
              gradient: book.coverImageBase64 == null ? LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [_coverColor(book.coverStyle), _coverColor(book.coverStyle).withValues(alpha: .72)]) : null,
            ),
            child: book.coverImageBase64 == null ? Padding(
              padding: const EdgeInsets.fromLTRB(9, 12, 9, 10),
              child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Align(alignment: Alignment.topRight,
                  child: Icon(Icons.auto_awesome_rounded, color: Colors.white.withValues(alpha: .75), size: 15)),
                Icon(_coverIcon(book), color: Colors.white, size: compact ? 34 : 43),
                Text(book.title, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                Text(book.author.isEmpty ? 'دنیای رنگی من' : book.author,
                  maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: .82), fontSize: 8)),
              ]),
            ) : null,
          ),
          if (widget.isAdmin)
            Positioned(top: 4, right: 4, child: Material(
              color: Colors.white.withOpacity(.95),
              shape: const CircleBorder(),
              child: PopupMenuButton<String>(
                tooltip: 'گزینه‌های کتاب',
                padding: const EdgeInsets.all(4),
                icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF351080), size: 20),
                onSelected: (value) {
                  if (value == 'edit') widget.onEditBook(book);
                  if (value == 'delete') widget.onDeleteBook(book);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: ListTile(
                    dense: true, leading: Icon(Icons.edit_outlined), title: Text('ویرایش کتاب'))),
                  PopupMenuItem(value: 'delete', child: ListTile(
                    dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('حذف کتاب'))),
                ],
              ),
            )),
          Positioned(top: 5, left: 5, child: Material(
            color: Colors.white.withOpacity(.92), shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _toggleFavorite(book),
              child: Padding(padding: const EdgeInsets.all(5), child: Icon(
                favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 17, color: favorite ? Colors.pink : _purple)),
            ),
          )),
        ])),
        const SizedBox(height: 6),
        Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _deepPurple)),
        if (!compact) Text(book.author.isEmpty ? '${book.chapters.length} فصل' : book.author,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Colors.black54)),
      ]),
    );
  }

  Widget _specialOfferBanner() => InkWell(
    onTap: _openSpecialOffers,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      margin: const EdgeInsets.fromLTRB(14, 15, 14, 5),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFFFFD46E), Color(0xFFFFF0BE), Color(0xFFFFE1A2)]),
        border: Border.all(color: const Color(0xFFFFC64D)),
      ),
      child: Row(children: [
        const Icon(Icons.card_giftcard_rounded, size: 48, color: _purple),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_uiText(widget.language, 'پیشنهاد ویژه ⭐', 'Special picks ⭐', 'اختيارات مميزة ⭐'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _deepPurple)),
          SizedBox(height: 5),
          Text(_uiText(widget.language, 'کتاب‌های منتخب و پیشنهادهای تازه را ببینید', 'Explore selected books and new picks', 'اكتشف الكتب المختارة والاقتراحات الجديدة'), textAlign: TextAlign.right,
            style: TextStyle(fontSize: 11, color: _deepPurple)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: _purple, size: 17),
      ]),
    ),
  );

  Widget _booksPage() => Column(children: [
    _pageTitle('کتاب‌های من', 'کتاب موردنظرت را پیدا کن', Icons.menu_book_rounded),
    Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 10), child: _searchBox()),
    Expanded(child: _filteredBooks.isEmpty
      ? Center(child: Text(_uiText(widget.language, 'کتابی پیدا نشد.', 'No books found.', 'لم يتم العثور على كتب.')))
      : GridView.builder(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, childAspectRatio: .72, crossAxisSpacing: 9, mainAxisSpacing: 10),
          itemCount: _filteredBooks.length,
          itemBuilder: (_, i) => _bookCard(_filteredBooks[i]),
        )),
  ]);

  Widget _favoritesPage() => Column(children: [
    _pageTitle('علاقه‌مندی‌های من', 'کتاب‌هایی که دوست داری', Icons.favorite_rounded),
    Expanded(child: !_favoritesLoaded
      ? const Center(child: CircularProgressIndicator())
      : _favoriteBooks.isEmpty
        ? Center(child: Text(_uiText(widget.language, 'هنوز کتابی به علاقه‌مندی‌ها اضافه نکرده‌ای.', 'You have not added any favorites yet.', 'لم تضف أي كتب إلى المفضلة بعد.')))
        : GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, childAspectRatio: .72, crossAxisSpacing: 9, mainAxisSpacing: 10),
            itemCount: _favoriteBooks.length,
            itemBuilder: (_, i) => _bookCard(_favoriteBooks[i]),
          )),
  ]);

  Widget _audioPage() => AudioLibraryPage(books: widget.books);

  Widget _supportPage() => ListView(padding: const EdgeInsets.all(16), children: [
    _pageTitle('پشتیبانی', 'کنار شما هستیم', Icons.support_agent_rounded),
    _supportTile(Icons.chat_bubble_outline_rounded, 'ارسال پیام و پیشنهاد', 'نظر یا مشکل خود را برای ما بفرستید', widget.onFeedback),
    _supportTile(Icons.edit_note_rounded, 'خودت بنویس', 'ارسال نوشته برای بررسی و انتشار', widget.onWriteBook),
    _supportTile(Icons.fact_check_outlined, 'پیگیری نوشته‌ها', 'وضعیت نوشته‌های ارسالی را ببینید', widget.onMySubmissions),
    _supportTile(Icons.help_outline_rounded, 'راهنمای برنامه', 'راهنمای استفاده از کتابخانه', () => _showHelp()),
    const SizedBox(height: 14),
    Center(child: Text(_uiText(widget.language, 'دنیای رنگی من؛ همراه قصه‌ها و نوشته‌های شما ❤️', 'My Colorful World — stories and words with you ❤️', 'عالمي الملوّن؛ رفيق قصصكم وكتاباتكم ❤️'),
      textAlign: TextAlign.center, style: TextStyle(color: Colors.black54))),
  ]);

  Widget _pageTitle(String title, String subtitle, IconData icon) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [_purple, _deepPurple]),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
    ),
    child: Row(children: [
      Icon(icon, size: 34, color: Colors.white),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ])),
    ]),
  );

  Widget _supportTile(IconData icon, String title, String subtitle, VoidCallback action) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFEDE4FF), child: Icon(icon, color: _purple)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_left_rounded, color: _purple),
      onTap: action,
    ),
  );

  void _showHelp() {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('راهنمای دنیای رنگی من'),
      content: const Text('از بخش کتاب‌ها، کتاب دلخواهت را باز کن. با علامت قلب آن را به علاقه‌مندی‌ها اضافه کن. برای ارسال نوشته یا نظر، از بخش پشتیبانی استفاده کن.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
    ));
  }
}

class SpecialOffersPage extends StatefulWidget {
  const SpecialOffersPage({
    super.key,
    required this.books,
    required this.onOpenBook,
    required this.isAdmin,
    required this.onAddBook,
    required this.onDeleteBook,
    required this.onEditBook,
  });
  final List<Book> books;
  final ValueChanged<Book> onOpenBook;
  final bool isAdmin;
  final Future<void> Function() onAddBook;
  final Future<void> Function(Book) onDeleteBook;
  final Future<void> Function(Book) onEditBook;

  @override
  State<SpecialOffersPage> createState() => _SpecialOffersPageState();
}

class _SpecialOffersPageState extends State<SpecialOffersPage> {
  Future<Book?> _chooseBook(String title, IconData icon) async {
    if (widget.books.isEmpty) return null;
    return showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final book in widget.books)
            ListTile(
              leading: Icon(icon, color: const Color(0xFF5420C8)),
              title: Text(book.title),
              subtitle: Text(book.author),
              onTap: () => Navigator.pop(ctx, book),
            ),
        ]),
      ),
    );
  }

  Future<void> _runAdminAction(String action) async {
    if (action == 'new') {
      await widget.onAddBook();
      if (mounted) setState(() {});
      return;
    }
    final selected = await _chooseBook(
      action == 'delete' ? 'کتابی را برای حذف انتخاب کن' : 'کتابی را برای ویرایش انتخاب کن',
      action == 'delete' ? Icons.delete_outline : Icons.edit_outlined,
    );
    if (selected == null) return;
    if (action == 'delete') {
      await widget.onDeleteBook(selected);
    } else {
      await widget.onEditBook(selected);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFFFF8E8),
      appBar: AppBar(
        title: const Text('پیشنهاد ویژه'),
        backgroundColor: const Color(0xFF5420C8),
        foregroundColor: Colors.white,
        actions: [
          if (widget.isAdmin)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              tooltip: 'مدیریت پیشنهاد ویژه',
              onSelected: (value) {
                _runAdminAction(value);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'new', child: Text('جدید')),
                PopupMenuItem(value: 'delete', child: Text('حذف')),
                PopupMenuItem(value: 'edit', child: Text('ویرایش')),
              ],
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFFFFD46E), Color(0xFFFFF0BE)]),
          ),
          child: const Column(children: [
            Icon(Icons.card_giftcard_rounded, size: 54, color: Color(0xFF5420C8)),
            SizedBox(height: 10),
            Text('پیشنهادهای رنگارنگ برای شما', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF351080))),
            SizedBox(height: 6),
            Text('کتاب‌های منتخب دنیای رنگی من را ببینید.', textAlign: TextAlign.center),
          ]),
        ),
        const SizedBox(height: 16),
        if (widget.books.isEmpty)
          const Center(child: Text('هنوز کتابی برای پیشنهاد وجود ندارد.'))
        else
          for (final book in widget.books)
            Card(
              child: ListTile(
                leading: const Icon(Icons.auto_stories_rounded, color: Color(0xFF5420C8)),
                title: Text(book.title),
                subtitle: Text(book.author.isEmpty ? '${book.chapters.length} فصل' : book.author),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => widget.onOpenBook(book),
              ),
            ),
      ]),
    ),
  );
}

class BookPage extends StatefulWidget {
  const BookPage({super.key, required this.book, required this.isAdmin, required this.onChanged});
  final Book book;
  final bool isAdmin;
  final Future<void> Function() onChanged;
  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  static const _freePages = 2;

  Future<void> _editChapter({Chapter? chapter}) async {
    final title = TextEditingController(text: chapter?.title ?? '');
    final body = TextEditingController(text: chapter?.body ?? '');
    final target = chapter ?? Chapter(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'فصل جدید',
    );
    if (chapter == null) {
      widget.book.chapters.add(target);
      await widget.onChanged();
    }
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => ChapterEditorPage(
        titleController: title,
        bodyController: body,
        book: widget.book,
        onSettingsChanged: widget.onChanged,
        onAutoSave: () async {
          target.title = title.text.trim().isEmpty ? 'فصل بدون عنوان' : title.text.trim();
          target.body = body.text;
          await widget.onChanged();
        },
      ),
    ));
    if (saved == true) {
      target.title = title.text.trim().isEmpty ? 'فصل بدون عنوان' : title.text.trim();
      target.body = body.text;
      await widget.onChanged();
    } else if (chapter == null) {
      widget.book.chapters.removeWhere((c) => c.id == target.id);
      await widget.onChanged();
    }
    if (mounted) setState(() {});
    title.dispose();
    body.dispose();
  }

  Future<void> _deleteChapter(Chapter chapter) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف فصل'),
        content: Text('فصل «${chapter.title}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.book.chapters.removeWhere((item) => item.id == chapter.id);
      await widget.onChanged();
      if (mounted) setState(() {});
    }
  }

  List<String> _pages() {
    // هر خطی که نویسنده با Enter تمام می‌کند یک خط حساب می‌شود.
    // پس از ۱۶ خط، ادامه متن به صفحه بعد منتقل می‌شود.
    const linesPerPage = 16;
    final result = <String>[];
    for (final chapter in widget.book.chapters) {
      final lines = chapter.body.split('\n');
      var offset = 0;
      var firstPage = true;

      if (chapter.body.isEmpty) {
        result.add('${chapter.title}\n\n');
        continue;
      }

      while (offset < lines.length) {
        final end = (offset + linesPerPage).clamp(0, lines.length).toInt();
        final pageLines = lines.sublist(offset, end);
        final heading = firstPage ? '${chapter.title}\n\n' : '';
        result.add('$heading${pageLines.join('\n')}');
        offset = end;
        firstPage = false;
      }
    }
    if (result.isEmpty) return ['هنوز متنی برای این کتاب نوشته نشده است.'];
    return result;
  }

  Future<void> _exportPdf() async {
    final encodedFont = await rootBundle.loadString('assets/fonts/Vazirmatn-Regular.ttf.base64');
    final fontBytes = base64Decode(encodedFont);
    final font = pw.Font.ttf(ByteData.sublistView(fontBytes));
    final pdf = pw.Document();

    final coverColor = switch (widget.book.coverStyle) {
      'black' => pdfLib.PdfColor(0.16, 0.14, 0.17),
      'green' => pdfLib.PdfColor(0.25, 0.46, 0.36),
      'floral' => pdfLib.PdfColor(0.72, 0.36, 0.52),
      _ => pdfLib.PdfColor(0.85, 0.56, 0.68),
    };
    final pdfBodySize = widget.book.fontStyle == 'round' ? 13.0 : 12.0;
    final pdfLineSpacing = widget.book.fontStyle == 'serif' ? 8.0 : 6.0;
    final pageColor = switch (widget.book.pageStyle) {
      'pink' => pdfLib.PdfColor(1.0, 0.94, 0.96),
      'green' => pdfLib.PdfColor(0.94, 0.97, 0.94),
      'floral' => pdfLib.PdfColor(1.0, 0.96, 0.97),
      'lavender' => pdfLib.PdfColor(0.95, 0.93, 1.0),
      'blue' => pdfLib.PdfColor(0.93, 0.96, 1.0),
      'mint' => pdfLib.PdfColor(0.91, 0.97, 0.95),
      'peach' => pdfLib.PdfColor(1.0, 0.94, 0.90),
      'gray' => pdfLib.PdfColor(0.95, 0.95, 0.96),
      _ => pdfLib.PdfColor(1.0, 0.99, 0.95),
    };

    // جلد مستقل کتاب
    pdf.addPage(pw.Page(
      pageFormat: pdfLib.PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(34),
      build: (_) => pw.Container(
        width: double.infinity,
        height: double.infinity,
        decoration: pw.BoxDecoration(
          color: coverColor,
          border: pw.Border.all(color: pdfLib.PdfColor(1, 1, 1, 0.65), width: 2),
        ),
        padding: const pw.EdgeInsets.all(28),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Container(
              width: 64,
              height: 64,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                border: pw.Border.all(color: pdfLib.PdfColor(1, 1, 1, 0.8), width: 2),
              ),
              child: pw.Center(
                child: pw.Text('کتاب', style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 15)),
              ),
            ),
            pw.SizedBox(height: 34),
            pw.Text(
              widget.book.title,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 27, fontWeight: pw.FontWeight.bold),
            ),
            if (widget.book.author.trim().isNotEmpty) ...[
              pw.SizedBox(height: 18),
              pw.Text(
                'نویسنده: ${widget.book.author}',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 15),
              ),
            ],
            if (widget.book.description.trim().isNotEmpty) ...[
              pw.SizedBox(height: 24),
              pw.Text(
                widget.book.description,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 12, lineSpacing: 4),
              ),
            ],
            pw.Spacer(),
            pw.Text('دنیای رنگی من', style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 12)),
          ],
        ),
      ),
    ));

    // صفحات داخلی با رنگ انتخاب‌شده و شماره صفحه
    pdf.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: pdfLib.PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(48, 54, 48, 54),
        theme: pw.ThemeData.withFont(base: font),
        buildBackground: (_) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Stack(children: [
            pw.Positioned.fill(child: pw.Container(color: pageColor)),
            pw.Positioned.fill(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(12),
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    color: pdfLib.PdfColors.white,
                    border: pw.Border.all(
                      color: widget.book.pageStyle == 'floral'
                          ? pdfLib.PdfColor(0.72, 0.36, 0.52)
                          : widget.book.pageStyle == 'pink'
                              ? pdfLib.PdfColor(0.85, 0.56, 0.68)
                              : widget.book.pageStyle == 'green'
                                  ? pdfLib.PdfColor(0.25, 0.46, 0.36)
                                  : pdfLib.PdfColor(0.72, 0.64, 0.48),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.center,
        margin: const pw.EdgeInsets.only(top: 12),
        child: pw.Text(
          '${context.pageNumber}',
          style: pw.TextStyle(font: font, fontSize: 9, color: pdfLib.PdfColors.grey700),
        ),
      ),
      build: (_) => [
        for (final chapter in widget.book.chapters) ...[
          pw.Header(
            level: 1,
            child: pw.Text(
              chapter.title,
              style: pw.TextStyle(font: font, fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          if (chapter.body.trim().isNotEmpty)
            pw.Paragraph(
              text: chapter.body,
              style: pw.TextStyle(font: font, fontSize: pdfBodySize, lineSpacing: pdfLineSpacing),
            ),
          pw.SizedBox(height: 14),
        ],
      ],
    ));

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: '${widget.book.title.replaceAll(RegExp(r'[^a-zA-Z0-9آ-ی_-]'), '-')}.pdf',
    );
  }

  void _paymentNotice(String item) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('درگاه پرداخت هنوز وصل نشده'),
      content: Text('برای فروش امن «${item}»، باید سرور و درگاه پرداخت متصل شود. قیمت ثبت شده است، اما در این نسخه پرداخت واقعی انجام نمی‌شود و دسترسی پولی باز نخواهد شد.'),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages();
    final allAccess = widget.isAdmin || widget.book.readPrice == 0;
    final pdfAccess = widget.isAdmin || widget.book.pdfPrice == 0;
    final shownCount = allAccess ? pages.length : (pages.length < _freePages ? pages.length : _freePages);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.book.title)),
        floatingActionButton: widget.isAdmin ? FloatingActionButton.extended(
          onPressed: () => _editChapter(), icon: const Icon(Icons.post_add), label: const Text('افزودن فصل'),
        ) : null,
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _coverColor(widget.book.coverStyle),
              image: widget.book.coverImageBase64 == null ? null : DecorationImage(
                image: MemoryImage(base64Decode(widget.book.coverImageBase64!)), fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.30), BlendMode.darken),
              ),
              borderRadius: BorderRadius.circular(18),
              border: widget.book.coverStyle == 'floral'
                  ? Border.all(color: Colors.white70, width: 2)
                  : null,
            ),
            child: Stack(children: [
              if (widget.book.coverStyle == 'floral') ...[
                const Positioned(top: 0, right: 0, child: Icon(Icons.local_florist, color: Colors.white70, size: 25)),
                const Positioned(bottom: 0, left: 0, child: Icon(Icons.local_florist, color: Colors.white70, size: 25)),
              ],
              Column(children: [
                const Icon(Icons.auto_stories, color: Colors.white, size: 34),
                const SizedBox(height: 10),
                Text(widget.book.title, textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold,
                    fontFamily: _bookFontFamily(widget.book.fontStyle))),
                if (widget.book.author.isNotEmpty)
                  Text(widget.book.author, style: const TextStyle(color: Colors.white70)),
                if (widget.book.description.isNotEmpty)
                  Text(widget.book.description, textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70)),
              ]),
            ]),
          ),
          if (widget.isAdmin) ...[
            const SizedBox(height: 12),
            const Text('فصل‌ها و نوشته‌ها', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (widget.book.chapters.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('هنوز فصلی اضافه نکرده‌ای. از دکمه افزودن فصل استفاده کن.'),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: widget.book.chapters.length,
                onReorder: (oldIndex, newIndex) async {
                  setState(() {
                    if (newIndex > oldIndex) newIndex -= 1;
                    final chapter = widget.book.chapters.removeAt(oldIndex);
                    widget.book.chapters.insert(newIndex, chapter);
                  });
                  await widget.onChanged();
                },
                itemBuilder: (context, index) {
                  final chapter = widget.book.chapters[index];
                  return Card(
                    key: ValueKey(chapter.id),
                    child: ListTile(
                      leading: ReorderableDragStartListener(
                        index: index,
                        child: const Icon(Icons.drag_handle, color: Colors.grey),
                      ),
                      title: Text(chapter.title),
                      subtitle: Text(
                        chapter.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'ویرایش فصل',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editChapter(chapter: chapter),
                          ),
                          IconButton(
                            tooltip: 'حذف فصل',
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () => _deleteChapter(chapter),
                          ),
                        ],
                      ),
                      onTap: () => _editChapter(chapter: chapter),
                    ),
                  );
                },
              ),
            const Divider(height: 28),
          ],
          const Text('مطالعه آنلاین', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (shownCount > 0)
            BookFlipReader(
              pages: pages.take(shownCount).toList(),
              book: widget.book,
            ),
          if (!allAccess && pages.length > _freePages) Card(
            color: const Color(0xFFF0E8F8),
            child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
              const Icon(Icons.lock, size: 32),
              const SizedBox(height: 8),
              const Text('ادامه کتاب قفل است', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('برای مطالعه کامل: ${widget.book.readPrice} تومان'),
              const SizedBox(height: 10),
              FilledButton(onPressed: () => _paymentNotice('مطالعه کامل کتاب'), child: const Text('خرید و مطالعه کامل')),
            ])),
          ),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('دریافت فایل کتاب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('قیمت PDF: ${widget.book.pdfPrice == 0 ? 'رایگان' : '${widget.book.pdfPrice} تومان'}'),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: pdfAccess ? _exportPdf : () => _paymentNotice('دانلود PDF کتاب'),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(pdfAccess ? 'ساخت و اشتراک‌گذاری PDF' : 'خرید فایل PDF'),
              ),
            ],
          ))),
        ]),
      ),
    );
  }
}


const List<String> _newPageBorderNames = [
  'رزهای صورتی', 'بابونه‌های بهاری', 'گل‌وبوته رنگی', 'قاب پاییزی', 'برگ‌های نارنجی',
  'شکوفه‌های سفید', 'گل‌های آبرنگی', 'باغ پروانه‌ها', 'قاب گل رز گوشه‌ای', 'گل‌های وحشی',
  'قاب طلایی سلطنتی', 'قاب نقره‌ای نگین‌دار', 'قاب کلاسیک برنزی', 'قاب آبی لاجوردی', 'قاب اسلیمی رنگی',
  'قاب رنگین‌کمانی', 'مدادرنگی‌های رنگی', 'پاشش رنگ شاد', 'بادکنک‌های جشن', 'ابرهای فانتزی',
  'کاغذ پوستی کهنه', 'کاغذ پاره قدیمی', 'کاغذ سوخته آتشین', 'طومار باستانی', 'چوب و برگ پاییزی',
  'قاب گل و چوب', 'قاب بهاری سبز', 'قاب یاسی و بنفش', 'قاب آبی دریایی', 'قاب فانتزی رنگارنگ',
];
const List<String> _pageBorderNames = [..._newPageBorderNames,
  'کلاسیک طلایی', 'دوخط ظریف', 'گل‌های گوشه', 'نقطه‌چین', 'موج آبی',
  'برگ‌های سبز', 'ستاره‌ای', 'هندسی', 'مرواریدی', 'سلطنتی',
  'قاب بنفش', 'رز صورتی', 'شاخه زیتون', 'آجرچین', 'خطوط موازی',
  'چهارگوش تزئینی', 'قاب مینیمال', 'قاب آسمانی', 'قاب مسی', 'قاب لاجوردی',
  'قاب پروانه', 'قاب شکوفه', 'قاب لوزی', 'قاب اسلیمی', 'قاب قدیمی',
  'قاب توری', 'قاب کتاب قدیمی', 'قاب گل‌وبوته', 'قاب مجلل',
  'ساده و بدون طرح',
];

String _pageBorderIdAt(int index) {
  if (index < 30) return 'b${(index + 32).toString().padLeft(2, '0')}';
  if (index == 59) return 'b31'; // طرح ساده
  return 'b${(index - 29).toString().padLeft(2, '0')}';
}

class PageBorderPainter extends CustomPainter {
  PageBorderPainter(this.style);
  final String style;

  @override
  void paint(Canvas canvas, Size size) {
    final parsed = int.tryParse(style.replaceAll('b', '')) ?? 1;
    final n = parsed - 1;
    if (n >= 31) { _paintNewPageBorder(canvas, size, n - 31); return; }
    if (n == 30) return; // صفحه کاملاً ساده، بدون قاب یا نقش

    final palette = <Color>[
      const Color(0xFFB08D57), const Color(0xFF8A6D9E), const Color(0xFFB85D83),
      const Color(0xFF668B72), const Color(0xFF5485A5), const Color(0xFF9A765A),
      const Color(0xFF9A8AC4), const Color(0xFFB58B56), const Color(0xFF779B9B),
      const Color(0xFF92704D),
    ];
    final base = palette[n % palette.length];
    final ink = Paint()..color = base.withOpacity(0.17)..style = PaintingStyle.stroke..strokeWidth = 1.15;
    final soft = Paint()..color = base.withOpacity(0.10)..style = PaintingStyle.fill;
    final strong = Paint()..color = base.withOpacity(0.24)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    final rect = Offset.zero & size;

    void flower(Offset c, double r) {
      for (int i = 0; i < 6; i++) {
        final a = i * 3.1415926535 / 3;
        canvas.drawCircle(Offset(c.dx + r * 0.62 * _cos(a), c.dy + r * 0.62 * _sin(a)), r * 0.43, soft);
      }
      canvas.drawCircle(c, r * 0.22, strong);
    }
    void leaf(Offset c, double w, double h, double angle) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final path = Path()..moveTo(0, -h)..quadraticBezierTo(w, -h * .35, 0, h)..quadraticBezierTo(-w, -h * .35, 0, -h);
      canvas.drawPath(path, soft);
      canvas.drawLine(Offset(0, -h), Offset(0, h), ink);
      canvas.restore();
    }
    void star(Offset c, double r) {
      final path = Path();
      for (int i=0;i<10;i++) {
        final a = -1.5708 + i * 3.1415926535 / 5;
        final rr = i.isEven ? r : r * .38;
        final p = Offset(c.dx + rr * _cos(a), c.dy + rr * _sin(a));
        if (i==0) path.moveTo(p.dx,p.dy); else path.lineTo(p.dx,p.dy);
      }
      path.close(); canvas.drawPath(path, ink);
    }

    // کاغذ سوخته: لبه‌های سوخته همراه با لکه‌های محو که تا داخل صفحه می‌آیند.
    if (n == 29) {
      final edge = Paint()..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0x664A291C), Color(0x22B77A45), Color(0x554A291C)],
      ).createShader(rect)..style = PaintingStyle.stroke..strokeWidth = 19;
      canvas.drawRect(rect.deflate(5), edge);
      final stain = Paint()..color = const Color(0x1873482C);
      for (final p in [Offset(18, size.height*.23), Offset(size.width-22,size.height*.68), Offset(size.width*.72,18), Offset(size.width*.2,size.height-22)]) {
        canvas.drawCircle(p, 18, stain);
      }
      return;
    }

    // هر شماره ترکیب و پخش نقش مستقل دارد؛ نقش‌ها عمداً وارد فضای متن می‌شوند.
    switch (n) {
      case 0: // کلاسیک طلایی
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(8), const Radius.circular(3)), ink);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(14), const Radius.circular(3)), strong);
        for (final p in [Offset(size.width*.18,size.height*.2),Offset(size.width*.82,size.height*.34),Offset(size.width*.22,size.height*.72),Offset(size.width*.76,size.height*.86)]) flower(p,12);
        break;
      case 1: // دوخط ظریف
        for (int i=0;i<5;i++) canvas.drawRect(rect.deflate(8.0+i*5), ink);
        break;
      case 2: // گل‌های گوشه و پراکنده
        for (final p in [Offset(18,20),Offset(size.width-20,55),Offset(size.width*.78,size.height*.42),Offset(25,size.height*.72),Offset(size.width-25,size.height-28)]) flower(p,15);
        break;
      case 3: // نقطه‌چین
        for (double y=12;y<size.height;y+=13) for(double x=12;x<size.width;x+=13) canvas.drawCircle(Offset(x,y),1.1,soft);
        break;
      case 4: // موج آبی
        for(int k=0;k<5;k++){ final path=Path(); for(double x=0;x<=size.width;x+=5){final y=size.height*(.18+k*.16)+12*_sin(x/24+k); if(x==0)path.moveTo(x,y);else path.lineTo(x,y);} canvas.drawPath(path,ink); }
        break;
      case 5: // برگ‌های سبز
        for(int i=0;i<14;i++){final x=(i*47.0+15)%size.width; final y=(i*83.0+25)%size.height; leaf(Offset(x,y),8,17,i.toDouble());}
        break;
      case 6: // ستاره‌ای
        for(int i=0;i<24;i++) star(Offset((i*37.0+17)%size.width,(i*71.0+21)%size.height),4+(i%3)*2.0);
        break;
      case 7: // هندسی
        for(int i=0;i<8;i++){final r=Rect.fromCenter(center:Offset((i*53.0+20)%size.width,(i*79.0+25)%size.height),width:22,height:22);canvas.save();canvas.translate(r.center.dx,r.center.dy);canvas.rotate(.78);canvas.drawRect(Rect.fromCenter(center:Offset.zero,width:18,height:18),ink);canvas.restore();}
        break;
      case 8: // مرواریدی
        for(double y=10;y<size.height;y+=18) for(double x=10;x<size.width;x+=18) canvas.drawCircle(Offset(x,y),3,ink);
        break;
      case 9: // سلطنتی
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(9),const Radius.circular(14)),strong);
        for(final p in [Offset(size.width*.5,24),Offset(size.width*.5,size.height-24),Offset(24,size.height*.5),Offset(size.width-24,size.height*.5)]) star(p,12);
        break;
      case 10: // قاب بنفش با لکه‌های آبرنگی
        for(int i=0;i<9;i++) canvas.drawCircle(Offset((i*61.0+18)%size.width,(i*97.0+30)%size.height),18,soft);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(8),const Radius.circular(22)),ink);
        break;
      case 11: // رز صورتی
        for(int i=0;i<10;i++) flower(Offset((i*43.0+18)%size.width,(i*67.0+24)%size.height),9+(i%2)*3.0);
        break;
      case 12: // شاخه زیتون
        for(int side=0;side<2;side++){final x=side==0?18.0:size.width-18;for(int i=0;i<9;i++)leaf(Offset(x+(side==0?1:-1)*i*2.0,25+i*45.0),7,15,(side==0?-.65:.65));}
        break;
      case 13: // آجرچین
        for(int row=0;row<size.height/24;row++){final shift=row.isEven?0.0:18.0;for(double x=-20+shift;x<size.width;x+=36)canvas.drawRect(Rect.fromLTWH(x,row*24.0,36,24),ink);}
        break;
      case 14: // خطوط موازی
        for(int i=0;i<12;i++){canvas.drawLine(Offset(i*9.0,0),Offset(i*9.0+size.height*.25,size.height),ink);canvas.drawLine(Offset(size.width-i*9.0,0),Offset(size.width-i*9.0-size.height*.25,size.height),ink);}
        break;
      case 15: // چهارگوش تزئینی
        for(int i=0;i<12;i++){final x=(i*41.0+12)%size.width;final y=(i*73.0+20)%size.height;canvas.drawRect(Rect.fromCenter(center:Offset(x,y),width:17,height:17),ink);}
        break;
      case 16: // مینیمال
        canvas.drawLine(Offset(12,12),Offset(size.width-12,12),strong);
        canvas.drawLine(Offset(12,size.height-12),Offset(size.width-12,size.height-12),strong);
        canvas.drawCircle(Offset(size.width*.5,size.height*.5),34,ink);
        break;
      case 17: // آسمانی
        for(int i=0;i<18;i++){final p=Offset((i*53.0+13)%size.width,(i*89.0+17)%size.height);star(p,5);canvas.drawCircle(p.translate(8,5),1.5,soft);}
        break;
      case 18: // مسی
        for(int i=0;i<7;i++){final p=Offset((i*57.0+22)%size.width,(i*91.0+28)%size.height);canvas.drawCircle(p,12,ink);canvas.drawCircle(p,6,strong);}
        break;
      case 19: // لاجوردی
        for(int i=0;i<10;i++){final y=i*size.height/10;canvas.drawLine(Offset(0,y),Offset(size.width,y+22),ink);}
        break;
      case 20: // پروانه
        for(int i=0;i<9;i++){final p=Offset((i*47.0+24)%size.width,(i*79.0+33)%size.height);canvas.drawOval(Rect.fromCenter(center:p.translate(-5,0),width:11,height:17),soft);canvas.drawOval(Rect.fromCenter(center:p.translate(5,0),width:11,height:17),soft);canvas.drawLine(p.translate(0,-8),p.translate(0,8),strong);}
        break;
      case 21: // شکوفه
        for(int i=0;i<13;i++) flower(Offset((i*59.0+15)%size.width,(i*43.0+20)%size.height),7);
        break;
      case 22: // لوزی
        for(int i=0;i<12;i++){final p=Offset((i*41.0+15)%size.width,(i*73.0+19)%size.height);final path=Path()..moveTo(p.dx,p.dy-10)..lineTo(p.dx+7,p.dy)..lineTo(p.dx,p.dy+10)..lineTo(p.dx-7,p.dy)..close();canvas.drawPath(path,ink);}
        break;
      case 23: // اسلیمی
        for(int i=0;i<6;i++){final p=Path()..moveTo(0,i*size.height/5)..cubicTo(size.width*.35,i*size.height/5-45,size.width*.55,i*size.height/5+55,size.width,i*size.height/5);canvas.drawPath(p,ink);}
        break;
      case 24: // قدیمی
        canvas.drawRect(rect.deflate(9),strong);
        for(int i=0;i<8;i++){final x=12+i*size.width/8;canvas.drawLine(Offset(x,10),Offset(x,size.height-10),ink);}
        break;
      case 25: // توری
        for(double y=-size.width;y<size.height;y+=15){canvas.drawLine(Offset(0,y),Offset(size.width,y+size.width),ink);canvas.drawLine(Offset(0,y+size.width),Offset(size.width,y),ink);}
        break;
      case 26: // کتاب قدیمی
        canvas.drawRect(rect.deflate(7),strong);canvas.drawLine(Offset(18,0),Offset(18,size.height),ink);canvas.drawLine(Offset(size.width-18,0),Offset(size.width-18,size.height),ink);
        for(int i=0;i<7;i++) canvas.drawLine(Offset(25,35+i*size.height/8),Offset(size.width-25,35+i*size.height/8),ink);
        break;
      case 27: // گل‌وبوته
        for(int i=0;i<16;i++){final p=Offset((i*31.0+12)%size.width,(i*57.0+18)%size.height);flower(p,6);leaf(p.translate(10,9),4,9,.7);}
        break;
      case 28: // مجلل
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(7),const Radius.circular(5)),strong);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(13),const Radius.circular(5)),ink);
        for(int i=0;i<4;i++){final x=i.isEven?18.0:size.width-18;final y=i<2?18.0:size.height-18;star(Offset(x,y),10);}
        for(int i=0;i<8;i++) flower(Offset((i*53.0+20)%size.width,(i*89.0+25)%size.height),7);
        break;
    }
  }


  void _paintNewPageBorder(Canvas canvas, Size size, int index) {
    final rect = Offset.zero & size;
    const palette = <Color>[
      Color(0xFFE84A75), Color(0xFFFFB52E), Color(0xFF39A96B), Color(0xFF4B91D1),
      Color(0xFF9B62C8), Color(0xFFFF7043), Color(0xFF26A69A), Color(0xFFEC407A),
      Color(0xFF8D6E63), Color(0xFFFFCA28), Color(0xFF5C6BC0), Color(0xFFAB47BC),
    ];
    final accent = palette[index % palette.length];
    Paint fill(Color c, [double opacity = 1]) => Paint()..color = c.withOpacity(opacity);
    Paint stroke(Color c, double width, [double opacity = 1]) =>
        Paint()..color = c.withOpacity(opacity)..style = PaintingStyle.stroke..strokeWidth = width;
    void frame(Color c, {double inset = 9, double width = 2, double radius = 8}) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(inset), Radius.circular(radius)), stroke(c, width));
    }
    void petalFlower(Offset p, double r, Color c) {
      for (int k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        canvas.drawOval(Rect.fromCenter(
          center: p + Offset(math.cos(a), math.sin(a)) * r * .62,
          width: r * .65, height: r * .42), fill(c, .78));
      }
      canvas.drawCircle(p, r * .22, fill(const Color(0xFFFFD65A)));
    }
    void leaf(Offset p, double r, Color c, double angle) {
      canvas.save(); canvas.translate(p.dx, p.dy); canvas.rotate(angle);
      final path = Path()..moveTo(0, -r)
        ..quadraticBezierTo(r, -r * .25, 0, r)
        ..quadraticBezierTo(-r, -r * .25, 0, -r);
      canvas.drawPath(path, fill(c, .45));
      canvas.drawLine(Offset(0, -r), Offset(0, r), stroke(const Color(0xFF477447), .8, .55));
      canvas.restore();
    }
    void star(Offset p, double r, Color c) {
      final path = Path();
      for (int k = 0; k < 10; k++) {
        final a = -math.pi / 2 + k * math.pi / 5;
        final rr = k.isEven ? r : r * .42;
        final q = p + Offset(math.cos(a), math.sin(a)) * rr;
        if (k == 0) path.moveTo(q.dx, q.dy); else path.lineTo(q.dx, q.dy);
      }
      path.close(); canvas.drawPath(path, fill(c, .65));
    }
    void dotRow(bool horizontal, double at, Color c) {
      final extent = horizontal ? size.width : size.height;
      for (double v = 12; v < extent; v += 13) {
        final p = horizontal ? Offset(v, at) : Offset(at, v);
        canvas.drawCircle(p, 1.8, fill(c, .65));
      }
    }
    void cornerFlowers(Color c) {
      for (final p in [const Offset(18,18), Offset(size.width-18,18),
        Offset(18,size.height-18), Offset(size.width-18,size.height-18)]) {
        petalFlower(p, 11, c);
      }
    }

    // هر شماره یک نقاشی مستقل دارد؛ بافت‌ها کم‌رنگ‌اند تا زیر نوشته دیده شوند.
    switch (index) {
      case 0: // رزهای صورتی
        frame(const Color(0xFFB84C72), width: 2.5, radius: 15);
        for (int i=0;i<18;i++) {
          final p=Offset(i.isEven?15.0:size.width-15.0, 20+i*size.height/18);
          petalFlower(p, 9, const Color(0xFFE95D88));
          leaf(p.translate(i.isEven?8.0:-8.0, 9), 8, const Color(0xFF5D9B58), .7);
        }
        break;
      case 1: // بابونه‌های بهاری
        frame(const Color(0xFF7DA66A), width: 1.8, radius: 5);
        for (int i=0;i<22;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0, i*size.height/21);
          petalFlower(p, 8, const Color(0xFFFFFEF5));
        }
        break;
      case 2: // گل‌وبوته آبرنگی
        for (int i=0;i<34;i++) {
          final p=Offset((i*47.0+12)%size.width,(i*73.0+18)%size.height);
          canvas.drawCircle(p, 13+(i%3)*4.0, fill(palette[i%palette.length], .10));
          if (i%3==0) petalFlower(p, 7, palette[i%palette.length]);
        }
        frame(const Color(0xFFB85D83), width: 1.4, radius: 12);
        break;
      case 3: // قاب پاییزی
        frame(const Color(0xFF9B5B2C), width: 5, radius: 3);
        for (int i=0;i<28;i++) {
          final p=Offset(i.isEven?15.0:size.width-15.0, i*size.height/27);
          leaf(p, 10, palette[(i%3)+1], i.isEven?-.7:.7);
        }
        break;
      case 4: // برگ‌های نارنجی
        for (int i=0;i<42;i++) {
          final p=Offset((i*37.0+10)%size.width,(i*61.0+13)%size.height);
          leaf(p, 11, i.isEven?const Color(0xFFE98B32):const Color(0xFFB94E2B), i*.4);
        }
        frame(const Color(0xFFB96B25), width: 2, radius: 2);
        break;
      case 5: // شکوفه‌های سفید
        frame(const Color(0xFF8BAA87), width: 2);
        for (int i=0;i<20;i++) {
          final p=Offset(i.isEven?16.0:size.width-16.0, i*size.height/19);
          petalFlower(p, 10, const Color(0xFFFFFDF5));
          canvas.drawCircle(p, 2, fill(const Color(0xFFFFD45B)));
        }
        break;
      case 6: // گل‌های آبرنگی
        for (int i=0;i<30;i++) {
          final p=Offset((i*53.0+15)%size.width,(i*79.0+16)%size.height);
          canvas.drawCircle(p, 17, fill(palette[i%palette.length], .12));
          canvas.drawCircle(p.translate(3,-2), 10, fill(palette[(i+3)%palette.length], .15));
        }
        frame(const Color(0xFF9B62C8), width: 2, radius: 18);
        break;
      case 7: // باغ پروانه‌ها
        frame(const Color(0xFF4B91D1), width: 2);
        for (int i=0;i<24;i++) {
          final p=Offset((i*41.0+14)%size.width,(i*67.0+20)%size.height);
          canvas.drawOval(Rect.fromCenter(center:p.translate(-5,-3),width:12,height:18),fill(palette[i%palette.length],.7));
          canvas.drawOval(Rect.fromCenter(center:p.translate(5,-3),width:12,height:18),fill(palette[(i+4)%palette.length],.7));
          canvas.drawLine(p.translate(0,-10),p.translate(0,10),stroke(const Color(0xFF51424A),1));
        }
        break;
      case 8: // قاب گل رز گوشه‌ای
        frame(const Color(0xFFB84C72), width: 3, radius: 13);
        cornerFlowers(const Color(0xFFE95D88));
        break;
      case 9: // گل‌های وحشی
        for (int i=0;i<32;i++) {
          final p=Offset(i.isEven?13.0:size.width-13.0, i*size.height/31);
          petalFlower(p, 7+(i%3)*2.0, palette[i%palette.length]);
          leaf(p.translate(i.isEven?8.0:-8.0,12),7,const Color(0xFF5B9B58),i.isEven?-.5:.5);
        }
        break;
      case 10: // قاب طلایی سلطنتی
        frame(const Color(0xFFD4A52C), width: 5, radius: 3);
        frame(const Color(0xFF8F6821), inset: 16, width: 1.5, radius: 2);
        cornerFlowers(const Color(0xFFFFD76A));
        break;
      case 11: // قاب نقره‌ای نگین‌دار
        frame(const Color(0xFF9AA8B8), width: 4, radius: 10);
        for (double y=15;y<size.height;y+=18) {
          canvas.drawCircle(Offset(13,y),3,fill(const Color(0xFFDCE5F0)));
          canvas.drawCircle(Offset(size.width-13,y),3,fill(const Color(0xFFDCE5F0)));
        }
        break;
      case 12: // قاب کلاسیک برنزی
        frame(const Color(0xFFB66A3C), width: 8, radius: 4);
        frame(const Color(0xFFFFD0A0), inset: 15, width: 2, radius: 2);
        break;
      case 13: // قاب آبی لاجوردی
        frame(const Color(0xFF244C83), width: 8, radius: 8);
        frame(const Color(0xFF56C3D7), inset: 15, width: 2);
        for (int i=0;i<18;i++) star(Offset((i*43.0+10)%size.width,(i*67.0+8)%size.height),5,palette[i%palette.length]);
        break;
      case 14: // قاب اسلیمی رنگی
        for (int i=0;i<12;i++) {
          final y=i*size.height/11;
          final p=Path()..moveTo(0,y)..cubicTo(size.width*.28,y-32,size.width*.68,y+32,size.width,y);
          canvas.drawPath(p,stroke(palette[i%palette.length],2.2,.65));
        }
        break;
      case 15: // قاب رنگین‌کمانی
        for (int i=0;i<9;i++) {
          canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(5+i*3.0),const Radius.circular(15)),
            stroke(palette[i%palette.length],2.4,.75));
        }
        break;
      case 16: // مدادرنگی‌های رنگی
        for (int i=0;i<18;i++) {
          final x=i*size.width/18;
          canvas.drawRect(Rect.fromLTWH(x,0,size.width/18+1,13),fill(palette[i%palette.length],.75));
          canvas.drawRect(Rect.fromLTWH(x,size.height-13,size.width/18+1,13),fill(palette[(i+5)%palette.length],.75));
        }
        break;
      case 17: // پاشش رنگ شاد
        for (int i=0;i<58;i++) {
          final p=Offset((i*47.0+13)%size.width,(i*83.0+9)%size.height);
          canvas.drawCircle(p,2+(i%5)*2.0,fill(palette[i%palette.length],.28));
          if(i%4==0) canvas.drawCircle(p,7,stroke(palette[(i+2)%palette.length],1,.45));
        }
        frame(accent,width:1.5,radius:12);
        break;
      case 18: // بادکنک‌های جشن
        for (int i=0;i<20;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/19);
          canvas.drawOval(Rect.fromCenter(center:p,width:14,height:19),fill(palette[i%palette.length],.65));
          canvas.drawLine(p.translate(0,9),p.translate(i.isEven?5.0:-5.0,25),stroke(const Color(0xFF777777),.8,.6));
        }
        break;
      case 19: // ابرهای فانتزی
        for (int i=0;i<16;i++) {
          final p=Offset(i.isEven?17.0:size.width-17.0,i*size.height/15);
          final cloud=Path()..addOval(Rect.fromCenter(center:p,width:22,height:13))
            ..addOval(Rect.fromCenter(center:p.translate(-7,-3),width:13,height:13))
            ..addOval(Rect.fromCenter(center:p.translate(6,-4),width:14,height:14));
          canvas.drawPath(cloud,fill(const Color(0xFFEAF7FF),.95));
          canvas.drawPath(cloud,stroke(const Color(0xFF7CB9DF),1,.8));
        }
        break;
      case 20: // کاغذ پوستی کهنه
        canvas.drawRect(rect,fill(const Color(0xFFB47A3D),.10));
        for (int i=0;i<24;i++) {
          final p=Offset((i*67.0+10)%size.width,(i*91.0+15)%size.height);
          canvas.drawCircle(p,8+(i%3)*5.0,fill(const Color(0xFF8D572D),.08));
        }
        frame(const Color(0xFF9A5D2F),width:3,radius:2);
        break;
      case 21: // کاغذ پاره قدیمی
        final torn=Path()..moveTo(8,8);
        for(double x=8;x<size.width-8;x+=8) torn.lineTo(x,8+((x/8).round().isEven?0:4));
        for(double y=8;y<size.height-8;y+=8) torn.lineTo(size.width-8+((y/8).round().isEven?0:-4),y);
        for(double x=size.width-8;x>8;x-=8) torn.lineTo(x,size.height-8+((x/8).round().isEven?0:-4));
        for(double y=size.height-8;y>8;y-=8) torn.lineTo(8+((y/8).round().isEven?0:4),y);
        torn.close(); canvas.drawPath(torn,stroke(const Color(0xFF98602F),2));
        canvas.drawRect(rect.deflate(13),fill(const Color(0xFFD6B47A),.07));
        break;
      case 22: // کاغذ سوخته آتشین
        canvas.drawRect(rect,fill(const Color(0xFF5A2B19),.17));
        for(int i=0;i<20;i++) {
          final x=i*size.width/20;
          final flame=Path()..moveTo(x,0)..quadraticBezierTo(x-12,18,x+3,31)..quadraticBezierTo(x+18,18,x+10,0)..close();
          canvas.drawPath(flame,fill(i.isEven?const Color(0xFFFF6D00):const Color(0xFFFFC107),.55));
          final y=i*size.height/20;
          final side=Path()..moveTo(0,y)..quadraticBezierTo(20,y-12,27,y+4)..quadraticBezierTo(18,y+18,0,y+11)..close();
          canvas.drawPath(side,fill(const Color(0xFFFF8F00),.48));
        }
        frame(const Color(0xFF6B351D),width:10,radius:3);
        for(final p in [Offset(23,size.height*.22),Offset(size.width-25,size.height*.61),Offset(size.width*.65,24)]) {
          canvas.drawCircle(p,17,fill(const Color(0xFF6B351D),.12));
        }
        break;
      case 23: // طومار باستانی
        frame(const Color(0xFF98602F),width:7,radius:2);
        canvas.drawLine(const Offset(15,8),Offset(15,size.height-8),stroke(const Color(0xFFD9B77C),5));
        canvas.drawLine(Offset(size.width-15,8),Offset(size.width-15,size.height-8),stroke(const Color(0xFFD9B77C),5));
        break;
      case 24: // چوب و برگ پاییزی
        for(int i=0;i<24;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/23);
          leaf(p,12,palette[(i%4)+1],i.isEven?-.8:.8);
        }
        for(double y=8;y<size.height;y+=22) canvas.drawLine(Offset(4,y),Offset(size.width-4,y),stroke(const Color(0xFF9B6B42),.7,.25));
        break;
      case 25: // قاب گل و چوب
        frame(const Color(0xFF95633D),width:8,radius:4);
        frame(const Color(0xFFD5B58A),inset:15,width:2,radius:2);
        for(final p in [Offset(20,20),Offset(size.width-20,20),Offset(20,size.height-20),Offset(size.width-20,size.height-20)]) petalFlower(p,9,const Color(0xFFE9A0A8));
        break;
      case 26: // قاب بهاری سبز
        frame(const Color(0xFF4D9B58),width:2.5,radius:16);
        for(int i=0;i<24;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/23);
          leaf(p,10,const Color(0xFF70AE65),i.isEven?-.6:.6);
        }
        break;
      case 27: // قاب یاسی و بنفش
        frame(const Color(0xFF9866B5),width:3,radius:18);
        for(int i=0;i<26;i++) petalFlower(Offset(i.isEven?13.0:size.width-13.0,i*size.height/25),7,const Color(0xFFB58AD5));
        break;
      case 28: // قاب آبی دریایی
        for(int i=0;i<8;i++) {
          final path=Path();
          for(double x=0;x<=size.width;x+=5) {
            final y=(i.isEven?12.0:size.height-12.0)+8*math.sin(x/22+i);
            if(x==0) path.moveTo(x,y); else path.lineTo(x,y);
          }
          canvas.drawPath(path,stroke(const Color(0xFF3B9FB7),2.2,.65));
        }
        for(int i=0;i<20;i++) canvas.drawCircle(Offset((i*41.0+12)%size.width,(i*73.0+8)%size.height),3,fill(const Color(0xFF63C9DF),.65));
        break;
      case 29: // قاب فانتزی رنگارنگ
        for(int i=0;i<12;i++) {
          final r=Rect.fromCenter(center:Offset((i*43.0+15)%size.width,(i*67.0+20)%size.height),width:20,height:20);
          canvas.save();canvas.translate(r.center.dx,r.center.dy);canvas.rotate(i*.4);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:Offset.zero,width:17,height:17),const Radius.circular(4)),stroke(palette[i%palette.length],2,.7));
          canvas.restore();
        }
        frame(accent,width:2,radius:10);
        break;
    }
  }
  double _sin(double x) => math.sin(x);
  double _cos(double x) => math.cos(x);

  @override
  bool shouldRepaint(covariant PageBorderPainter oldDelegate) => oldDelegate.style != style;
}


class BookFlipReader extends StatefulWidget {
  const BookFlipReader({super.key, required this.pages, required this.book});
  final List<String> pages;
  final Book book;

  @override
  State<BookFlipReader> createState() => _BookFlipReaderState();
}

class _BookFlipReaderState extends State<BookFlipReader> {
  late final PageController _controller;
  int _currentPage = 0;
  late String _readerFontStyle;
  double _readerFontSize = 16;

  String get _settingsKey => 'reader_settings_${widget.book.id}';

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _readerFontStyle = widget.book.fontStyle;
    _loadReaderSettings();
  }

  Future<void> _loadReaderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _readerFontStyle = prefs.getString('${_settingsKey}_font') ?? widget.book.fontStyle;
      _readerFontSize = (prefs.getDouble('${_settingsKey}_size') ?? 16).clamp(12, 30);
    });
  }

  Future<void> _saveReaderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_settingsKey}_font', _readerFontStyle);
    await prefs.setDouble('${_settingsKey}_size', _readerFontSize);
  }

  Future<void> _openReaderSettings() async {
    var selectedFont = _readerFontStyle;
    var selectedSize = _readerFontSize;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Row(children: [
            Icon(Icons.tune, color: Color(0xFF7656A5)),
            SizedBox(width: 8),
            Text('تنظیمات مطالعه'),
          ]),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('نوع فونت', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedFont,
                  isExpanded: true,
                  decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  items: const [
                    DropdownMenuItem(value: 'vazir', child: Text('معمولی')),
                    DropdownMenuItem(value: 'serif', child: Text('سریف')),
                    DropdownMenuItem(value: 'round', child: Text('گرد')),
                  ],
                  onChanged: (value) {
                    if (value != null) updateDialog(() => selectedFont = value);
                  },
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('اندازه نوشته', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('${selectedSize.round()}'),
                  ],
                ),
                Slider(
                  min: 12,
                  max: 30,
                  divisions: 18,
                  value: selectedSize,
                  label: selectedSize.round().toString(),
                  onChanged: (value) => updateDialog(() => selectedSize = value),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFFFFCF2), border: Border.all(color: const Color(0xFFE4D9C8)), borderRadius: BorderRadius.circular(8)),
                  child: Text('نمونه متن کتاب برای نمایش فونت و اندازه نوشته',
                    textAlign: TextAlign.justify,
                    style: TextStyle(fontSize: selectedSize, height: 1.8, fontFamily: _bookFontFamily(selectedFont))),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(
              onPressed: () {
                setState(() {
                  _readerFontStyle = selectedFont;
                  _readerFontSize = selectedSize;
                });
                _saveReaderSettings();
                Navigator.pop(dialogContext);
              },
              child: const Text('ذخیره تنظیمات'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.book.pageStyle == 'floral'
        ? const Color(0xFFB85D83)
        : _coverColor(widget.book.coverStyle).withOpacity(0.55);
    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Text('مطالعه کتاب', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
            IconButton(
              tooltip: 'تنظیمات فونت و اندازه نوشته',
              onPressed: _openReaderSettings,
              icon: const Icon(Icons.settings, color: Color(0xFF7656A5)),
            ),
            Text('${_currentPage + 1} از ${widget.pages.length}',
              style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 510,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.pages.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              child: Container(
                decoration: BoxDecoration(
                  color: _pageColor(widget.book.pageStyle),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 7, offset: const Offset(0, 3))],
                ),
                padding: const EdgeInsets.all(8),
                child: Container(
                  decoration: const BoxDecoration(color: Colors.white),
                  child: CustomPaint(
                    painter: PageBorderPainter(widget.book.pageBorderStyle),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(19, 20, 19, 13),
                      child: Column(
                    children: [
                      if (widget.book.pageStyle == 'floral')
                        const Align(alignment: Alignment.topLeft, child: Icon(Icons.local_florist, color: Color(0xFFB85D83), size: 19)),
                      Expanded(
                        child: SingleChildScrollView(
                          child: SelectableText(
                            widget.pages[index],
                            textAlign: TextAlign.justify,
                            style: TextStyle(
                              color: const Color(0xFF28242A),
                              fontSize: _readerFontSize,
                              height: 2,
                              fontFamily: _bookFontFamily(_readerFontStyle),
                              fontWeight: _readerFontStyle == 'round' ? FontWeight.w500 : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Divider(color: borderColor.withOpacity(0.55), height: 1),
                      const SizedBox(height: 7),
                      Text('${index + 1}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                    ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'صفحه قبل',
              onPressed: _currentPage > 0 ? () => _controller.previousPage(duration: const Duration(milliseconds: 280), curve: Curves.easeInOut) : null,
              icon: const Icon(Icons.chevron_right, size: 30),
            ),
            Expanded(
              child: Slider(
                value: _currentPage.toDouble(),
                min: 0,
                max: (widget.pages.length - 1).clamp(0, 100000).toDouble(),
                onChanged: (value) => _controller.jumpToPage(value.round()),
              ),
            ),
            IconButton(
              tooltip: 'صفحه بعد',
              onPressed: _currentPage < widget.pages.length - 1 ? () => _controller.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeInOut) : null,
              icon: const Icon(Icons.chevron_left, size: 30),
            ),
          ],
        ),
        const Text('برای ورق زدن، صفحه را به چپ یا راست بکش.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      ],
    );
  }
}

class ChapterEditorPage extends StatefulWidget {
  const ChapterEditorPage({
    super.key,
    required this.titleController,
    required this.bodyController,
    required this.book,
    required this.onSettingsChanged,
    required this.onAutoSave,
  });
  final TextEditingController titleController;
  final TextEditingController bodyController;
  final Book book;
  final Future<void> Function() onSettingsChanged;
  final Future<void> Function() onAutoSave;

  @override
  State<ChapterEditorPage> createState() => _ChapterEditorPageState();
}

class _ChapterEditorPageState extends State<ChapterEditorPage> {
  Timer? _saveTimer;
  bool _saving = false;
  bool _dirty = false;

  Future<void> _saveEditorSettings() async {
    await widget.onSettingsChanged();
    if (mounted) setState(() {});
  }

  Future<void> _chooseBorder() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب کادر صفحه'),
        content: SizedBox(
          width: 380,
          height: 480,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemCount: _pageBorderNames.length,
            itemBuilder: (context, index) {
              final id = _pageBorderIdAt(index);
              final selected = widget.book.pageBorderStyle == id;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  widget.book.pageBorderStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFEDE5F7) : Colors.white,
                    border: Border.all(color: selected ? const Color(0xFF7656A5) : Colors.black12, width: selected ? 2 : 1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    Expanded(child: Container(
                      color: const Color(0xFFFFFCF2),
                      child: CustomPaint(
                        painter: PageBorderPainter(id),
                        child: const Center(child: Text('نمونه', style: TextStyle(fontSize: 9, color: Colors.black87))),
                      ),
                    )),
                    const SizedBox(height: 4),
                    Text('${index + 1}. ${_pageBorderNames[index]}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10)),
                    if (selected) const Icon(Icons.check_circle, size: 15, color: Color(0xFF7656A5)),
                  ]),
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  Future<void> _chooseFont() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب فونت نوشته'),
        content: SizedBox(
          width: 380,
          height: 470,
          child: ListView.separated(
            itemCount: _editorFontOptions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final option = _editorFontOptions[index];
              final id = option['id']!;
              final selected = widget.book.fontStyle == id;
              return ListTile(
                selected: selected,
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text(option['name']!),
                subtitle: Text('متن نمونه فارسی: دنیای رنگی من',
                  style: TextStyle(fontFamily: _bookFontFamily(id), fontSize: 16)),
                trailing: selected ? const Icon(Icons.check_circle, color: Color(0xFF7656A5)) : null,
                onTap: () async {
                  widget.book.fontStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  Future<void> _choosePageStyle() async {
    const styles = [
      {'id': 'cream', 'name': 'کرم کاغذی'},
      {'id': 'pink', 'name': 'صورتی روشن'},
      {'id': 'green', 'name': 'سبز روشن'},
      {'id': 'floral', 'name': 'گل‌دار'},
      {'id': 'lavender', 'name': 'یاسی'},
      {'id': 'blue', 'name': 'آبی آسمانی'},
      {'id': 'mint', 'name': 'نعنایی'},
      {'id': 'peach', 'name': 'هلویی'},
      {'id': 'gray', 'name': 'طوسی روشن'},
    ];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('طرح و رنگ صفحه داخلی'),
        content: SizedBox(
          width: 380,
          height: 380,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemCount: styles.length,
            itemBuilder: (context, index) {
              final style = styles[index];
              final id = style['id']!;
              final selected = widget.book.pageStyle == id;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  widget.book.pageStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFEDE5F7) : Colors.white,
                    border: Border.all(color: selected ? const Color(0xFF7656A5) : Colors.black12, width: selected ? 2 : 1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    Expanded(child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(color: _pageColor(id), border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(5)),
                      child: const Center(child: Text('نمونه متن', style: TextStyle(fontSize: 10, color: Colors.black87))),
                    )),
                    const SizedBox(height: 6),
                    Text(style['name']!, style: const TextStyle(fontSize: 11)),
                    if (selected) const Icon(Icons.check_circle, size: 15, color: Color(0xFF7656A5)),
                  ]),
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  void _scheduleSave() {
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), _saveNow);
  }

  Future<void> _saveNow() async {
    _saveTimer?.cancel();
    if (!_dirty || _saving) return;
    _saving = true;
    try {
      await widget.onAutoSave();
      _dirty = false;
      if (mounted) setState(() {});
    } finally {
      _saving = false;
    }
  }

  Future<void> _finish() async {
    await _saveNow();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('نوشتن و ویرایش فصل'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(child: Text(_saving ? 'در حال ذخیره...' : (_dirty ? 'ذخیره‌نشده' : 'ذخیره شد'),
              style: const TextStyle(fontSize: 12))),
          ),
          TextButton(onPressed: _finish, child: const Text('پایان')),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 22, 18, 14),
                child: Text('تنظیمات صفحه کتاب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.crop_square),
                title: const Text('کادر صفحه'),
                onTap: () { Navigator.pop(context); _chooseBorder(); },
              ),
              ListTile(
                leading: const Icon(Icons.text_fields),
                title: const Text('انتخاب فونت (۱۰ مدل)'),
                onTap: () { Navigator.pop(context); _chooseFont(); },
              ),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('طرح و رنگ صفحه'),
                onTap: () { Navigator.pop(context); _choosePageStyle(); },
              ),
            ],
          ),
        ),
      ),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        TextField(
          controller: widget.titleController,
          style: TextStyle(fontFamily: _bookFontFamily(widget.book.fontStyle)),
          onChanged: (_) => _scheduleSave(),
          decoration: const InputDecoration(labelText: 'عنوان فصل', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        Expanded(child: Container(
          decoration: BoxDecoration(
            color: _pageColor(widget.book.pageStyle),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 5, offset: const Offset(0, 2))],
          ),
          child: CustomPaint(
            painter: PageBorderPainter(widget.book.pageBorderStyle),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: widget.bodyController,
                style: TextStyle(fontFamily: _bookFontFamily(widget.book.fontStyle), fontSize: 16, height: 1.9, color: const Color(0xFF28242A)),
                onChanged: (_) => _scheduleSave(),
                expands: true, minLines: null, maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  hintText: 'متن فصل را اینجا بنویس...',
                  border: InputBorder.none,
                  alignLabelWithHint: true,
                ),
              ),
            ),
          ),
        )),
        const SizedBox(height: 8),
        const Text('نوشته‌ها به‌صورت خودکار روی همین گوشی ذخیره می‌شوند.',
          style: TextStyle(color: Colors.black54, fontSize: 12)),
      ])),
    ),
  );
}
), '');
      var importedAuthor = '';
      final chapters = <Chapter>[];

      if (extension == 'pdf') {
        final document = sf.PdfDocument(inputBytes: bytes);
        String extracted;
        try {
          extracted = sf.PdfTextExtractor(document).extractText();
        } finally {
          document.dispose();
        }
        if (extracted.trim().isEmpty) {
          throw Exception('متنی از PDF استخراج نشد؛ ممکن است صفحات آن اسکن‌شده باشند.');
        }
        chapters.add(Chapter(
          id: '\${DateTime.now().microsecondsSinceEpoch}-pdf',
          title: 'متن کتاب',
          body: extracted.trim(),
        ));
      } else if (extension == 'txt') {
        final text = utf8.decode(bytes, allowMalformed: true).trim();
        if (text.isEmpty) throw Exception('فایل متنی خالی است.');
        chapters.add(Chapter(
          id: '\${DateTime.now().microsecondsSinceEpoch}-txt',
          title: 'متن کتاب',
          body: text,
        ));
      } else if (extension == 'epub') {
        final zip = ZipDecoder().decodeBytes(bytes);
        final entries = <String, ArchiveFile>{
          for (final entry in zip)
            if (entry.isFile) entry.name.replaceAll(r'\', '/'): entry,
        };
        final container = entries['META-INF/container.xml'];
        if (container == null) throw Exception('ساختار EPUB معتبر نیست.');
        final containerXml = XmlDocument.parse(utf8.decode(
          List<int>.from(container.content as List), allowMalformed: true));
        final packagePath = containerXml.findAllElements('rootfile').firstOrNull
            ?.getAttribute('full-path');
        if (packagePath == null || !entries.containsKey(packagePath)) {
          throw Exception('فهرست داخلی EPUB پیدا نشد.');
        }
        final packageXml = XmlDocument.parse(utf8.decode(
          List<int>.from(entries[packagePath]!.content as List), allowMalformed: true));
        final metadata = packageXml.findAllElements('metadata').firstOrNull;
        final title = metadata?.findAllElements('title').firstOrNull?.innerText.trim();
        final author = metadata?.findAllElements('creator').firstOrNull?.innerText.trim();
        if (title != null && title.isNotEmpty) importedTitle = title;
        if (author != null && author.isNotEmpty) importedAuthor = author;
        final manifest = <String, String>{};
        for (final item in packageXml.findAllElements('item')) {
          final id = item.getAttribute('id'), href = item.getAttribute('href');
          if (id != null && href != null) manifest[id] = href;
        }
        final directory = packagePath.contains('/')
            ? packagePath.substring(0, packagePath.lastIndexOf('/') + 1) : '';
        var number = 0;
        for (final ref in packageXml.findAllElements('itemref')) {
          final idref = ref.getAttribute('idref');
          final href = idref == null ? null : manifest[idref];
          if (href == null) continue;
          final path = _normalizeEpubPath('$directory$href');
          final entry = entries[path];
          if (entry == null) continue;
          final markup = utf8.decode(List<int>.from(entry.content as List), allowMalformed: true);
          final body = _epubMarkupToText(markup);
          if (body.isEmpty) continue;
          number++;
          chapters.add(Chapter(
            id: '\${DateTime.now().microsecondsSinceEpoch}-epub-$number',
            title: path.split('/').last.replaceAll(RegExp(r'\.[^.]+
    final title = TextEditingController(text: book?.title ?? '');
    final desc = TextEditingController(text: book?.description ?? '');
    final read = TextEditingController(text: '${book?.readPrice ?? 0}');
    final pdf = TextEditingController(text: '${book?.pdfPrice ?? 0}');
    final author = TextEditingController(text: book?.author ?? '');
    String coverStyle = book?.coverStyle ?? 'pink';
    String pageStyle = book?.pageStyle ?? 'cream';
    String pageBorderStyle = book?.pageBorderStyle ?? 'b31';
    String fontStyle = book?.fontStyle ?? 'vazir';
    String? coverImageBase64 = book?.coverImageBase64;
    final picker = ImagePicker();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(book == null ? 'افزودن کتاب' : 'ویرایش مشخصات کتاب'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'نام کتاب')),
          TextField(controller: desc, maxLines: 2, decoration: const InputDecoration(labelText: 'توضیح کوتاه')),
          TextField(controller: read, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'قیمت مطالعه کامل (تومان؛ صفر یعنی رایگان)')),
          TextField(controller: pdf, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'قیمت PDF (تومان؛ صفر یعنی رایگان)')),
          TextField(controller: author, decoration: const InputDecoration(labelText: 'نام نویسنده')),
          const SizedBox(height: 8),
          StatefulBuilder(builder: (ctx, refresh) => Column(children: [
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1400);
                if (picked != null) {
                  final bytes = await picked.readAsBytes();
                  refresh(() => coverImageBase64 = base64Encode(bytes));
                }
              },
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('انتخاب عکس جلد از گالری'),
            ),
            if (coverImageBase64 != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => refresh(() => coverImageBase64 = null),
                icon: const Icon(Icons.delete_outline),
                label: const Text('حذف عکس انتخاب‌شده'),
              ),
            ],
            DropdownButtonFormField<String>(value: coverStyle, decoration: const InputDecoration(labelText: 'طرح جلد'),
              items: const [DropdownMenuItem(value: 'black', child: Text('مشکی کلاسیک')), DropdownMenuItem(value: 'pink', child: Text('صورتی لطیف')), DropdownMenuItem(value: 'green', child: Text('سبز طبیعت')), DropdownMenuItem(value: 'floral', child: Text('گل‌دار'))],
              onChanged: (v) => refresh(() => coverStyle = v ?? 'pink')),
            DropdownButtonFormField<String>(value: pageStyle, decoration: const InputDecoration(labelText: 'طرح صفحات داخلی'),
              items: const [
                DropdownMenuItem(value: 'cream', child: Text('کرم ساده')),
                DropdownMenuItem(value: 'pink', child: Text('صورتی روشن')),
                DropdownMenuItem(value: 'green', child: Text('سبز روشن')),
                DropdownMenuItem(value: 'floral', child: Text('گل‌دار')),
                DropdownMenuItem(value: 'lavender', child: Text('یاسی ملایم')),
                DropdownMenuItem(value: 'blue', child: Text('آبی آسمانی')),
                DropdownMenuItem(value: 'mint', child: Text('نعنایی')),
                DropdownMenuItem(value: 'peach', child: Text('هلویی')),
                DropdownMenuItem(value: 'gray', child: Text('طوسی روشن')),
              ],
              onChanged: (v) => refresh(() => pageStyle = v ?? 'cream')),
            DropdownButtonFormField<String>(
              value: pageBorderStyle,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'کادر صفحه'),
              items: List.generate(_pageBorderNames.length, (i) => DropdownMenuItem(
                value: _pageBorderIdAt(i),
                child: Text(_pageBorderNames[i]),
              )),
              onChanged: (v) => refresh(() => pageBorderStyle = v ?? 'b01')),
            DropdownButtonFormField<String>(value: fontStyle, decoration: const InputDecoration(labelText: 'فونت نوشته‌ها'),
              items: const [DropdownMenuItem(value: 'vazir', child: Text('وزیرمتن فارسی')), DropdownMenuItem(value: 'serif', child: Text('سریف کلاسیک')), DropdownMenuItem(value: 'round', child: Text('گرد و دوستانه'))],
              onChanged: (v) => refresh(() => fontStyle = v ?? 'vazir')),
            const SizedBox(height: 8),
            Container(
              height: 110, width: double.infinity,
              decoration: BoxDecoration(
                color: _coverColor(coverStyle), borderRadius: BorderRadius.circular(12),
                image: coverImageBase64 == null ? null : DecorationImage(
                  image: MemoryImage(base64Decode(coverImageBase64!)), fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.28), BlendMode.darken),
                ),
              ),
              child: Center(child: Text(title.text.isEmpty ? 'عنوان کتاب' : title.text,
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
            ),
          ])), 
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
        ],
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty) {
      setState(() {
        if (book == null) {
          books.add(Book(id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title.text.trim(), description: desc.text.trim(),
            readPrice: int.tryParse(read.text) ?? 0, pdfPrice: int.tryParse(pdf.text) ?? 0,
            author: author.text.trim(), coverStyle: coverStyle, pageStyle: pageStyle, pageBorderStyle: pageBorderStyle, fontStyle: fontStyle,
            coverImageBase64: coverImageBase64));
        } else {
          book.title = title.text.trim();
          book.description = desc.text.trim();
          book.author = author.text.trim(); book.coverStyle = coverStyle; book.pageStyle = pageStyle; book.pageBorderStyle = pageBorderStyle; book.fontStyle = fontStyle;
          book.coverImageBase64 = coverImageBase64;
          book.readPrice = int.tryParse(read.text) ?? 0;
          book.pdfPrice = int.tryParse(pdf.text) ?? 0;
        }
      });
      await _saveBooks();
    }
    title.dispose(); desc.dispose(); read.dispose(); pdf.dispose(); author.dispose();
  }


  Future<void> _showLanguagePicker() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(_uiText(appLanguage, 'انتخاب زبان', 'Choose language', 'اختر اللغة')),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'fa'),
            child: const ListTile(leading: Text('🇮🇷'), title: Text('فارسی'))),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'en'),
            child: const ListTile(leading: Text('🇬🇧'), title: Text('English'))),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'ar'),
            child: const ListTile(leading: Text('🇸🇦'), title: Text('العربية'))),
        ],
      ),
    );
    if (selected == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('donya_app_language_v1', selected);
    if (mounted) setState(() => appLanguage = selected);
  }

  void _openManagementSection(String section) {
    if (section == 'تنظیمات ظاهری') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AppearanceSettingsPage()));
      return;
    }
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ManagementSectionPage(
        title: section,
        bookCount: books.length,
        onChangePassword: _changeAdminPin,
      ),
    ));
  }

  Future<void> _deleteBook(Book book) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف کتاب'),
        content: Text('کتاب «${book.title}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (yes == true) {
      setState(() => books.removeWhere((b) => b.id == book.id));
      final prefs = await SharedPreferences.getInstance();
      final deletedIds = prefs.getStringList('donya_deleted_book_ids_v1') ?? <String>[];
      if (!deletedIds.contains(book.id)) deletedIds.add(book.id);
      await prefs.setStringList('donya_deleted_book_ids_v1', deletedIds);
      await _saveBooks();
    }
  }

  Future<void> _chooseBookToEdit() async {
    if (books.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('کتابی برای ویرایش وجود ندارد.')));
      return;
    }
    final selected = await showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold))),
          for (final item in books)
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: Color(0xFF7656A5)),
              title: Text(item.title),
              onTap: () => Navigator.pop(ctx, item),
            ),
        ]),
      ),
    );
    if (selected != null && mounted) await _editBook(book: selected);
  }

  Future<void> _chooseBookToDelete() async {
    if (books.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('کتابی برای حذف وجود ندارد.')));
      return;
    }
    final selected = await showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('کتابی را برای حذف کامل انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold))),
          for (final item in books)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(item.title),
              onTap: () => Navigator.pop(ctx, item),
            ),
        ]),
      ),
    );
    if (selected != null && mounted) await _deleteBook(selected);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: appLanguage == 'en' ? TextDirection.ltr : TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: _appAccentColor,
        foregroundColor: Colors.white,
        title: const Text('دنیای رنگی من', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true,
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: _uiText(appLanguage, 'خروج مدیر', 'Sign out admin', 'تسجيل خروج المدير'),
              onPressed: () => setState(() => isAdmin = false),
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                color: const Color(0xFF7656A5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_stories, color: Colors.white, size: 34),
                    SizedBox(height: 12),
                    Text('دنیای رنگی من', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text(_uiText(appLanguage, 'کتابخانه و دنیای نوشته‌ها', 'Library & your writing world', 'المكتبة وعالم كتاباتك'), style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
                title: Text(_uiText(appLanguage, 'کتابخانه', 'Library', 'المكتبة')),
                onTap: () => Navigator.pop(context),
              ),
              ExpansionTile(
                leading: const Icon(Icons.category_outlined),
                title: Text(_uiText(appLanguage, 'دسته‌بندی کتاب‌ها', 'Book categories', 'تصنيفات الكتب')),
                children: [
                  ListTile(
                    leading: const Icon(Icons.apps),
                    title: Text(_uiText(appLanguage, 'همه کتاب‌ها', 'All books', 'كل الكتب')),
                    onTap: () { Navigator.pop(context); setState(() => selectedCategory = null); },
                  ),
                  for (final category in _libraryCategories)
                    ListTile(
                      dense: true,
                      title: Text(_categoryTitle(category, appLanguage)),
                      selected: selectedCategory == category,
                      onTap: () { Navigator.pop(context); setState(() => selectedCategory = category); },
                    ),
                ],
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(_uiText(appLanguage, 'زبان', 'Language', 'اللغة')),
                subtitle: Text(appLanguage == 'fa' ? 'فارسی' : (appLanguage == 'en' ? 'English' : 'العربية')),
                onTap: () { Navigator.pop(context); _showLanguagePicker(); },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(_uiText(appLanguage, 'حساب کاربری', 'Account', 'الحساب')),
                onTap: () { Navigator.pop(context); _showAccount(); },
              ),
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(_uiText(appLanguage, 'خرید اشتراک', 'Subscription', 'الاشتراك')),
                onTap: () { Navigator.pop(context); _showSubscription(); },
              ),
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: Text(_uiText(appLanguage, 'فعالیت من', 'My activity', 'نشاطي')),
                onTap: () { Navigator.pop(context); _showActivity(); },
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(_uiText(appLanguage, 'شارژ کیف پول', 'Wallet', 'المحفظة')),
                onTap: () { Navigator.pop(context); _showWallet(); },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(_uiText(appLanguage, 'پرداخت‌ها', 'Payments', 'المدفوعات')),
                onTap: () { Navigator.pop(context); _showPayments(); },
              ),
              ListTile(
                leading: const Icon(Icons.group_add_outlined),
                title: Text(_uiText(appLanguage, 'دعوت دوستان', 'Invite friends', 'دعوة الأصدقاء')),
                onTap: () { Navigator.pop(context); _inviteFriends(); },
              ),
              ListTile(
                leading: const Icon(Icons.edit_document),
                title: const Text('خودت بنویس'),
                subtitle: Text(_uiText(appLanguage, 'ارسال کتاب برای بررسی و انتشار', 'Submit a book for review and publication', 'أرسل كتاباً للمراجعة والنشر')),
                onTap: () { Navigator.pop(context); _writeBookSubmission(); },
              ),
              const Divider(),
              if (!isAdmin)
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('ورود مدیر'),
                  subtitle: Text(_uiText(appLanguage, 'بخش مدیریت فقط برای مدیر', 'Management is for the admin only', 'الإدارة مخصصة للمدير فقط')),
                  onTap: () {
                    Navigator.pop(context);
                    _adminLogin();
                  },
                ),
              if (isAdmin) ...[
                ListTile(
                  leading: const Icon(Icons.dashboard_customize_rounded, color: Color(0xFF7656A5)),
                  title: Text(_uiText(appLanguage, 'پنل مدیریت کتابخانه', 'Library admin panel', 'لوحة إدارة المكتبة')),
                  subtitle: Text(_uiText(appLanguage, 'داشبورد مدیریت و پنل مالک', 'Admin dashboard and owner panel', 'لوحة المدير والمالك')),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => AdminDashboardPage(
                        bookTitles: books.map((book) => book.title).toList(),
                        onAddBook: () => _editBook(),
                        onEditBooks: () async {
                          if (books.isEmpty) return;
                          final selected = await showModalBottomSheet<Book>(
                            context: context,
                            builder: (ctx) => SafeArea(
                              child: ListView(shrinkWrap: true, children: [
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                for (final item in books)
                                  ListTile(
                                    leading: const Icon(Icons.menu_book_outlined),
                                    title: Text(item.title),
                                    onTap: () => Navigator.pop(ctx, item),
                                  ),
                              ]),
                            ),
                          );
                          if (selected != null && mounted) await _editBook(book: selected);
                        },
                        onManageChapters: () async {
                          if (books.isEmpty) return;
                          final selected = await showModalBottomSheet<Book>(
                            context: context,
                            builder: (ctx) => SafeArea(
                              child: ListView(shrinkWrap: true, children: [
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text('کتاب موردنظر را انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                for (final item in books)
                                  ListTile(
                                    leading: const Icon(Icons.menu_book_outlined),
                                    title: Text(item.title),
                                    onTap: () => Navigator.pop(ctx, item),
                                  ),
                              ]),
                            ),
                          );
                          if (selected != null && mounted) {
                            await Navigator.push(context, MaterialPageRoute(
                              builder: (_) => BookPage(book: selected, isAdmin: true, onChanged: _saveBooks),
                            ));
                            if (mounted) setState(() {});
                          }
                        },
                        onReviewSubmissions: _reviewSubmissions,
                        onChangePassword: _changeAdminPin,
                        onOpenOwnerPanel: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => OwnerControlPanelPage(
                              onChangePassword: _changeAdminPin,
                              onOpenSection: (section) => _openManagementSection(section),
                            ),
                          ));
                        },
                        onOpenSection: (section) => _openManagementSection(section),
                      ),
                    ));
                  },
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('مدیریت (فقط مدیر)', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7656A5))),
                ),
                ListTile(
                  leading: const Icon(Icons.inbox_outlined),
                  title: Text(_uiText(appLanguage, 'بررسی نوشته‌های کاربران', 'Review user submissions', 'مراجعة مشاركات المستخدمين')),
                  onTap: () { Navigator.pop(context); _reviewSubmissions(); },
                ),
                ListTile(
                  leading: const Icon(Icons.add_box_outlined),
                  title: Text(_uiText(appLanguage, 'افزودن کتاب', 'Add a book', 'إضافة كتاب')),
                  onTap: () {
                    Navigator.pop(context);
                    _editBook();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text(_uiText(appLanguage, 'ویرایش کتاب‌ها و ظاهرشان', 'Edit books and covers', 'تعديل الكتب وأغلفتها')),
                  onTap: () async {
                    Navigator.pop(context);
                    if (books.isEmpty) return;
                    final selected = await showModalBottomSheet<Book>(
                      context: context,
                      builder: (ctx) => SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            for (final item in books)
                              ListTile(
                                leading: const Icon(Icons.menu_book_outlined),
                                title: Text(item.title),
                                onTap: () => Navigator.pop(ctx, item),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (selected != null && mounted) await _editBook(book: selected);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
                  title: Text(_uiText(appLanguage, 'حذف کامل کتاب', 'Delete a complete book', 'حذف كتاب بالكامل')),
                  subtitle: Text(_uiText(appLanguage, 'حذف کتاب و تمام فصل‌های آن', 'Delete a book and all its chapters', 'حذف الكتاب وجميع فصوله')),
                  onTap: () {
                    Navigator.pop(context);
                    _chooseBookToDelete();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.library_add_check_outlined),
                  title: Text(_uiText(appLanguage, 'مدیریت فصل‌ها و متن کتاب', 'Manage chapters and book text', 'إدارة الفصول ونص الكتاب')),
                  onTap: () async {
                    Navigator.pop(context);
                    if (books.isEmpty) return;
                    final selected = await showModalBottomSheet<Book>(
                      context: context,
                      builder: (ctx) => SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('کتاب موردنظر را انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            for (final item in books)
                              ListTile(
                                leading: const Icon(Icons.menu_book_outlined),
                                title: Text(item.title),
                                onTap: () => Navigator.pop(ctx, item),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (selected != null && mounted) {
                      await Navigator.push(context, MaterialPageRoute(
                        builder: (_) => BookPage(book: selected, isAdmin: true, onChanged: _saveBooks),
                      ));
                      if (mounted) setState(() {});
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(_uiText(appLanguage, 'تنظیمات مدیر و تغییر رمز', 'Admin settings & password', 'إعدادات المدير وكلمة المرور')),
                  onTap: () { Navigator.pop(context); _changeAdminPin(); },
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(_uiText(appLanguage, 'خروج از مدیریت', 'Exit admin mode', 'الخروج من وضع المدير')),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => isAdmin = false);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : UserHomeExperience(
              books: books,
              language: appLanguage,
              isAdmin: isAdmin,
              onEditBook: (book) => _editBook(book: book),
              onDeleteBook: _deleteBook,
              selectedCategory: selectedCategory,
              onSelectCategory: (value) => setState(() => selectedCategory = value),
              onOpenBook: (book) async {
                await Navigator.push(context, MaterialPageRoute(
                  builder: (_) => BookPage(book: book, isAdmin: isAdmin, onChanged: _saveBooks),
                ));
                if (mounted) setState(() {});
              },
              onWriteBook: _writeBookSubmission,
              onFeedback: _sendFeedback,
              onMySubmissions: _mySubmissions,
               onAddBook: () => _editBook(),
            ),
    ),
  );
}



class AppearanceSettingsPage extends StatefulWidget {
  const AppearanceSettingsPage({super.key});
  @override
  State<AppearanceSettingsPage> createState() => _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<AppearanceSettingsPage> {
  static const _colors = <(String, Color)>[
    ('بنفش یاسی', Color(0xFF7656A5)), ('سبز زمردی', Color(0xFF287A61)),
    ('آبی اقیانوسی', Color(0xFF286A9B)), ('صورتی گل‌بهی', Color(0xFFB94E78)),
    ('زرشکی', Color(0xFF8D3455)), ('قهوه‌ای گرم', Color(0xFF8B5E3C)),
    ('فیروزه‌ای', Color(0xFF168A91)), ('سرمه‌ای', Color(0xFF35466E)),
  ];
  static const _fonts = <(String, String)>[
    ('پیش‌فرض گوشی', ''), ('سریف کلاسیک', 'serif'),
    ('گرد و دوستانه', 'sans-serif-rounded'), ('ساده و خوانا', 'sans-serif'),
    ('باریک', 'sans-serif-condensed'), ('تک‌فاصله', 'monospace'),
  ];
  late Color selectedColor;
  late String selectedFont;
  String selectedStyle = 'soft';

  @override
  void initState() {
    super.initState();
    selectedColor = _appAccentColor;
    selectedFont = _appFontFamily;
    _loadStyle();
  }

  Future<void> _loadStyle() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => selectedStyle = prefs.getString('donya_app_layout_v1') ?? 'soft');
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('donya_app_accent_v1', selectedColor.toARGB32());
    await prefs.setString('donya_app_font_v1', selectedFont);
    await prefs.setString('donya_app_layout_v1', selectedStyle);
    _appAccentColor = selectedColor;
    _appFontFamily = selectedFont;
    _appLayoutStyle = selectedStyle;
    _appearanceRevision.value++;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تنظیمات ظاهری ذخیره شد.')),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(backgroundColor: selectedColor, foregroundColor: Colors.white,
        title: const Text('تنظیمات ظاهری')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('رنگ اصلی برنامه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final item in _colors)
              InkWell(
                onTap: () => setState(() => selectedColor = item.$2),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 104, padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: item.$2.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: selectedColor == item.$2 ? item.$2 : Colors.black12,
                      width: selectedColor == item.$2 ? 2 : 1),
                  ),
                  child: Column(children: [
                    CircleAvatar(backgroundColor: item.$2, radius: 17),
                    const SizedBox(height: 5), Text(item.$1, style: const TextStyle(fontSize: 11)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 22),
          const Text('فونت برنامه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: selectedFont, isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [for (final font in _fonts) DropdownMenuItem(value: font.$2, child: Text(font.$1))],
            onChanged: (value) => setState(() => selectedFont = value ?? ''),
          ),
          const SizedBox(height: 22),
          const Text('طرح نمایش کتابخانه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          RadioListTile<String>(value: 'soft', groupValue: selectedStyle,
            title: const Text('نرم و گرد'), subtitle: const Text('گوشه‌های گرد و فاصله‌گذاری لطیف'),
            onChanged: (value) => setState(() => selectedStyle = value ?? 'soft')),
          RadioListTile<String>(value: 'classic', groupValue: selectedStyle,
            title: const Text('کلاسیک'), subtitle: const Text('ظاهر ساده و رسمی‌تر'),
            onChanged: (value) => setState(() => selectedStyle = value ?? 'classic')),
          const SizedBox(height: 12),
          Card(color: selectedColor.withValues(alpha: .10), child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              Icon(Icons.auto_stories_rounded, size: 38, color: selectedColor),
              const SizedBox(height: 8),
              Text('پیش‌نمایش دنیای رنگی من',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: selectedColor,
                  fontFamily: selectedFont.isEmpty ? null : selectedFont)),
              const SizedBox(height: 4),
              Text('کتابخانه‌ای با رنگ، طرح و نوشته دلخواه شما', textAlign: TextAlign.center,
                style: TextStyle(fontFamily: selectedFont.isEmpty ? null : selectedFont)),
            ]),
          )),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: selectedColor, minimumSize: const Size.fromHeight(50)),
            onPressed: _save, icon: const Icon(Icons.save_outlined), label: const Text('ذخیره تنظیمات')),
        ],
      ),
    ),
  );
}

class AudioLibraryPage extends StatefulWidget {
  const AudioLibraryPage({super.key, required this.books});
  final List<Book> books;

  @override
  State<AudioLibraryPage> createState() => _AudioLibraryPageState();
}

class _AudioLibraryPageState extends State<AudioLibraryPage> {
  final FlutterTts _tts = FlutterTts();
  static const Color _purple = Color(0xFF5420C8);
  static const Color _deepPurple = Color(0xFF351080);
  static const List<Map<String, dynamic>> _readingStyles = [
    {'id': 'calm', 'title': 'آرام و شمرده', 'rate': 0.38, 'pitch': 0.92},
    {'id': 'normal', 'title': 'معمولی', 'rate': 0.48, 'pitch': 1.0},
    {'id': 'lively', 'title': 'شاد و پرانرژی', 'rate': 0.56, 'pitch': 1.08},
  ];

  List<Map<String, dynamic>> _voices = [];
  String? _voiceKey;
  String _styleId = 'normal';
  String? _bookId;
  String? _chapterId;
  bool _loading = true;
  bool _speaking = false;
  String? _error;

  Book? get _selectedBook {
    for (final book in widget.books) {
      if (book.id == _bookId) return book;
    }
    return widget.books.isEmpty ? null : widget.books.first;
  }

  Chapter? get _selectedChapter {
    final chapters = _selectedBook?.chapters ?? const <Chapter>[];
    for (final chapter in chapters) {
      if (chapter.id == _chapterId) return chapter;
    }
    return chapters.isEmpty ? null : chapters.first;
  }

  Map<String, dynamic>? get _selectedVoice {
    for (final voice in _voices) {
      if ('${voice['name']}|${voice['locale']}' == _voiceKey) return voice;
    }
    return _voices.isEmpty ? null : _voices.first;
  }

  Map<String, dynamic> get _selectedStyle =>
      _readingStyles.firstWhere((style) => style['id'] == _styleId);

  @override
  void initState() {
    super.initState();
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('fa-IR');
      final raw = await _tts.getVoices;
      final voices = <Map<String, dynamic>>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            final voice = Map<String, dynamic>.from(item);
            final locale = (voice['locale'] ?? '').toString().toLowerCase();
            if (locale.startsWith('fa')) voices.add(voice);
          }
        }
      }
      voices.sort((a, b) => (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()));
      if (!mounted) return;
      setState(() {
        _voices = voices;
        if (voices.isNotEmpty) {
          _voiceKey = '${voices.first['name']}|${voices.first['locale']}';
        } else {
          _error = 'صدای فارسی در موتور گفتار این گوشی پیدا نشد. برنامه تلاش می‌کند از تنظیمات پیش‌فرض موتور گفتار استفاده کند؛ نتیجه به پشتیبانی گوشی بستگی دارد.';
        }
        _loading = false;
      });
      if (voices.isNotEmpty) await _applyVoiceAndStyle();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'راه‌اندازی صدای فارسی ممکن نشد. موتور گفتار گوشی را بررسی کن.';
      });
    }
  }

  Future<void> _applyVoiceAndStyle() async {
    final voice = _selectedVoice;
    if (voice != null) {
      await _tts.setVoice({
        'name': voice['name'].toString(),
        'locale': voice['locale'].toString(),
      });
    }
    final style = _selectedStyle;
    await _tts.setSpeechRate(style['rate'] as double);
    await _tts.setPitch(style['pitch'] as double);
  }

  Future<void> _speakText(String text) async {
    if (text.trim().isEmpty) {
      _showMessage('متنی برای خواندن در این فصل وجود ندارد.');
      return;
    }
    try {
      await _tts.stop();
      if (_voices.isNotEmpty) {
        await _applyVoiceAndStyle();
      } else {
        await _tts.setLanguage('fa-IR');
        await _tts.setSpeechRate(_selectedStyle['rate'] as double);
        await _tts.setPitch(_selectedStyle['pitch'] as double);
      }
      if (mounted) setState(() => _speaking = true);
      // متن‌های طولانی به قسمت‌های کوچک‌تر تقسیم می‌شوند تا محدودیت موتور گفتار رعایت شود.
      final chunks = <String>[];
      var remaining = text.trim();
      while (remaining.length > 2500) {
        var cut = remaining.lastIndexOf(' ', 2500);
        if (cut < 1200) cut = 2500;
        chunks.add(remaining.substring(0, cut));
        remaining = remaining.substring(cut).trimLeft();
      }
      if (remaining.isNotEmpty) chunks.add(remaining);
      for (final chunk in chunks) {
        if (!mounted || !_speaking) break;
        await _tts.speak(chunk);
      }
    } catch (_) {
      _showMessage('پخش صدا با خطا روبه‌رو شد. دوباره امتحان کن.');
    } finally {
      if (mounted) setState(() => _speaking = false);
    }
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    if (mounted) setState(() => _speaking = false);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = _selectedBook;
    final chapter = _selectedChapter;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFEDE4FF), Color(0xFFFFE9F3)]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(children: [
            Icon(Icons.headphones_rounded, size: 48, color: _purple),
            SizedBox(height: 8),
            Text('دنیای شنیدنی من', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _deepPurple)),
            SizedBox(height: 5),
            Text('کتاب را با صدای فارسی بشنو. اگر گوشی صدای فارسی نداشته باشد، برنامه تلاش می‌کند از موتور گفتار پیش‌فرض استفاده کند.',
              textAlign: TextAlign.center, style: TextStyle(height: 1.7)),
          ]),
        ),
        const SizedBox(height: 16),
        if (_loading) const Center(child: Padding(
          padding: EdgeInsets.all(18), child: CircularProgressIndicator(),
        )),
        if (_error != null) Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFF3D9), borderRadius: BorderRadius.circular(12)),
          child: Text(_error!, textAlign: TextAlign.right, style: const TextStyle(height: 1.6)),
        ),
        if (_voices.isNotEmpty) ...[
          const Text('انتخاب صدای گوینده', textAlign: TextAlign.right,
            style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            value: _voiceKey,
            isExpanded: true,
            decoration: const InputDecoration(filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
            items: _voices.map((voice) {
              final key = '${voice['name']}|${voice['locale']}';
              final name = (voice['name'] ?? 'صدای فارسی').toString();
              return DropdownMenuItem(value: key, child: Text(name, overflow: TextOverflow.ellipsis));
            }).toList(),
            onChanged: (value) async {
              if (value == null) return;
              setState(() => _voiceKey = value);
              await _applyVoiceAndStyle();
            },
          ),
          const SizedBox(height: 16),
          const Text('سبک خواندن', textAlign: TextAlign.right,
            style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: _readingStyles.map((style) => ChoiceChip(
              label: Text(style['title'] as String),
              selected: _styleId == style['id'],
              onSelected: (_) async {
                setState(() => _styleId = style['id'] as String);
                await _applyVoiceAndStyle();
              },
            )).toList(),
          ),
          const SizedBox(height: 16),
        ],
        const Text('انتخاب کتاب و فصل', textAlign: TextAlign.right,
          style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
        const SizedBox(height: 7),
        if (widget.books.isEmpty)
          const Text('هنوز کتابی در کتابخانه وجود ندارد.')
        else ...[
          DropdownButtonFormField<String>(
            value: book?.id,
            isExpanded: true,
            decoration: const InputDecoration(filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(), labelText: 'کتاب'),
            items: widget.books.map((item) => DropdownMenuItem(
              value: item.id, child: Text(item.title, overflow: TextOverflow.ellipsis),
            )).toList(),
            onChanged: (value) => setState(() {
              _bookId = value;
              _chapterId = null;
            }),
          ),
          const SizedBox(height: 10),
          if (book != null && book.chapters.isNotEmpty)
            DropdownButtonFormField<String>(
              value: chapter?.id,
              isExpanded: true,
              decoration: const InputDecoration(filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(), labelText: 'فصل'),
              items: book.chapters.map((item) => DropdownMenuItem(
                value: item.id, child: Text(item.title, overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (value) => setState(() => _chapterId = value),
            )
          else
            const Text('برای این کتاب هنوز فصلی ثبت نشده است.'),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: FilledButton.icon(
            onPressed: _loading || chapter == null || _speaking
                ? null : () => _speakText(chapter.body),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('خواندن فصل'),
          )),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _speaking ? _stopSpeaking : null,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('توقف'),
          ),
        ]),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _loading || _speaking
              ? null : () => _speakText('سلام! به دنیای شنیدنی من خوش آمدی. این نمونه صدای انتخاب‌شده برای کتاب‌خوانی است.'),
          icon: const Icon(Icons.volume_up_rounded),
          label: const Text('شنیدن نمونه صدا'),
        ),
        const SizedBox(height: 12),
        const Text('توجه: این نسخه هنوز به سرویس آنلاین تبدیل متن به گفتار متصل نیست؛ بنابراین پخش فارسی در گوشی‌هایی که موتور گفتارشان از فارسی پشتیبانی نمی‌کند تضمین‌شده نیست. سبک‌های آرام، معمولی و پرانرژی با تغییر سرعت و زیر و بمی ساخته می‌شوند.',
          textAlign: TextAlign.right, style: TextStyle(fontSize: 11, height: 1.7, color: Colors.black54)),
      ],
    );
  }
}

class UserHomeExperience extends StatefulWidget {
  const UserHomeExperience({
    super.key,
    required this.books,
    required this.language,
    required this.isAdmin,
    required this.onEditBook,
    required this.onDeleteBook,
    required this.selectedCategory,
    required this.onSelectCategory,
    required this.onOpenBook,
    required this.onWriteBook,
    required this.onFeedback,
    required this.onMySubmissions,
    required this.onAddBook,
  });

  final List<Book> books;
  final String language;
  final bool isAdmin;
  final Future<void> Function(Book) onEditBook;
  final Future<void> Function(Book) onDeleteBook;
  final String? selectedCategory;
  final ValueChanged<String?> onSelectCategory;
  final ValueChanged<Book> onOpenBook;
  final VoidCallback onWriteBook;
  final VoidCallback onFeedback;
  final VoidCallback onMySubmissions;
  final Future<void> Function() onAddBook;

  @override
  State<UserHomeExperience> createState() => _UserHomeExperienceState();
}

class _UserHomeExperienceState extends State<UserHomeExperience> {
  static const _favoritesKey = 'donya_user_favorites_v1';
  static const _purple = Color(0xFF5420C8);
  static const _deepPurple = Color(0xFF351080);
  static const _page = Color(0xFFFAF6FF);
  int _tab = 0;
  String _query = '';
  String? _selectedCategory;
  Set<String> _favorites = {};
  bool _favoritesLoaded = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.selectedCategory;
    _loadFavorites();
  }

  @override
  void didUpdateWidget(covariant UserHomeExperience oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory) {
      _selectedCategory = widget.selectedCategory;
    }
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favorites = (prefs.getStringList(_favoritesKey) ?? <String>[]).toSet();
      _favoritesLoaded = true;
    });
  }

  Future<void> _toggleFavorite(Book book) async {
    setState(() {
      if (_favorites.contains(book.id)) {
        _favorites.remove(book.id);
      } else {
        _favorites.add(book.id);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favorites.toList());
  }

  static const Map<String, List<String>> _categoryKeywords = {
    'علمی و آموزشی': ['علم', 'آموزش', 'دانش', 'پژوهش', 'یادگیری'],
    'علمی‌تخیلی': ['تخیلی', 'فضا', 'آینده', 'ربات', 'جهان'],
    'ادبیات و رمان': ['رمان', 'ادبی', 'داستان'],
    'عاشقانه': ['عاشق', 'عشق', 'احساس'],
    'تاریخی': ['تاریخ', 'تاریخی', 'باستان'],
    'معمایی و جنایی': ['معما', 'جنایی', 'راز', 'کارآگاه'],
    'فانتزی و ماجراجویی': ['فانتزی', 'جادو', 'ماجراجویی', 'افسانه'],
    'ترسناک و هیجانی': ['ترسناک', 'وحشت', 'هیجان'],
    'روان‌شناسی و خودشناسی': ['روان', 'خودشناسی', 'شخصیت', 'ذهن'],
    'موفقیت و انگیزشی': ['موفقیت', 'انگیزه', 'هدف', 'پیشرفت'],
    'کودک و نوجوان': ['کودک', 'نوجوان', 'قصه کودک'],
    'قصه کودکانه': ['قصه کودکانه', 'داستان کودکانه', 'قصه'],
    'شعر کودکانه': ['شعر کودکانه', 'شعرهای کودکانه', 'لالایی'],
    'ادبیات خارجی': ['ادبیات خارجی', 'aesop', 'alice', 'ازوپ', 'آلیس'],
    'شعر و ادبیات کلاسیک': ['شعر', 'غزل', 'مثنوی', 'کلاسیک'],
    'زندگی‌نامه و خاطرات': ['زندگی‌نامه', 'خاطرات', 'زندگی نامه'],
    'داستان کوتاه': ['داستان کوتاه', 'داستانک'],
    'طنز و سرگرمی': ['طنز', 'سرگرمی', 'کمدی'],
  };

  List<Book> get _filteredBooks {
    final q = _query.trim().toLowerCase();
    return widget.books.where((b) {
      final searchable = '${b.title} ${b.author} ${b.description}'.toLowerCase();
      final matchesQuery = q.isEmpty || searchable.contains(q);
      final keywords = widget.selectedCategory == null ? null : _categoryKeywords[widget.selectedCategory!];
      final matchesCategory = keywords == null || keywords.any((word) => searchable.contains(word));
      return matchesQuery && matchesCategory;
    }).toList();
  }

  List<Book> get _favoriteBooks =>
      widget.books.where((b) => _favorites.contains(b.id)).toList();

  void _openSpecialOffers() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => SpecialOffersPage(
        books: widget.books,
        onOpenBook: widget.onOpenBook,
        isAdmin: widget.isAdmin,
        onAddBook: widget.onAddBook,
        onDeleteBook: widget.onDeleteBook,
        onEditBook: widget.onEditBook,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _homePage(),
      _booksPage(),
      _favoritesPage(),
      _audioPage(),
      _supportPage(),
    ];
    return Scaffold(
      backgroundColor: _page,
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  Widget _bottomNavigation() {
    final labels = [
      _uiText(widget.language, 'خانه', 'Home', 'الرئيسية'),
      _uiText(widget.language, 'کتاب‌ها', 'Books', 'الكتب'),
      _uiText(widget.language, 'علاقه‌مندی‌ها', 'Favorites', 'المفضلة'),
      _uiText(widget.language, 'کتاب صوتی', 'Audiobooks', 'الكتب الصوتية'),
      _uiText(widget.language, 'پشتیبانی', 'Support', 'الدعم'),
    ];
    const icons = [Icons.home_rounded, Icons.menu_book_rounded, Icons.favorite_rounded, Icons.headphones_rounded, Icons.support_agent_rounded];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        boxShadow: [BoxShadow(color: _purple.withOpacity(.12), blurRadius: 18, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: List.generate(labels.length, (i) {
              final active = _tab == i;
              return Expanded(child: InkWell(
                onTap: () => setState(() => _tab = i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icons[i], size: 25, color: active ? _purple : const Color(0xFF9B91AE)),
                    const SizedBox(height: 4),
                    Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, fontWeight: active ? FontWeight.bold : FontWeight.w500,
                        color: active ? _purple : const Color(0xFF766D84))),
                    if (active) Container(margin: const EdgeInsets.only(top: 4), width: 28, height: 3,
                      decoration: BoxDecoration(color: _purple, borderRadius: BorderRadius.circular(4))),
                  ],
                ),
              ));
            }),
          ),
        ),
      ),
    );
  }

  Widget _homePage() {
    final books = _filteredBooks;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _searchBox()),
        SliverToBoxAdapter(child: _welcomeBanner()),
        SliverToBoxAdapter(child: _shortcutTiles()),
        SliverToBoxAdapter(child: _categorySection()),
        SliverToBoxAdapter(child: _sectionHeader('کتاب‌های پیشنهادی', Icons.star_rounded, onSeeAll: () => setState(() => _tab = 1))),
        SliverToBoxAdapter(child: _horizontalBooks(books)),
        SliverToBoxAdapter(child: _specialOfferBanner()),
        SliverToBoxAdapter(child: _sectionHeader('داستان‌های پرطرفدار', Icons.workspace_premium_rounded, onSeeAll: () => setState(() => _tab = 1))),
        SliverToBoxAdapter(child: _horizontalBooks(books.reversed.toList())),
        const SliverToBoxAdapter(child: SizedBox(height: 18)),
      ],
    );
  }

  Widget _categorySection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Row(children: [
          const Spacer(),
          Text(_uiText(widget.language, 'دسته‌بندی کتاب‌ها', 'Book categories', 'تصنيفات الكتب'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _deepPurple)),
          const SizedBox(width: 6),
          const Icon(Icons.category_rounded, color: _purple),
        ]),
        if (_selectedCategory != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () { setState(() => _selectedCategory = null); widget.onSelectCategory(null); },
              icon: const Icon(Icons.close, size: 16),
              label: Text(_uiText(widget.language, 'دسته انتخاب‌شده: $_selectedCategory  •  نمایش همه', 'Selected: $_selectedCategory  •  Show all', 'المحدد: ${_categoryTitle(_selectedCategory!, widget.language)}  •  عرض الكل')),
            ),
          ),
        if (_selectedCategory != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_uiText(widget.language, 'نتایج دسته «$_selectedCategory» بر اساس عنوان و توضیحات کتاب‌ها نمایش داده می‌شود.', 'Books matching “$_selectedCategory” are shown by title and description.', 'تُعرض الكتب المطابقة لـ «${_categoryTitle(_selectedCategory!, widget.language)}» حسب العنوان والوصف.'),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 10, color: Colors.black54)),
          ),
      ]),
    );
  }

  Widget _searchBox() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: TextField(
      textDirection: widget.language == 'en' ? TextDirection.ltr : TextDirection.rtl,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: _uiText(widget.language, 'جست‌وجو در کتاب‌ها...', 'Search books...', 'ابحث في الكتب...'),
        prefixIcon: const Icon(Icons.search_rounded, color: _purple),
        filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
      ),
    ),
  );

  Widget _welcomeBanner() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
    height: 150,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
        colors: [Color(0xFFFFE6B8), Color(0xFFFFF8E8), Color(0xFFE7F3FF)]),
      border: Border.all(color: const Color(0xFFFFD98A)),
    ),
    child: Stack(children: [
      Positioned(left: 12, bottom: 8, child: Icon(Icons.auto_awesome, color: Colors.orange.shade300, size: 30)),
      Positioned(right: 14, top: 12, child: Icon(Icons.local_florist_rounded, color: Colors.green.shade300, size: 28)),
      Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(_uiText(widget.language, 'به دنیای رنگی من خوش آمدید ❤️', 'Welcome to My Colorful World ❤️', 'أهلاً بك في عالمي الملوّن ❤️'),
            textAlign: TextAlign.right, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: _deepPurple)),
          const SizedBox(height: 8),
          Text(_uiText(widget.language, 'با کتاب‌ها، دنیای بهتری بسازیم', 'Let’s build a better world with books', 'لنبنِ عالماً أجمل بالكتب'),
            style: TextStyle(fontSize: 13, color: _deepPurple)),
          const SizedBox(height: 10),
          Text(_uiText(widget.language, '${widget.books.length} کتاب در کتابخانه', '${widget.books.length} books in the library', '${widget.books.length} كتاب في المكتبة'), style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      ),
    ]),
  );

  Widget _shortcutTiles() {
    final tiles = [
      (_uiText(widget.language, 'کتاب‌های من', 'My books', 'كتبي'), Icons.menu_book_rounded, const Color(0xFFDDF2FF), () => setState(() => _tab = 1)),
      (_uiText(widget.language, 'داستان‌های جدید', 'New stories', 'قصص جديدة'), Icons.star_rounded, const Color(0xFFFFEBCB), () => setState(() => _tab = 1)),
      (_uiText(widget.language, 'علاقه‌مندی‌ها', 'Favorites', 'المفضلة'), Icons.favorite_rounded, const Color(0xFFFFE0F0), () => setState(() => _tab = 2)),
      (_uiText(widget.language, 'کتاب صوتی', 'Audiobooks', 'الكتب الصوتية'), Icons.headphones_rounded, const Color(0xFFECE2FF), () => setState(() => _tab = 3)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Row(children: tiles.map((item) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: item.$4,
            child: Container(
              height: 105,
              decoration: BoxDecoration(color: item.$3, borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _purple.withOpacity(.10))),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(item.$2, color: _purple, size: 31),
                const SizedBox(height: 8),
                Text(item.$1, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: _deepPurple)),
              ]),
            ),
          ),
        ),
      )).toList()),
    );
  }

  Widget _sectionHeader(String title, IconData icon, {VoidCallback? onSeeAll}) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
    child: Row(children: [
      if (onSeeAll != null) TextButton(onPressed: onSeeAll, child: Text(_uiText(widget.language, 'مشاهده همه', 'See all', 'عرض الكل'))),
      const Spacer(),
      Text(title == 'کتاب‌های پیشنهادی' ? _uiText(widget.language, title, 'Recommended books', 'كتب مقترحة') : title == 'داستان‌های پرطرفدار' ? _uiText(widget.language, title, 'Popular stories', 'قصص شائعة') : title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _deepPurple)),
      const SizedBox(width: 6),
      Icon(icon, color: _purple),
    ]),
  );

  Widget _horizontalBooks(List<Book> books) {
    if (books.isEmpty) return Padding(
      padding: const EdgeInsets.all(20), child: Center(child: Text(_uiText(widget.language, 'هنوز کتابی برای نمایش وجود ندارد.', 'No books to display yet.', 'لا توجد كتب للعرض بعد.'))),
    );
    return SizedBox(
      height: 180,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        scrollDirection: Axis.horizontal,
        itemCount: books.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => SizedBox(width: 130, child: _bookCard(books[i], compact: true)),
      ),
    );
  }

  IconData _coverIcon(Book book) {
    final title = book.title.toLowerCase();
    if (title.contains('ماهی') || title.contains('رود')) return Icons.water_rounded;
    if (title.contains('بادبادک') || title.contains('آسمان') || title.contains('ستاره')) return Icons.nights_stay_rounded;
    if (title.contains('گنجشک') || title.contains('پرنده')) return Icons.flutter_dash_rounded;
    if (title.contains('روباه') || title.contains('جنگل')) return Icons.forest_rounded;
    if (title.contains('شعر') || title.contains('لالایی')) return Icons.music_note_rounded;
    if (title.contains('آلیس') || title.contains('عجایب')) return Icons.auto_awesome_rounded;
    if (title.contains('نامه') || title.contains('عاشق')) return Icons.mail_rounded;
    if (title.contains('حکایت') || title.contains('ازوپ')) return Icons.menu_book_rounded;
    return Icons.auto_stories_rounded;
  }

  Widget _bookCard(Book book, {bool compact = false}) {
    final favorite = _favorites.contains(book.id);
    final coverRadius = BorderRadius.circular(_appLayoutStyle == 'classic' ? 5 : 15);
    return InkWell(
      borderRadius: BorderRadius.circular(_appLayoutStyle == 'classic' ? 5 : 17),
      onTap: () => widget.onOpenBook(book),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Stack(children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFE9DDFB),
              borderRadius: coverRadius,
              image: book.coverImageBase64 == null ? null : DecorationImage(
                image: MemoryImage(base64Decode(book.coverImageBase64!)), fit: BoxFit.cover),
              gradient: book.coverImageBase64 == null ? LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [_coverColor(book.coverStyle), _coverColor(book.coverStyle).withValues(alpha: .72)]) : null,
            ),
            child: book.coverImageBase64 == null ? Padding(
              padding: const EdgeInsets.fromLTRB(9, 12, 9, 10),
              child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Align(alignment: Alignment.topRight,
                  child: Icon(Icons.auto_awesome_rounded, color: Colors.white.withValues(alpha: .75), size: 15)),
                Icon(_coverIcon(book), color: Colors.white, size: compact ? 34 : 43),
                Text(book.title, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                Text(book.author.isEmpty ? 'دنیای رنگی من' : book.author,
                  maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: .82), fontSize: 8)),
              ]),
            ) : null,
          ),
          if (widget.isAdmin)
            Positioned(top: 4, right: 4, child: Material(
              color: Colors.white.withOpacity(.95),
              shape: const CircleBorder(),
              child: PopupMenuButton<String>(
                tooltip: 'گزینه‌های کتاب',
                padding: const EdgeInsets.all(4),
                icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF351080), size: 20),
                onSelected: (value) {
                  if (value == 'edit') widget.onEditBook(book);
                  if (value == 'delete') widget.onDeleteBook(book);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: ListTile(
                    dense: true, leading: Icon(Icons.edit_outlined), title: Text('ویرایش کتاب'))),
                  PopupMenuItem(value: 'delete', child: ListTile(
                    dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('حذف کتاب'))),
                ],
              ),
            )),
          Positioned(top: 5, left: 5, child: Material(
            color: Colors.white.withOpacity(.92), shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _toggleFavorite(book),
              child: Padding(padding: const EdgeInsets.all(5), child: Icon(
                favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 17, color: favorite ? Colors.pink : _purple)),
            ),
          )),
        ])),
        const SizedBox(height: 6),
        Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _deepPurple)),
        if (!compact) Text(book.author.isEmpty ? '${book.chapters.length} فصل' : book.author,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Colors.black54)),
      ]),
    );
  }

  Widget _specialOfferBanner() => InkWell(
    onTap: _openSpecialOffers,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      margin: const EdgeInsets.fromLTRB(14, 15, 14, 5),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFFFFD46E), Color(0xFFFFF0BE), Color(0xFFFFE1A2)]),
        border: Border.all(color: const Color(0xFFFFC64D)),
      ),
      child: Row(children: [
        const Icon(Icons.card_giftcard_rounded, size: 48, color: _purple),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_uiText(widget.language, 'پیشنهاد ویژه ⭐', 'Special picks ⭐', 'اختيارات مميزة ⭐'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _deepPurple)),
          SizedBox(height: 5),
          Text(_uiText(widget.language, 'کتاب‌های منتخب و پیشنهادهای تازه را ببینید', 'Explore selected books and new picks', 'اكتشف الكتب المختارة والاقتراحات الجديدة'), textAlign: TextAlign.right,
            style: TextStyle(fontSize: 11, color: _deepPurple)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: _purple, size: 17),
      ]),
    ),
  );

  Widget _booksPage() => Column(children: [
    _pageTitle('کتاب‌های من', 'کتاب موردنظرت را پیدا کن', Icons.menu_book_rounded),
    Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 10), child: _searchBox()),
    Expanded(child: _filteredBooks.isEmpty
      ? Center(child: Text(_uiText(widget.language, 'کتابی پیدا نشد.', 'No books found.', 'لم يتم العثور على كتب.')))
      : GridView.builder(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, childAspectRatio: .72, crossAxisSpacing: 9, mainAxisSpacing: 10),
          itemCount: _filteredBooks.length,
          itemBuilder: (_, i) => _bookCard(_filteredBooks[i]),
        )),
  ]);

  Widget _favoritesPage() => Column(children: [
    _pageTitle('علاقه‌مندی‌های من', 'کتاب‌هایی که دوست داری', Icons.favorite_rounded),
    Expanded(child: !_favoritesLoaded
      ? const Center(child: CircularProgressIndicator())
      : _favoriteBooks.isEmpty
        ? Center(child: Text(_uiText(widget.language, 'هنوز کتابی به علاقه‌مندی‌ها اضافه نکرده‌ای.', 'You have not added any favorites yet.', 'لم تضف أي كتب إلى المفضلة بعد.')))
        : GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, childAspectRatio: .72, crossAxisSpacing: 9, mainAxisSpacing: 10),
            itemCount: _favoriteBooks.length,
            itemBuilder: (_, i) => _bookCard(_favoriteBooks[i]),
          )),
  ]);

  Widget _audioPage() => AudioLibraryPage(books: widget.books);

  Widget _supportPage() => ListView(padding: const EdgeInsets.all(16), children: [
    _pageTitle('پشتیبانی', 'کنار شما هستیم', Icons.support_agent_rounded),
    _supportTile(Icons.chat_bubble_outline_rounded, 'ارسال پیام و پیشنهاد', 'نظر یا مشکل خود را برای ما بفرستید', widget.onFeedback),
    _supportTile(Icons.edit_note_rounded, 'خودت بنویس', 'ارسال نوشته برای بررسی و انتشار', widget.onWriteBook),
    _supportTile(Icons.fact_check_outlined, 'پیگیری نوشته‌ها', 'وضعیت نوشته‌های ارسالی را ببینید', widget.onMySubmissions),
    _supportTile(Icons.help_outline_rounded, 'راهنمای برنامه', 'راهنمای استفاده از کتابخانه', () => _showHelp()),
    const SizedBox(height: 14),
    Center(child: Text(_uiText(widget.language, 'دنیای رنگی من؛ همراه قصه‌ها و نوشته‌های شما ❤️', 'My Colorful World — stories and words with you ❤️', 'عالمي الملوّن؛ رفيق قصصكم وكتاباتكم ❤️'),
      textAlign: TextAlign.center, style: TextStyle(color: Colors.black54))),
  ]);

  Widget _pageTitle(String title, String subtitle, IconData icon) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [_purple, _deepPurple]),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
    ),
    child: Row(children: [
      Icon(icon, size: 34, color: Colors.white),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ])),
    ]),
  );

  Widget _supportTile(IconData icon, String title, String subtitle, VoidCallback action) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFEDE4FF), child: Icon(icon, color: _purple)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_left_rounded, color: _purple),
      onTap: action,
    ),
  );

  void _showHelp() {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('راهنمای دنیای رنگی من'),
      content: const Text('از بخش کتاب‌ها، کتاب دلخواهت را باز کن. با علامت قلب آن را به علاقه‌مندی‌ها اضافه کن. برای ارسال نوشته یا نظر، از بخش پشتیبانی استفاده کن.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
    ));
  }
}

class SpecialOffersPage extends StatefulWidget {
  const SpecialOffersPage({
    super.key,
    required this.books,
    required this.onOpenBook,
    required this.isAdmin,
    required this.onAddBook,
    required this.onDeleteBook,
    required this.onEditBook,
  });
  final List<Book> books;
  final ValueChanged<Book> onOpenBook;
  final bool isAdmin;
  final Future<void> Function() onAddBook;
  final Future<void> Function(Book) onDeleteBook;
  final Future<void> Function(Book) onEditBook;

  @override
  State<SpecialOffersPage> createState() => _SpecialOffersPageState();
}

class _SpecialOffersPageState extends State<SpecialOffersPage> {
  Future<Book?> _chooseBook(String title, IconData icon) async {
    if (widget.books.isEmpty) return null;
    return showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final book in widget.books)
            ListTile(
              leading: Icon(icon, color: const Color(0xFF5420C8)),
              title: Text(book.title),
              subtitle: Text(book.author),
              onTap: () => Navigator.pop(ctx, book),
            ),
        ]),
      ),
    );
  }

  Future<void> _runAdminAction(String action) async {
    if (action == 'new') {
      await widget.onAddBook();
      if (mounted) setState(() {});
      return;
    }
    final selected = await _chooseBook(
      action == 'delete' ? 'کتابی را برای حذف انتخاب کن' : 'کتابی را برای ویرایش انتخاب کن',
      action == 'delete' ? Icons.delete_outline : Icons.edit_outlined,
    );
    if (selected == null) return;
    if (action == 'delete') {
      await widget.onDeleteBook(selected);
    } else {
      await widget.onEditBook(selected);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFFFF8E8),
      appBar: AppBar(
        title: const Text('پیشنهاد ویژه'),
        backgroundColor: const Color(0xFF5420C8),
        foregroundColor: Colors.white,
        actions: [
          if (widget.isAdmin)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              tooltip: 'مدیریت پیشنهاد ویژه',
              onSelected: (value) {
                _runAdminAction(value);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'new', child: Text('جدید')),
                PopupMenuItem(value: 'delete', child: Text('حذف')),
                PopupMenuItem(value: 'edit', child: Text('ویرایش')),
              ],
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFFFFD46E), Color(0xFFFFF0BE)]),
          ),
          child: const Column(children: [
            Icon(Icons.card_giftcard_rounded, size: 54, color: Color(0xFF5420C8)),
            SizedBox(height: 10),
            Text('پیشنهادهای رنگارنگ برای شما', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF351080))),
            SizedBox(height: 6),
            Text('کتاب‌های منتخب دنیای رنگی من را ببینید.', textAlign: TextAlign.center),
          ]),
        ),
        const SizedBox(height: 16),
        if (widget.books.isEmpty)
          const Center(child: Text('هنوز کتابی برای پیشنهاد وجود ندارد.'))
        else
          for (final book in widget.books)
            Card(
              child: ListTile(
                leading: const Icon(Icons.auto_stories_rounded, color: Color(0xFF5420C8)),
                title: Text(book.title),
                subtitle: Text(book.author.isEmpty ? '${book.chapters.length} فصل' : book.author),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => widget.onOpenBook(book),
              ),
            ),
      ]),
    ),
  );
}

class BookPage extends StatefulWidget {
  const BookPage({super.key, required this.book, required this.isAdmin, required this.onChanged});
  final Book book;
  final bool isAdmin;
  final Future<void> Function() onChanged;
  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  static const _freePages = 2;

  Future<void> _editChapter({Chapter? chapter}) async {
    final title = TextEditingController(text: chapter?.title ?? '');
    final body = TextEditingController(text: chapter?.body ?? '');
    final target = chapter ?? Chapter(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'فصل جدید',
    );
    if (chapter == null) {
      widget.book.chapters.add(target);
      await widget.onChanged();
    }
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => ChapterEditorPage(
        titleController: title,
        bodyController: body,
        book: widget.book,
        onSettingsChanged: widget.onChanged,
        onAutoSave: () async {
          target.title = title.text.trim().isEmpty ? 'فصل بدون عنوان' : title.text.trim();
          target.body = body.text;
          await widget.onChanged();
        },
      ),
    ));
    if (saved == true) {
      target.title = title.text.trim().isEmpty ? 'فصل بدون عنوان' : title.text.trim();
      target.body = body.text;
      await widget.onChanged();
    } else if (chapter == null) {
      widget.book.chapters.removeWhere((c) => c.id == target.id);
      await widget.onChanged();
    }
    if (mounted) setState(() {});
    title.dispose();
    body.dispose();
  }

  Future<void> _deleteChapter(Chapter chapter) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف فصل'),
        content: Text('فصل «${chapter.title}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.book.chapters.removeWhere((item) => item.id == chapter.id);
      await widget.onChanged();
      if (mounted) setState(() {});
    }
  }

  List<String> _pages() {
    // هر خطی که نویسنده با Enter تمام می‌کند یک خط حساب می‌شود.
    // پس از ۱۶ خط، ادامه متن به صفحه بعد منتقل می‌شود.
    const linesPerPage = 16;
    final result = <String>[];
    for (final chapter in widget.book.chapters) {
      final lines = chapter.body.split('\n');
      var offset = 0;
      var firstPage = true;

      if (chapter.body.isEmpty) {
        result.add('${chapter.title}\n\n');
        continue;
      }

      while (offset < lines.length) {
        final end = (offset + linesPerPage).clamp(0, lines.length).toInt();
        final pageLines = lines.sublist(offset, end);
        final heading = firstPage ? '${chapter.title}\n\n' : '';
        result.add('$heading${pageLines.join('\n')}');
        offset = end;
        firstPage = false;
      }
    }
    if (result.isEmpty) return ['هنوز متنی برای این کتاب نوشته نشده است.'];
    return result;
  }

  Future<void> _exportPdf() async {
    final encodedFont = await rootBundle.loadString('assets/fonts/Vazirmatn-Regular.ttf.base64');
    final fontBytes = base64Decode(encodedFont);
    final font = pw.Font.ttf(ByteData.sublistView(fontBytes));
    final pdf = pw.Document();

    final coverColor = switch (widget.book.coverStyle) {
      'black' => pdfLib.PdfColor(0.16, 0.14, 0.17),
      'green' => pdfLib.PdfColor(0.25, 0.46, 0.36),
      'floral' => pdfLib.PdfColor(0.72, 0.36, 0.52),
      _ => pdfLib.PdfColor(0.85, 0.56, 0.68),
    };
    final pdfBodySize = widget.book.fontStyle == 'round' ? 13.0 : 12.0;
    final pdfLineSpacing = widget.book.fontStyle == 'serif' ? 8.0 : 6.0;
    final pageColor = switch (widget.book.pageStyle) {
      'pink' => pdfLib.PdfColor(1.0, 0.94, 0.96),
      'green' => pdfLib.PdfColor(0.94, 0.97, 0.94),
      'floral' => pdfLib.PdfColor(1.0, 0.96, 0.97),
      'lavender' => pdfLib.PdfColor(0.95, 0.93, 1.0),
      'blue' => pdfLib.PdfColor(0.93, 0.96, 1.0),
      'mint' => pdfLib.PdfColor(0.91, 0.97, 0.95),
      'peach' => pdfLib.PdfColor(1.0, 0.94, 0.90),
      'gray' => pdfLib.PdfColor(0.95, 0.95, 0.96),
      _ => pdfLib.PdfColor(1.0, 0.99, 0.95),
    };

    // جلد مستقل کتاب
    pdf.addPage(pw.Page(
      pageFormat: pdfLib.PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(34),
      build: (_) => pw.Container(
        width: double.infinity,
        height: double.infinity,
        decoration: pw.BoxDecoration(
          color: coverColor,
          border: pw.Border.all(color: pdfLib.PdfColor(1, 1, 1, 0.65), width: 2),
        ),
        padding: const pw.EdgeInsets.all(28),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Container(
              width: 64,
              height: 64,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                border: pw.Border.all(color: pdfLib.PdfColor(1, 1, 1, 0.8), width: 2),
              ),
              child: pw.Center(
                child: pw.Text('کتاب', style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 15)),
              ),
            ),
            pw.SizedBox(height: 34),
            pw.Text(
              widget.book.title,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 27, fontWeight: pw.FontWeight.bold),
            ),
            if (widget.book.author.trim().isNotEmpty) ...[
              pw.SizedBox(height: 18),
              pw.Text(
                'نویسنده: ${widget.book.author}',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 15),
              ),
            ],
            if (widget.book.description.trim().isNotEmpty) ...[
              pw.SizedBox(height: 24),
              pw.Text(
                widget.book.description,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 12, lineSpacing: 4),
              ),
            ],
            pw.Spacer(),
            pw.Text('دنیای رنگی من', style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 12)),
          ],
        ),
      ),
    ));

    // صفحات داخلی با رنگ انتخاب‌شده و شماره صفحه
    pdf.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: pdfLib.PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(48, 54, 48, 54),
        theme: pw.ThemeData.withFont(base: font),
        buildBackground: (_) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Stack(children: [
            pw.Positioned.fill(child: pw.Container(color: pageColor)),
            pw.Positioned.fill(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(12),
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    color: pdfLib.PdfColors.white,
                    border: pw.Border.all(
                      color: widget.book.pageStyle == 'floral'
                          ? pdfLib.PdfColor(0.72, 0.36, 0.52)
                          : widget.book.pageStyle == 'pink'
                              ? pdfLib.PdfColor(0.85, 0.56, 0.68)
                              : widget.book.pageStyle == 'green'
                                  ? pdfLib.PdfColor(0.25, 0.46, 0.36)
                                  : pdfLib.PdfColor(0.72, 0.64, 0.48),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.center,
        margin: const pw.EdgeInsets.only(top: 12),
        child: pw.Text(
          '${context.pageNumber}',
          style: pw.TextStyle(font: font, fontSize: 9, color: pdfLib.PdfColors.grey700),
        ),
      ),
      build: (_) => [
        for (final chapter in widget.book.chapters) ...[
          pw.Header(
            level: 1,
            child: pw.Text(
              chapter.title,
              style: pw.TextStyle(font: font, fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          if (chapter.body.trim().isNotEmpty)
            pw.Paragraph(
              text: chapter.body,
              style: pw.TextStyle(font: font, fontSize: pdfBodySize, lineSpacing: pdfLineSpacing),
            ),
          pw.SizedBox(height: 14),
        ],
      ],
    ));

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: '${widget.book.title.replaceAll(RegExp(r'[^a-zA-Z0-9آ-ی_-]'), '-')}.pdf',
    );
  }

  void _paymentNotice(String item) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('درگاه پرداخت هنوز وصل نشده'),
      content: Text('برای فروش امن «${item}»، باید سرور و درگاه پرداخت متصل شود. قیمت ثبت شده است، اما در این نسخه پرداخت واقعی انجام نمی‌شود و دسترسی پولی باز نخواهد شد.'),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages();
    final allAccess = widget.isAdmin || widget.book.readPrice == 0;
    final pdfAccess = widget.isAdmin || widget.book.pdfPrice == 0;
    final shownCount = allAccess ? pages.length : (pages.length < _freePages ? pages.length : _freePages);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.book.title)),
        floatingActionButton: widget.isAdmin ? FloatingActionButton.extended(
          onPressed: () => _editChapter(), icon: const Icon(Icons.post_add), label: const Text('افزودن فصل'),
        ) : null,
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _coverColor(widget.book.coverStyle),
              image: widget.book.coverImageBase64 == null ? null : DecorationImage(
                image: MemoryImage(base64Decode(widget.book.coverImageBase64!)), fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.30), BlendMode.darken),
              ),
              borderRadius: BorderRadius.circular(18),
              border: widget.book.coverStyle == 'floral'
                  ? Border.all(color: Colors.white70, width: 2)
                  : null,
            ),
            child: Stack(children: [
              if (widget.book.coverStyle == 'floral') ...[
                const Positioned(top: 0, right: 0, child: Icon(Icons.local_florist, color: Colors.white70, size: 25)),
                const Positioned(bottom: 0, left: 0, child: Icon(Icons.local_florist, color: Colors.white70, size: 25)),
              ],
              Column(children: [
                const Icon(Icons.auto_stories, color: Colors.white, size: 34),
                const SizedBox(height: 10),
                Text(widget.book.title, textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold,
                    fontFamily: _bookFontFamily(widget.book.fontStyle))),
                if (widget.book.author.isNotEmpty)
                  Text(widget.book.author, style: const TextStyle(color: Colors.white70)),
                if (widget.book.description.isNotEmpty)
                  Text(widget.book.description, textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70)),
              ]),
            ]),
          ),
          if (widget.isAdmin) ...[
            const SizedBox(height: 12),
            const Text('فصل‌ها و نوشته‌ها', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (widget.book.chapters.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('هنوز فصلی اضافه نکرده‌ای. از دکمه افزودن فصل استفاده کن.'),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: widget.book.chapters.length,
                onReorder: (oldIndex, newIndex) async {
                  setState(() {
                    if (newIndex > oldIndex) newIndex -= 1;
                    final chapter = widget.book.chapters.removeAt(oldIndex);
                    widget.book.chapters.insert(newIndex, chapter);
                  });
                  await widget.onChanged();
                },
                itemBuilder: (context, index) {
                  final chapter = widget.book.chapters[index];
                  return Card(
                    key: ValueKey(chapter.id),
                    child: ListTile(
                      leading: ReorderableDragStartListener(
                        index: index,
                        child: const Icon(Icons.drag_handle, color: Colors.grey),
                      ),
                      title: Text(chapter.title),
                      subtitle: Text(
                        chapter.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'ویرایش فصل',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editChapter(chapter: chapter),
                          ),
                          IconButton(
                            tooltip: 'حذف فصل',
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () => _deleteChapter(chapter),
                          ),
                        ],
                      ),
                      onTap: () => _editChapter(chapter: chapter),
                    ),
                  );
                },
              ),
            const Divider(height: 28),
          ],
          const Text('مطالعه آنلاین', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (shownCount > 0)
            BookFlipReader(
              pages: pages.take(shownCount).toList(),
              book: widget.book,
            ),
          if (!allAccess && pages.length > _freePages) Card(
            color: const Color(0xFFF0E8F8),
            child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
              const Icon(Icons.lock, size: 32),
              const SizedBox(height: 8),
              const Text('ادامه کتاب قفل است', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('برای مطالعه کامل: ${widget.book.readPrice} تومان'),
              const SizedBox(height: 10),
              FilledButton(onPressed: () => _paymentNotice('مطالعه کامل کتاب'), child: const Text('خرید و مطالعه کامل')),
            ])),
          ),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('دریافت فایل کتاب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('قیمت PDF: ${widget.book.pdfPrice == 0 ? 'رایگان' : '${widget.book.pdfPrice} تومان'}'),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: pdfAccess ? _exportPdf : () => _paymentNotice('دانلود PDF کتاب'),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(pdfAccess ? 'ساخت و اشتراک‌گذاری PDF' : 'خرید فایل PDF'),
              ),
            ],
          ))),
        ]),
      ),
    );
  }
}


const List<String> _newPageBorderNames = [
  'رزهای صورتی', 'بابونه‌های بهاری', 'گل‌وبوته رنگی', 'قاب پاییزی', 'برگ‌های نارنجی',
  'شکوفه‌های سفید', 'گل‌های آبرنگی', 'باغ پروانه‌ها', 'قاب گل رز گوشه‌ای', 'گل‌های وحشی',
  'قاب طلایی سلطنتی', 'قاب نقره‌ای نگین‌دار', 'قاب کلاسیک برنزی', 'قاب آبی لاجوردی', 'قاب اسلیمی رنگی',
  'قاب رنگین‌کمانی', 'مدادرنگی‌های رنگی', 'پاشش رنگ شاد', 'بادکنک‌های جشن', 'ابرهای فانتزی',
  'کاغذ پوستی کهنه', 'کاغذ پاره قدیمی', 'کاغذ سوخته آتشین', 'طومار باستانی', 'چوب و برگ پاییزی',
  'قاب گل و چوب', 'قاب بهاری سبز', 'قاب یاسی و بنفش', 'قاب آبی دریایی', 'قاب فانتزی رنگارنگ',
];
const List<String> _pageBorderNames = [..._newPageBorderNames,
  'کلاسیک طلایی', 'دوخط ظریف', 'گل‌های گوشه', 'نقطه‌چین', 'موج آبی',
  'برگ‌های سبز', 'ستاره‌ای', 'هندسی', 'مرواریدی', 'سلطنتی',
  'قاب بنفش', 'رز صورتی', 'شاخه زیتون', 'آجرچین', 'خطوط موازی',
  'چهارگوش تزئینی', 'قاب مینیمال', 'قاب آسمانی', 'قاب مسی', 'قاب لاجوردی',
  'قاب پروانه', 'قاب شکوفه', 'قاب لوزی', 'قاب اسلیمی', 'قاب قدیمی',
  'قاب توری', 'قاب کتاب قدیمی', 'قاب گل‌وبوته', 'قاب مجلل',
  'ساده و بدون طرح',
];

String _pageBorderIdAt(int index) {
  if (index < 30) return 'b${(index + 32).toString().padLeft(2, '0')}';
  if (index == 59) return 'b31'; // طرح ساده
  return 'b${(index - 29).toString().padLeft(2, '0')}';
}

class PageBorderPainter extends CustomPainter {
  PageBorderPainter(this.style);
  final String style;

  @override
  void paint(Canvas canvas, Size size) {
    final parsed = int.tryParse(style.replaceAll('b', '')) ?? 1;
    final n = parsed - 1;
    if (n >= 31) { _paintNewPageBorder(canvas, size, n - 31); return; }
    if (n == 30) return; // صفحه کاملاً ساده، بدون قاب یا نقش

    final palette = <Color>[
      const Color(0xFFB08D57), const Color(0xFF8A6D9E), const Color(0xFFB85D83),
      const Color(0xFF668B72), const Color(0xFF5485A5), const Color(0xFF9A765A),
      const Color(0xFF9A8AC4), const Color(0xFFB58B56), const Color(0xFF779B9B),
      const Color(0xFF92704D),
    ];
    final base = palette[n % palette.length];
    final ink = Paint()..color = base.withOpacity(0.17)..style = PaintingStyle.stroke..strokeWidth = 1.15;
    final soft = Paint()..color = base.withOpacity(0.10)..style = PaintingStyle.fill;
    final strong = Paint()..color = base.withOpacity(0.24)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    final rect = Offset.zero & size;

    void flower(Offset c, double r) {
      for (int i = 0; i < 6; i++) {
        final a = i * 3.1415926535 / 3;
        canvas.drawCircle(Offset(c.dx + r * 0.62 * _cos(a), c.dy + r * 0.62 * _sin(a)), r * 0.43, soft);
      }
      canvas.drawCircle(c, r * 0.22, strong);
    }
    void leaf(Offset c, double w, double h, double angle) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final path = Path()..moveTo(0, -h)..quadraticBezierTo(w, -h * .35, 0, h)..quadraticBezierTo(-w, -h * .35, 0, -h);
      canvas.drawPath(path, soft);
      canvas.drawLine(Offset(0, -h), Offset(0, h), ink);
      canvas.restore();
    }
    void star(Offset c, double r) {
      final path = Path();
      for (int i=0;i<10;i++) {
        final a = -1.5708 + i * 3.1415926535 / 5;
        final rr = i.isEven ? r : r * .38;
        final p = Offset(c.dx + rr * _cos(a), c.dy + rr * _sin(a));
        if (i==0) path.moveTo(p.dx,p.dy); else path.lineTo(p.dx,p.dy);
      }
      path.close(); canvas.drawPath(path, ink);
    }

    // کاغذ سوخته: لبه‌های سوخته همراه با لکه‌های محو که تا داخل صفحه می‌آیند.
    if (n == 29) {
      final edge = Paint()..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0x664A291C), Color(0x22B77A45), Color(0x554A291C)],
      ).createShader(rect)..style = PaintingStyle.stroke..strokeWidth = 19;
      canvas.drawRect(rect.deflate(5), edge);
      final stain = Paint()..color = const Color(0x1873482C);
      for (final p in [Offset(18, size.height*.23), Offset(size.width-22,size.height*.68), Offset(size.width*.72,18), Offset(size.width*.2,size.height-22)]) {
        canvas.drawCircle(p, 18, stain);
      }
      return;
    }

    // هر شماره ترکیب و پخش نقش مستقل دارد؛ نقش‌ها عمداً وارد فضای متن می‌شوند.
    switch (n) {
      case 0: // کلاسیک طلایی
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(8), const Radius.circular(3)), ink);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(14), const Radius.circular(3)), strong);
        for (final p in [Offset(size.width*.18,size.height*.2),Offset(size.width*.82,size.height*.34),Offset(size.width*.22,size.height*.72),Offset(size.width*.76,size.height*.86)]) flower(p,12);
        break;
      case 1: // دوخط ظریف
        for (int i=0;i<5;i++) canvas.drawRect(rect.deflate(8.0+i*5), ink);
        break;
      case 2: // گل‌های گوشه و پراکنده
        for (final p in [Offset(18,20),Offset(size.width-20,55),Offset(size.width*.78,size.height*.42),Offset(25,size.height*.72),Offset(size.width-25,size.height-28)]) flower(p,15);
        break;
      case 3: // نقطه‌چین
        for (double y=12;y<size.height;y+=13) for(double x=12;x<size.width;x+=13) canvas.drawCircle(Offset(x,y),1.1,soft);
        break;
      case 4: // موج آبی
        for(int k=0;k<5;k++){ final path=Path(); for(double x=0;x<=size.width;x+=5){final y=size.height*(.18+k*.16)+12*_sin(x/24+k); if(x==0)path.moveTo(x,y);else path.lineTo(x,y);} canvas.drawPath(path,ink); }
        break;
      case 5: // برگ‌های سبز
        for(int i=0;i<14;i++){final x=(i*47.0+15)%size.width; final y=(i*83.0+25)%size.height; leaf(Offset(x,y),8,17,i.toDouble());}
        break;
      case 6: // ستاره‌ای
        for(int i=0;i<24;i++) star(Offset((i*37.0+17)%size.width,(i*71.0+21)%size.height),4+(i%3)*2.0);
        break;
      case 7: // هندسی
        for(int i=0;i<8;i++){final r=Rect.fromCenter(center:Offset((i*53.0+20)%size.width,(i*79.0+25)%size.height),width:22,height:22);canvas.save();canvas.translate(r.center.dx,r.center.dy);canvas.rotate(.78);canvas.drawRect(Rect.fromCenter(center:Offset.zero,width:18,height:18),ink);canvas.restore();}
        break;
      case 8: // مرواریدی
        for(double y=10;y<size.height;y+=18) for(double x=10;x<size.width;x+=18) canvas.drawCircle(Offset(x,y),3,ink);
        break;
      case 9: // سلطنتی
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(9),const Radius.circular(14)),strong);
        for(final p in [Offset(size.width*.5,24),Offset(size.width*.5,size.height-24),Offset(24,size.height*.5),Offset(size.width-24,size.height*.5)]) star(p,12);
        break;
      case 10: // قاب بنفش با لکه‌های آبرنگی
        for(int i=0;i<9;i++) canvas.drawCircle(Offset((i*61.0+18)%size.width,(i*97.0+30)%size.height),18,soft);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(8),const Radius.circular(22)),ink);
        break;
      case 11: // رز صورتی
        for(int i=0;i<10;i++) flower(Offset((i*43.0+18)%size.width,(i*67.0+24)%size.height),9+(i%2)*3.0);
        break;
      case 12: // شاخه زیتون
        for(int side=0;side<2;side++){final x=side==0?18.0:size.width-18;for(int i=0;i<9;i++)leaf(Offset(x+(side==0?1:-1)*i*2.0,25+i*45.0),7,15,(side==0?-.65:.65));}
        break;
      case 13: // آجرچین
        for(int row=0;row<size.height/24;row++){final shift=row.isEven?0.0:18.0;for(double x=-20+shift;x<size.width;x+=36)canvas.drawRect(Rect.fromLTWH(x,row*24.0,36,24),ink);}
        break;
      case 14: // خطوط موازی
        for(int i=0;i<12;i++){canvas.drawLine(Offset(i*9.0,0),Offset(i*9.0+size.height*.25,size.height),ink);canvas.drawLine(Offset(size.width-i*9.0,0),Offset(size.width-i*9.0-size.height*.25,size.height),ink);}
        break;
      case 15: // چهارگوش تزئینی
        for(int i=0;i<12;i++){final x=(i*41.0+12)%size.width;final y=(i*73.0+20)%size.height;canvas.drawRect(Rect.fromCenter(center:Offset(x,y),width:17,height:17),ink);}
        break;
      case 16: // مینیمال
        canvas.drawLine(Offset(12,12),Offset(size.width-12,12),strong);
        canvas.drawLine(Offset(12,size.height-12),Offset(size.width-12,size.height-12),strong);
        canvas.drawCircle(Offset(size.width*.5,size.height*.5),34,ink);
        break;
      case 17: // آسمانی
        for(int i=0;i<18;i++){final p=Offset((i*53.0+13)%size.width,(i*89.0+17)%size.height);star(p,5);canvas.drawCircle(p.translate(8,5),1.5,soft);}
        break;
      case 18: // مسی
        for(int i=0;i<7;i++){final p=Offset((i*57.0+22)%size.width,(i*91.0+28)%size.height);canvas.drawCircle(p,12,ink);canvas.drawCircle(p,6,strong);}
        break;
      case 19: // لاجوردی
        for(int i=0;i<10;i++){final y=i*size.height/10;canvas.drawLine(Offset(0,y),Offset(size.width,y+22),ink);}
        break;
      case 20: // پروانه
        for(int i=0;i<9;i++){final p=Offset((i*47.0+24)%size.width,(i*79.0+33)%size.height);canvas.drawOval(Rect.fromCenter(center:p.translate(-5,0),width:11,height:17),soft);canvas.drawOval(Rect.fromCenter(center:p.translate(5,0),width:11,height:17),soft);canvas.drawLine(p.translate(0,-8),p.translate(0,8),strong);}
        break;
      case 21: // شکوفه
        for(int i=0;i<13;i++) flower(Offset((i*59.0+15)%size.width,(i*43.0+20)%size.height),7);
        break;
      case 22: // لوزی
        for(int i=0;i<12;i++){final p=Offset((i*41.0+15)%size.width,(i*73.0+19)%size.height);final path=Path()..moveTo(p.dx,p.dy-10)..lineTo(p.dx+7,p.dy)..lineTo(p.dx,p.dy+10)..lineTo(p.dx-7,p.dy)..close();canvas.drawPath(path,ink);}
        break;
      case 23: // اسلیمی
        for(int i=0;i<6;i++){final p=Path()..moveTo(0,i*size.height/5)..cubicTo(size.width*.35,i*size.height/5-45,size.width*.55,i*size.height/5+55,size.width,i*size.height/5);canvas.drawPath(p,ink);}
        break;
      case 24: // قدیمی
        canvas.drawRect(rect.deflate(9),strong);
        for(int i=0;i<8;i++){final x=12+i*size.width/8;canvas.drawLine(Offset(x,10),Offset(x,size.height-10),ink);}
        break;
      case 25: // توری
        for(double y=-size.width;y<size.height;y+=15){canvas.drawLine(Offset(0,y),Offset(size.width,y+size.width),ink);canvas.drawLine(Offset(0,y+size.width),Offset(size.width,y),ink);}
        break;
      case 26: // کتاب قدیمی
        canvas.drawRect(rect.deflate(7),strong);canvas.drawLine(Offset(18,0),Offset(18,size.height),ink);canvas.drawLine(Offset(size.width-18,0),Offset(size.width-18,size.height),ink);
        for(int i=0;i<7;i++) canvas.drawLine(Offset(25,35+i*size.height/8),Offset(size.width-25,35+i*size.height/8),ink);
        break;
      case 27: // گل‌وبوته
        for(int i=0;i<16;i++){final p=Offset((i*31.0+12)%size.width,(i*57.0+18)%size.height);flower(p,6);leaf(p.translate(10,9),4,9,.7);}
        break;
      case 28: // مجلل
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(7),const Radius.circular(5)),strong);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(13),const Radius.circular(5)),ink);
        for(int i=0;i<4;i++){final x=i.isEven?18.0:size.width-18;final y=i<2?18.0:size.height-18;star(Offset(x,y),10);}
        for(int i=0;i<8;i++) flower(Offset((i*53.0+20)%size.width,(i*89.0+25)%size.height),7);
        break;
    }
  }


  void _paintNewPageBorder(Canvas canvas, Size size, int index) {
    final rect = Offset.zero & size;
    const palette = <Color>[
      Color(0xFFE84A75), Color(0xFFFFB52E), Color(0xFF39A96B), Color(0xFF4B91D1),
      Color(0xFF9B62C8), Color(0xFFFF7043), Color(0xFF26A69A), Color(0xFFEC407A),
      Color(0xFF8D6E63), Color(0xFFFFCA28), Color(0xFF5C6BC0), Color(0xFFAB47BC),
    ];
    final accent = palette[index % palette.length];
    Paint fill(Color c, [double opacity = 1]) => Paint()..color = c.withOpacity(opacity);
    Paint stroke(Color c, double width, [double opacity = 1]) =>
        Paint()..color = c.withOpacity(opacity)..style = PaintingStyle.stroke..strokeWidth = width;
    void frame(Color c, {double inset = 9, double width = 2, double radius = 8}) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(inset), Radius.circular(radius)), stroke(c, width));
    }
    void petalFlower(Offset p, double r, Color c) {
      for (int k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        canvas.drawOval(Rect.fromCenter(
          center: p + Offset(math.cos(a), math.sin(a)) * r * .62,
          width: r * .65, height: r * .42), fill(c, .78));
      }
      canvas.drawCircle(p, r * .22, fill(const Color(0xFFFFD65A)));
    }
    void leaf(Offset p, double r, Color c, double angle) {
      canvas.save(); canvas.translate(p.dx, p.dy); canvas.rotate(angle);
      final path = Path()..moveTo(0, -r)
        ..quadraticBezierTo(r, -r * .25, 0, r)
        ..quadraticBezierTo(-r, -r * .25, 0, -r);
      canvas.drawPath(path, fill(c, .45));
      canvas.drawLine(Offset(0, -r), Offset(0, r), stroke(const Color(0xFF477447), .8, .55));
      canvas.restore();
    }
    void star(Offset p, double r, Color c) {
      final path = Path();
      for (int k = 0; k < 10; k++) {
        final a = -math.pi / 2 + k * math.pi / 5;
        final rr = k.isEven ? r : r * .42;
        final q = p + Offset(math.cos(a), math.sin(a)) * rr;
        if (k == 0) path.moveTo(q.dx, q.dy); else path.lineTo(q.dx, q.dy);
      }
      path.close(); canvas.drawPath(path, fill(c, .65));
    }
    void dotRow(bool horizontal, double at, Color c) {
      final extent = horizontal ? size.width : size.height;
      for (double v = 12; v < extent; v += 13) {
        final p = horizontal ? Offset(v, at) : Offset(at, v);
        canvas.drawCircle(p, 1.8, fill(c, .65));
      }
    }
    void cornerFlowers(Color c) {
      for (final p in [const Offset(18,18), Offset(size.width-18,18),
        Offset(18,size.height-18), Offset(size.width-18,size.height-18)]) {
        petalFlower(p, 11, c);
      }
    }

    // هر شماره یک نقاشی مستقل دارد؛ بافت‌ها کم‌رنگ‌اند تا زیر نوشته دیده شوند.
    switch (index) {
      case 0: // رزهای صورتی
        frame(const Color(0xFFB84C72), width: 2.5, radius: 15);
        for (int i=0;i<18;i++) {
          final p=Offset(i.isEven?15.0:size.width-15.0, 20+i*size.height/18);
          petalFlower(p, 9, const Color(0xFFE95D88));
          leaf(p.translate(i.isEven?8.0:-8.0, 9), 8, const Color(0xFF5D9B58), .7);
        }
        break;
      case 1: // بابونه‌های بهاری
        frame(const Color(0xFF7DA66A), width: 1.8, radius: 5);
        for (int i=0;i<22;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0, i*size.height/21);
          petalFlower(p, 8, const Color(0xFFFFFEF5));
        }
        break;
      case 2: // گل‌وبوته آبرنگی
        for (int i=0;i<34;i++) {
          final p=Offset((i*47.0+12)%size.width,(i*73.0+18)%size.height);
          canvas.drawCircle(p, 13+(i%3)*4.0, fill(palette[i%palette.length], .10));
          if (i%3==0) petalFlower(p, 7, palette[i%palette.length]);
        }
        frame(const Color(0xFFB85D83), width: 1.4, radius: 12);
        break;
      case 3: // قاب پاییزی
        frame(const Color(0xFF9B5B2C), width: 5, radius: 3);
        for (int i=0;i<28;i++) {
          final p=Offset(i.isEven?15.0:size.width-15.0, i*size.height/27);
          leaf(p, 10, palette[(i%3)+1], i.isEven?-.7:.7);
        }
        break;
      case 4: // برگ‌های نارنجی
        for (int i=0;i<42;i++) {
          final p=Offset((i*37.0+10)%size.width,(i*61.0+13)%size.height);
          leaf(p, 11, i.isEven?const Color(0xFFE98B32):const Color(0xFFB94E2B), i*.4);
        }
        frame(const Color(0xFFB96B25), width: 2, radius: 2);
        break;
      case 5: // شکوفه‌های سفید
        frame(const Color(0xFF8BAA87), width: 2);
        for (int i=0;i<20;i++) {
          final p=Offset(i.isEven?16.0:size.width-16.0, i*size.height/19);
          petalFlower(p, 10, const Color(0xFFFFFDF5));
          canvas.drawCircle(p, 2, fill(const Color(0xFFFFD45B)));
        }
        break;
      case 6: // گل‌های آبرنگی
        for (int i=0;i<30;i++) {
          final p=Offset((i*53.0+15)%size.width,(i*79.0+16)%size.height);
          canvas.drawCircle(p, 17, fill(palette[i%palette.length], .12));
          canvas.drawCircle(p.translate(3,-2), 10, fill(palette[(i+3)%palette.length], .15));
        }
        frame(const Color(0xFF9B62C8), width: 2, radius: 18);
        break;
      case 7: // باغ پروانه‌ها
        frame(const Color(0xFF4B91D1), width: 2);
        for (int i=0;i<24;i++) {
          final p=Offset((i*41.0+14)%size.width,(i*67.0+20)%size.height);
          canvas.drawOval(Rect.fromCenter(center:p.translate(-5,-3),width:12,height:18),fill(palette[i%palette.length],.7));
          canvas.drawOval(Rect.fromCenter(center:p.translate(5,-3),width:12,height:18),fill(palette[(i+4)%palette.length],.7));
          canvas.drawLine(p.translate(0,-10),p.translate(0,10),stroke(const Color(0xFF51424A),1));
        }
        break;
      case 8: // قاب گل رز گوشه‌ای
        frame(const Color(0xFFB84C72), width: 3, radius: 13);
        cornerFlowers(const Color(0xFFE95D88));
        break;
      case 9: // گل‌های وحشی
        for (int i=0;i<32;i++) {
          final p=Offset(i.isEven?13.0:size.width-13.0, i*size.height/31);
          petalFlower(p, 7+(i%3)*2.0, palette[i%palette.length]);
          leaf(p.translate(i.isEven?8.0:-8.0,12),7,const Color(0xFF5B9B58),i.isEven?-.5:.5);
        }
        break;
      case 10: // قاب طلایی سلطنتی
        frame(const Color(0xFFD4A52C), width: 5, radius: 3);
        frame(const Color(0xFF8F6821), inset: 16, width: 1.5, radius: 2);
        cornerFlowers(const Color(0xFFFFD76A));
        break;
      case 11: // قاب نقره‌ای نگین‌دار
        frame(const Color(0xFF9AA8B8), width: 4, radius: 10);
        for (double y=15;y<size.height;y+=18) {
          canvas.drawCircle(Offset(13,y),3,fill(const Color(0xFFDCE5F0)));
          canvas.drawCircle(Offset(size.width-13,y),3,fill(const Color(0xFFDCE5F0)));
        }
        break;
      case 12: // قاب کلاسیک برنزی
        frame(const Color(0xFFB66A3C), width: 8, radius: 4);
        frame(const Color(0xFFFFD0A0), inset: 15, width: 2, radius: 2);
        break;
      case 13: // قاب آبی لاجوردی
        frame(const Color(0xFF244C83), width: 8, radius: 8);
        frame(const Color(0xFF56C3D7), inset: 15, width: 2);
        for (int i=0;i<18;i++) star(Offset((i*43.0+10)%size.width,(i*67.0+8)%size.height),5,palette[i%palette.length]);
        break;
      case 14: // قاب اسلیمی رنگی
        for (int i=0;i<12;i++) {
          final y=i*size.height/11;
          final p=Path()..moveTo(0,y)..cubicTo(size.width*.28,y-32,size.width*.68,y+32,size.width,y);
          canvas.drawPath(p,stroke(palette[i%palette.length],2.2,.65));
        }
        break;
      case 15: // قاب رنگین‌کمانی
        for (int i=0;i<9;i++) {
          canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(5+i*3.0),const Radius.circular(15)),
            stroke(palette[i%palette.length],2.4,.75));
        }
        break;
      case 16: // مدادرنگی‌های رنگی
        for (int i=0;i<18;i++) {
          final x=i*size.width/18;
          canvas.drawRect(Rect.fromLTWH(x,0,size.width/18+1,13),fill(palette[i%palette.length],.75));
          canvas.drawRect(Rect.fromLTWH(x,size.height-13,size.width/18+1,13),fill(palette[(i+5)%palette.length],.75));
        }
        break;
      case 17: // پاشش رنگ شاد
        for (int i=0;i<58;i++) {
          final p=Offset((i*47.0+13)%size.width,(i*83.0+9)%size.height);
          canvas.drawCircle(p,2+(i%5)*2.0,fill(palette[i%palette.length],.28));
          if(i%4==0) canvas.drawCircle(p,7,stroke(palette[(i+2)%palette.length],1,.45));
        }
        frame(accent,width:1.5,radius:12);
        break;
      case 18: // بادکنک‌های جشن
        for (int i=0;i<20;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/19);
          canvas.drawOval(Rect.fromCenter(center:p,width:14,height:19),fill(palette[i%palette.length],.65));
          canvas.drawLine(p.translate(0,9),p.translate(i.isEven?5.0:-5.0,25),stroke(const Color(0xFF777777),.8,.6));
        }
        break;
      case 19: // ابرهای فانتزی
        for (int i=0;i<16;i++) {
          final p=Offset(i.isEven?17.0:size.width-17.0,i*size.height/15);
          final cloud=Path()..addOval(Rect.fromCenter(center:p,width:22,height:13))
            ..addOval(Rect.fromCenter(center:p.translate(-7,-3),width:13,height:13))
            ..addOval(Rect.fromCenter(center:p.translate(6,-4),width:14,height:14));
          canvas.drawPath(cloud,fill(const Color(0xFFEAF7FF),.95));
          canvas.drawPath(cloud,stroke(const Color(0xFF7CB9DF),1,.8));
        }
        break;
      case 20: // کاغذ پوستی کهنه
        canvas.drawRect(rect,fill(const Color(0xFFB47A3D),.10));
        for (int i=0;i<24;i++) {
          final p=Offset((i*67.0+10)%size.width,(i*91.0+15)%size.height);
          canvas.drawCircle(p,8+(i%3)*5.0,fill(const Color(0xFF8D572D),.08));
        }
        frame(const Color(0xFF9A5D2F),width:3,radius:2);
        break;
      case 21: // کاغذ پاره قدیمی
        final torn=Path()..moveTo(8,8);
        for(double x=8;x<size.width-8;x+=8) torn.lineTo(x,8+((x/8).round().isEven?0:4));
        for(double y=8;y<size.height-8;y+=8) torn.lineTo(size.width-8+((y/8).round().isEven?0:-4),y);
        for(double x=size.width-8;x>8;x-=8) torn.lineTo(x,size.height-8+((x/8).round().isEven?0:-4));
        for(double y=size.height-8;y>8;y-=8) torn.lineTo(8+((y/8).round().isEven?0:4),y);
        torn.close(); canvas.drawPath(torn,stroke(const Color(0xFF98602F),2));
        canvas.drawRect(rect.deflate(13),fill(const Color(0xFFD6B47A),.07));
        break;
      case 22: // کاغذ سوخته آتشین
        canvas.drawRect(rect,fill(const Color(0xFF5A2B19),.17));
        for(int i=0;i<20;i++) {
          final x=i*size.width/20;
          final flame=Path()..moveTo(x,0)..quadraticBezierTo(x-12,18,x+3,31)..quadraticBezierTo(x+18,18,x+10,0)..close();
          canvas.drawPath(flame,fill(i.isEven?const Color(0xFFFF6D00):const Color(0xFFFFC107),.55));
          final y=i*size.height/20;
          final side=Path()..moveTo(0,y)..quadraticBezierTo(20,y-12,27,y+4)..quadraticBezierTo(18,y+18,0,y+11)..close();
          canvas.drawPath(side,fill(const Color(0xFFFF8F00),.48));
        }
        frame(const Color(0xFF6B351D),width:10,radius:3);
        for(final p in [Offset(23,size.height*.22),Offset(size.width-25,size.height*.61),Offset(size.width*.65,24)]) {
          canvas.drawCircle(p,17,fill(const Color(0xFF6B351D),.12));
        }
        break;
      case 23: // طومار باستانی
        frame(const Color(0xFF98602F),width:7,radius:2);
        canvas.drawLine(const Offset(15,8),Offset(15,size.height-8),stroke(const Color(0xFFD9B77C),5));
        canvas.drawLine(Offset(size.width-15,8),Offset(size.width-15,size.height-8),stroke(const Color(0xFFD9B77C),5));
        break;
      case 24: // چوب و برگ پاییزی
        for(int i=0;i<24;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/23);
          leaf(p,12,palette[(i%4)+1],i.isEven?-.8:.8);
        }
        for(double y=8;y<size.height;y+=22) canvas.drawLine(Offset(4,y),Offset(size.width-4,y),stroke(const Color(0xFF9B6B42),.7,.25));
        break;
      case 25: // قاب گل و چوب
        frame(const Color(0xFF95633D),width:8,radius:4);
        frame(const Color(0xFFD5B58A),inset:15,width:2,radius:2);
        for(final p in [Offset(20,20),Offset(size.width-20,20),Offset(20,size.height-20),Offset(size.width-20,size.height-20)]) petalFlower(p,9,const Color(0xFFE9A0A8));
        break;
      case 26: // قاب بهاری سبز
        frame(const Color(0xFF4D9B58),width:2.5,radius:16);
        for(int i=0;i<24;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/23);
          leaf(p,10,const Color(0xFF70AE65),i.isEven?-.6:.6);
        }
        break;
      case 27: // قاب یاسی و بنفش
        frame(const Color(0xFF9866B5),width:3,radius:18);
        for(int i=0;i<26;i++) petalFlower(Offset(i.isEven?13.0:size.width-13.0,i*size.height/25),7,const Color(0xFFB58AD5));
        break;
      case 28: // قاب آبی دریایی
        for(int i=0;i<8;i++) {
          final path=Path();
          for(double x=0;x<=size.width;x+=5) {
            final y=(i.isEven?12.0:size.height-12.0)+8*math.sin(x/22+i);
            if(x==0) path.moveTo(x,y); else path.lineTo(x,y);
          }
          canvas.drawPath(path,stroke(const Color(0xFF3B9FB7),2.2,.65));
        }
        for(int i=0;i<20;i++) canvas.drawCircle(Offset((i*41.0+12)%size.width,(i*73.0+8)%size.height),3,fill(const Color(0xFF63C9DF),.65));
        break;
      case 29: // قاب فانتزی رنگارنگ
        for(int i=0;i<12;i++) {
          final r=Rect.fromCenter(center:Offset((i*43.0+15)%size.width,(i*67.0+20)%size.height),width:20,height:20);
          canvas.save();canvas.translate(r.center.dx,r.center.dy);canvas.rotate(i*.4);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:Offset.zero,width:17,height:17),const Radius.circular(4)),stroke(palette[i%palette.length],2,.7));
          canvas.restore();
        }
        frame(accent,width:2,radius:10);
        break;
    }
  }
  double _sin(double x) => math.sin(x);
  double _cos(double x) => math.cos(x);

  @override
  bool shouldRepaint(covariant PageBorderPainter oldDelegate) => oldDelegate.style != style;
}


class BookFlipReader extends StatefulWidget {
  const BookFlipReader({super.key, required this.pages, required this.book});
  final List<String> pages;
  final Book book;

  @override
  State<BookFlipReader> createState() => _BookFlipReaderState();
}

class _BookFlipReaderState extends State<BookFlipReader> {
  late final PageController _controller;
  int _currentPage = 0;
  late String _readerFontStyle;
  double _readerFontSize = 16;

  String get _settingsKey => 'reader_settings_${widget.book.id}';

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _readerFontStyle = widget.book.fontStyle;
    _loadReaderSettings();
  }

  Future<void> _loadReaderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _readerFontStyle = prefs.getString('${_settingsKey}_font') ?? widget.book.fontStyle;
      _readerFontSize = (prefs.getDouble('${_settingsKey}_size') ?? 16).clamp(12, 30);
    });
  }

  Future<void> _saveReaderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_settingsKey}_font', _readerFontStyle);
    await prefs.setDouble('${_settingsKey}_size', _readerFontSize);
  }

  Future<void> _openReaderSettings() async {
    var selectedFont = _readerFontStyle;
    var selectedSize = _readerFontSize;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Row(children: [
            Icon(Icons.tune, color: Color(0xFF7656A5)),
            SizedBox(width: 8),
            Text('تنظیمات مطالعه'),
          ]),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('نوع فونت', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedFont,
                  isExpanded: true,
                  decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  items: const [
                    DropdownMenuItem(value: 'vazir', child: Text('معمولی')),
                    DropdownMenuItem(value: 'serif', child: Text('سریف')),
                    DropdownMenuItem(value: 'round', child: Text('گرد')),
                  ],
                  onChanged: (value) {
                    if (value != null) updateDialog(() => selectedFont = value);
                  },
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('اندازه نوشته', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('${selectedSize.round()}'),
                  ],
                ),
                Slider(
                  min: 12,
                  max: 30,
                  divisions: 18,
                  value: selectedSize,
                  label: selectedSize.round().toString(),
                  onChanged: (value) => updateDialog(() => selectedSize = value),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFFFFCF2), border: Border.all(color: const Color(0xFFE4D9C8)), borderRadius: BorderRadius.circular(8)),
                  child: Text('نمونه متن کتاب برای نمایش فونت و اندازه نوشته',
                    textAlign: TextAlign.justify,
                    style: TextStyle(fontSize: selectedSize, height: 1.8, fontFamily: _bookFontFamily(selectedFont))),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(
              onPressed: () {
                setState(() {
                  _readerFontStyle = selectedFont;
                  _readerFontSize = selectedSize;
                });
                _saveReaderSettings();
                Navigator.pop(dialogContext);
              },
              child: const Text('ذخیره تنظیمات'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.book.pageStyle == 'floral'
        ? const Color(0xFFB85D83)
        : _coverColor(widget.book.coverStyle).withOpacity(0.55);
    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Text('مطالعه کتاب', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
            IconButton(
              tooltip: 'تنظیمات فونت و اندازه نوشته',
              onPressed: _openReaderSettings,
              icon: const Icon(Icons.settings, color: Color(0xFF7656A5)),
            ),
            Text('${_currentPage + 1} از ${widget.pages.length}',
              style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 510,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.pages.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              child: Container(
                decoration: BoxDecoration(
                  color: _pageColor(widget.book.pageStyle),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 7, offset: const Offset(0, 3))],
                ),
                padding: const EdgeInsets.all(8),
                child: Container(
                  decoration: const BoxDecoration(color: Colors.white),
                  child: CustomPaint(
                    painter: PageBorderPainter(widget.book.pageBorderStyle),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(19, 20, 19, 13),
                      child: Column(
                    children: [
                      if (widget.book.pageStyle == 'floral')
                        const Align(alignment: Alignment.topLeft, child: Icon(Icons.local_florist, color: Color(0xFFB85D83), size: 19)),
                      Expanded(
                        child: SingleChildScrollView(
                          child: SelectableText(
                            widget.pages[index],
                            textAlign: TextAlign.justify,
                            style: TextStyle(
                              color: const Color(0xFF28242A),
                              fontSize: _readerFontSize,
                              height: 2,
                              fontFamily: _bookFontFamily(_readerFontStyle),
                              fontWeight: _readerFontStyle == 'round' ? FontWeight.w500 : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Divider(color: borderColor.withOpacity(0.55), height: 1),
                      const SizedBox(height: 7),
                      Text('${index + 1}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                    ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'صفحه قبل',
              onPressed: _currentPage > 0 ? () => _controller.previousPage(duration: const Duration(milliseconds: 280), curve: Curves.easeInOut) : null,
              icon: const Icon(Icons.chevron_right, size: 30),
            ),
            Expanded(
              child: Slider(
                value: _currentPage.toDouble(),
                min: 0,
                max: (widget.pages.length - 1).clamp(0, 100000).toDouble(),
                onChanged: (value) => _controller.jumpToPage(value.round()),
              ),
            ),
            IconButton(
              tooltip: 'صفحه بعد',
              onPressed: _currentPage < widget.pages.length - 1 ? () => _controller.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeInOut) : null,
              icon: const Icon(Icons.chevron_left, size: 30),
            ),
          ],
        ),
        const Text('برای ورق زدن، صفحه را به چپ یا راست بکش.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      ],
    );
  }
}

class ChapterEditorPage extends StatefulWidget {
  const ChapterEditorPage({
    super.key,
    required this.titleController,
    required this.bodyController,
    required this.book,
    required this.onSettingsChanged,
    required this.onAutoSave,
  });
  final TextEditingController titleController;
  final TextEditingController bodyController;
  final Book book;
  final Future<void> Function() onSettingsChanged;
  final Future<void> Function() onAutoSave;

  @override
  State<ChapterEditorPage> createState() => _ChapterEditorPageState();
}

class _ChapterEditorPageState extends State<ChapterEditorPage> {
  Timer? _saveTimer;
  bool _saving = false;
  bool _dirty = false;

  Future<void> _saveEditorSettings() async {
    await widget.onSettingsChanged();
    if (mounted) setState(() {});
  }

  Future<void> _chooseBorder() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب کادر صفحه'),
        content: SizedBox(
          width: 380,
          height: 480,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemCount: _pageBorderNames.length,
            itemBuilder: (context, index) {
              final id = _pageBorderIdAt(index);
              final selected = widget.book.pageBorderStyle == id;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  widget.book.pageBorderStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFEDE5F7) : Colors.white,
                    border: Border.all(color: selected ? const Color(0xFF7656A5) : Colors.black12, width: selected ? 2 : 1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    Expanded(child: Container(
                      color: const Color(0xFFFFFCF2),
                      child: CustomPaint(
                        painter: PageBorderPainter(id),
                        child: const Center(child: Text('نمونه', style: TextStyle(fontSize: 9, color: Colors.black87))),
                      ),
                    )),
                    const SizedBox(height: 4),
                    Text('${index + 1}. ${_pageBorderNames[index]}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10)),
                    if (selected) const Icon(Icons.check_circle, size: 15, color: Color(0xFF7656A5)),
                  ]),
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  Future<void> _chooseFont() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب فونت نوشته'),
        content: SizedBox(
          width: 380,
          height: 470,
          child: ListView.separated(
            itemCount: _editorFontOptions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final option = _editorFontOptions[index];
              final id = option['id']!;
              final selected = widget.book.fontStyle == id;
              return ListTile(
                selected: selected,
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text(option['name']!),
                subtitle: Text('متن نمونه فارسی: دنیای رنگی من',
                  style: TextStyle(fontFamily: _bookFontFamily(id), fontSize: 16)),
                trailing: selected ? const Icon(Icons.check_circle, color: Color(0xFF7656A5)) : null,
                onTap: () async {
                  widget.book.fontStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  Future<void> _choosePageStyle() async {
    const styles = [
      {'id': 'cream', 'name': 'کرم کاغذی'},
      {'id': 'pink', 'name': 'صورتی روشن'},
      {'id': 'green', 'name': 'سبز روشن'},
      {'id': 'floral', 'name': 'گل‌دار'},
      {'id': 'lavender', 'name': 'یاسی'},
      {'id': 'blue', 'name': 'آبی آسمانی'},
      {'id': 'mint', 'name': 'نعنایی'},
      {'id': 'peach', 'name': 'هلویی'},
      {'id': 'gray', 'name': 'طوسی روشن'},
    ];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('طرح و رنگ صفحه داخلی'),
        content: SizedBox(
          width: 380,
          height: 380,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemCount: styles.length,
            itemBuilder: (context, index) {
              final style = styles[index];
              final id = style['id']!;
              final selected = widget.book.pageStyle == id;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  widget.book.pageStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFEDE5F7) : Colors.white,
                    border: Border.all(color: selected ? const Color(0xFF7656A5) : Colors.black12, width: selected ? 2 : 1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    Expanded(child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(color: _pageColor(id), border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(5)),
                      child: const Center(child: Text('نمونه متن', style: TextStyle(fontSize: 10, color: Colors.black87))),
                    )),
                    const SizedBox(height: 6),
                    Text(style['name']!, style: const TextStyle(fontSize: 11)),
                    if (selected) const Icon(Icons.check_circle, size: 15, color: Color(0xFF7656A5)),
                  ]),
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  void _scheduleSave() {
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), _saveNow);
  }

  Future<void> _saveNow() async {
    _saveTimer?.cancel();
    if (!_dirty || _saving) return;
    _saving = true;
    try {
      await widget.onAutoSave();
      _dirty = false;
      if (mounted) setState(() {});
    } finally {
      _saving = false;
    }
  }

  Future<void> _finish() async {
    await _saveNow();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('نوشتن و ویرایش فصل'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(child: Text(_saving ? 'در حال ذخیره...' : (_dirty ? 'ذخیره‌نشده' : 'ذخیره شد'),
              style: const TextStyle(fontSize: 12))),
          ),
          TextButton(onPressed: _finish, child: const Text('پایان')),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 22, 18, 14),
                child: Text('تنظیمات صفحه کتاب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.crop_square),
                title: const Text('کادر صفحه'),
                onTap: () { Navigator.pop(context); _chooseBorder(); },
              ),
              ListTile(
                leading: const Icon(Icons.text_fields),
                title: const Text('انتخاب فونت (۱۰ مدل)'),
                onTap: () { Navigator.pop(context); _chooseFont(); },
              ),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('طرح و رنگ صفحه'),
                onTap: () { Navigator.pop(context); _choosePageStyle(); },
              ),
            ],
          ),
        ),
      ),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        TextField(
          controller: widget.titleController,
          style: TextStyle(fontFamily: _bookFontFamily(widget.book.fontStyle)),
          onChanged: (_) => _scheduleSave(),
          decoration: const InputDecoration(labelText: 'عنوان فصل', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        Expanded(child: Container(
          decoration: BoxDecoration(
            color: _pageColor(widget.book.pageStyle),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 5, offset: const Offset(0, 2))],
          ),
          child: CustomPaint(
            painter: PageBorderPainter(widget.book.pageBorderStyle),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: widget.bodyController,
                style: TextStyle(fontFamily: _bookFontFamily(widget.book.fontStyle), fontSize: 16, height: 1.9, color: const Color(0xFF28242A)),
                onChanged: (_) => _scheduleSave(),
                expands: true, minLines: null, maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  hintText: 'متن فصل را اینجا بنویس...',
                  border: InputBorder.none,
                  alignLabelWithHint: true,
                ),
              ),
            ),
          ),
        )),
        const SizedBox(height: 8),
        const Text('نوشته‌ها به‌صورت خودکار روی همین گوشی ذخیره می‌شوند.',
          style: TextStyle(color: Colors.black54, fontSize: 12)),
      ])),
    ),
  );
}
), ''),
            body: body,
          ));
          if (chapters.fold<int>(0, (sum, chapter) => sum + chapter.body.length) > 1500000) {
            throw Exception('حجم متن کتاب برای ذخیره در برنامه بیش از حد زیاد است.');
          }
        }
        if (chapters.isEmpty) throw Exception('متن قابل‌خواندن در EPUB پیدا نشد.');
      } else {
        throw Exception('فقط فایل‌های PDF، EPUB و TXT پشتیبانی می‌شوند.');
      }

      if (chapters.fold<int>(0, (sum, chapter) => sum + chapter.body.length) > 1500000) {
        throw Exception('حجم متن کتاب برای ذخیره در برنامه بیش از حد زیاد است.');
      }
      final titleController = TextEditingController(text: importedTitle);
      final authorController = TextEditingController(text: importedAuthor);
      final descriptionController = TextEditingController(text: 'واردشده از فایل \${extension.toUpperCase()}');
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('مشخصات کتاب واردشده'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('متن کتاب و \${chapters.length} بخش خوانده شد.'),
            TextField(controller: titleController, decoration: const InputDecoration(labelText: 'عنوان کتاب')),
            TextField(controller: authorController, decoration: const InputDecoration(labelText: 'نویسنده')),
            TextField(controller: descriptionController, maxLines: 2, decoration: const InputDecoration(labelText: 'توضیحات')),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('ادامه')),
          ],
        ),
      );
      if (accepted != true || titleController.text.trim().isEmpty) {
        titleController.dispose(); authorController.dispose(); descriptionController.dispose();
        return;
      }
      String? cover;
      final wantsCover = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('عکس جلد'),
          content: const Text('عکس جلد را از گالری انتخاب می‌کنی؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('بعداً')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('انتخاب عکس')),
          ],
        ),
      );
      if (wantsCover == true) {
        final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1400);
        if (image != null) cover = base64Encode(await image.readAsBytes());
      }
      final book = Book(
        id: 'import-\${DateTime.now().microsecondsSinceEpoch}',
        title: titleController.text.trim(),
        author: authorController.text.trim(),
        description: descriptionController.text.trim(),
        coverImageBase64: cover,
        chapters: chapters,
      );
      titleController.dispose(); authorController.dispose(); descriptionController.dispose();
      books.add(book);
      await _saveBooks();
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('کتاب «\${book.title}» به کتابخانه اضافه شد.')));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('واردکردن کتاب انجام نشد: $error')));
    }
  }

  String _normalizeEpubPath(String path) {
    final parts = <String>[];
    for (final part in path.replaceAll(r'\', '/').split('/')) {
      if (part.isEmpty || part == '.') continue;
      if (part == '..') { if (parts.isNotEmpty) parts.removeLast(); }
      else { parts.add(part); }
    }
    return parts.join('/');
  }

  String _epubMarkupToText(String markup) {
    final plain = markup
        .replaceAll(RegExp(r'<(script|style)\b[\s\S]*?</\1>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<(br|\/p|\/div|\/h[1-6]|\/li|\/section|\/article)\b[^>]*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<').replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"').replaceAll('&#39;', "'");
    return plain.replaceAll(RegExp(r'[ \t\f]+'), ' ')
        .replaceAll(RegExp(r' *\n *'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  Future<void> _editBook({Book? book}) async {
    final title = TextEditingController(text: book?.title ?? '');
    final desc = TextEditingController(text: book?.description ?? '');
    final read = TextEditingController(text: '${book?.readPrice ?? 0}');
    final pdf = TextEditingController(text: '${book?.pdfPrice ?? 0}');
    final author = TextEditingController(text: book?.author ?? '');
    String coverStyle = book?.coverStyle ?? 'pink';
    String pageStyle = book?.pageStyle ?? 'cream';
    String pageBorderStyle = book?.pageBorderStyle ?? 'b31';
    String fontStyle = book?.fontStyle ?? 'vazir';
    String? coverImageBase64 = book?.coverImageBase64;
    final picker = ImagePicker();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(book == null ? 'افزودن کتاب' : 'ویرایش مشخصات کتاب'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'نام کتاب')),
          TextField(controller: desc, maxLines: 2, decoration: const InputDecoration(labelText: 'توضیح کوتاه')),
          TextField(controller: read, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'قیمت مطالعه کامل (تومان؛ صفر یعنی رایگان)')),
          TextField(controller: pdf, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'قیمت PDF (تومان؛ صفر یعنی رایگان)')),
          TextField(controller: author, decoration: const InputDecoration(labelText: 'نام نویسنده')),
          const SizedBox(height: 8),
          StatefulBuilder(builder: (ctx, refresh) => Column(children: [
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1400);
                if (picked != null) {
                  final bytes = await picked.readAsBytes();
                  refresh(() => coverImageBase64 = base64Encode(bytes));
                }
              },
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('انتخاب عکس جلد از گالری'),
            ),
            if (coverImageBase64 != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => refresh(() => coverImageBase64 = null),
                icon: const Icon(Icons.delete_outline),
                label: const Text('حذف عکس انتخاب‌شده'),
              ),
            ],
            DropdownButtonFormField<String>(value: coverStyle, decoration: const InputDecoration(labelText: 'طرح جلد'),
              items: const [DropdownMenuItem(value: 'black', child: Text('مشکی کلاسیک')), DropdownMenuItem(value: 'pink', child: Text('صورتی لطیف')), DropdownMenuItem(value: 'green', child: Text('سبز طبیعت')), DropdownMenuItem(value: 'floral', child: Text('گل‌دار'))],
              onChanged: (v) => refresh(() => coverStyle = v ?? 'pink')),
            DropdownButtonFormField<String>(value: pageStyle, decoration: const InputDecoration(labelText: 'طرح صفحات داخلی'),
              items: const [
                DropdownMenuItem(value: 'cream', child: Text('کرم ساده')),
                DropdownMenuItem(value: 'pink', child: Text('صورتی روشن')),
                DropdownMenuItem(value: 'green', child: Text('سبز روشن')),
                DropdownMenuItem(value: 'floral', child: Text('گل‌دار')),
                DropdownMenuItem(value: 'lavender', child: Text('یاسی ملایم')),
                DropdownMenuItem(value: 'blue', child: Text('آبی آسمانی')),
                DropdownMenuItem(value: 'mint', child: Text('نعنایی')),
                DropdownMenuItem(value: 'peach', child: Text('هلویی')),
                DropdownMenuItem(value: 'gray', child: Text('طوسی روشن')),
              ],
              onChanged: (v) => refresh(() => pageStyle = v ?? 'cream')),
            DropdownButtonFormField<String>(
              value: pageBorderStyle,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'کادر صفحه'),
              items: List.generate(_pageBorderNames.length, (i) => DropdownMenuItem(
                value: _pageBorderIdAt(i),
                child: Text(_pageBorderNames[i]),
              )),
              onChanged: (v) => refresh(() => pageBorderStyle = v ?? 'b01')),
            DropdownButtonFormField<String>(value: fontStyle, decoration: const InputDecoration(labelText: 'فونت نوشته‌ها'),
              items: const [DropdownMenuItem(value: 'vazir', child: Text('وزیرمتن فارسی')), DropdownMenuItem(value: 'serif', child: Text('سریف کلاسیک')), DropdownMenuItem(value: 'round', child: Text('گرد و دوستانه'))],
              onChanged: (v) => refresh(() => fontStyle = v ?? 'vazir')),
            const SizedBox(height: 8),
            Container(
              height: 110, width: double.infinity,
              decoration: BoxDecoration(
                color: _coverColor(coverStyle), borderRadius: BorderRadius.circular(12),
                image: coverImageBase64 == null ? null : DecorationImage(
                  image: MemoryImage(base64Decode(coverImageBase64!)), fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.28), BlendMode.darken),
                ),
              ),
              child: Center(child: Text(title.text.isEmpty ? 'عنوان کتاب' : title.text,
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
            ),
          ])), 
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
        ],
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty) {
      setState(() {
        if (book == null) {
          books.add(Book(id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title.text.trim(), description: desc.text.trim(),
            readPrice: int.tryParse(read.text) ?? 0, pdfPrice: int.tryParse(pdf.text) ?? 0,
            author: author.text.trim(), coverStyle: coverStyle, pageStyle: pageStyle, pageBorderStyle: pageBorderStyle, fontStyle: fontStyle,
            coverImageBase64: coverImageBase64));
        } else {
          book.title = title.text.trim();
          book.description = desc.text.trim();
          book.author = author.text.trim(); book.coverStyle = coverStyle; book.pageStyle = pageStyle; book.pageBorderStyle = pageBorderStyle; book.fontStyle = fontStyle;
          book.coverImageBase64 = coverImageBase64;
          book.readPrice = int.tryParse(read.text) ?? 0;
          book.pdfPrice = int.tryParse(pdf.text) ?? 0;
        }
      });
      await _saveBooks();
    }
    title.dispose(); desc.dispose(); read.dispose(); pdf.dispose(); author.dispose();
  }


  Future<void> _showLanguagePicker() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(_uiText(appLanguage, 'انتخاب زبان', 'Choose language', 'اختر اللغة')),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'fa'),
            child: const ListTile(leading: Text('🇮🇷'), title: Text('فارسی'))),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'en'),
            child: const ListTile(leading: Text('🇬🇧'), title: Text('English'))),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'ar'),
            child: const ListTile(leading: Text('🇸🇦'), title: Text('العربية'))),
        ],
      ),
    );
    if (selected == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('donya_app_language_v1', selected);
    if (mounted) setState(() => appLanguage = selected);
  }

  void _openManagementSection(String section) {
    if (section == 'تنظیمات ظاهری') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AppearanceSettingsPage()));
      return;
    }
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ManagementSectionPage(
        title: section,
        bookCount: books.length,
        onChangePassword: _changeAdminPin,
      ),
    ));
  }

  Future<void> _deleteBook(Book book) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف کتاب'),
        content: Text('کتاب «${book.title}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (yes == true) {
      setState(() => books.removeWhere((b) => b.id == book.id));
      final prefs = await SharedPreferences.getInstance();
      final deletedIds = prefs.getStringList('donya_deleted_book_ids_v1') ?? <String>[];
      if (!deletedIds.contains(book.id)) deletedIds.add(book.id);
      await prefs.setStringList('donya_deleted_book_ids_v1', deletedIds);
      await _saveBooks();
    }
  }

  Future<void> _chooseBookToEdit() async {
    if (books.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('کتابی برای ویرایش وجود ندارد.')));
      return;
    }
    final selected = await showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold))),
          for (final item in books)
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: Color(0xFF7656A5)),
              title: Text(item.title),
              onTap: () => Navigator.pop(ctx, item),
            ),
        ]),
      ),
    );
    if (selected != null && mounted) await _editBook(book: selected);
  }

  Future<void> _chooseBookToDelete() async {
    if (books.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('کتابی برای حذف وجود ندارد.')));
      return;
    }
    final selected = await showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('کتابی را برای حذف کامل انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold))),
          for (final item in books)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(item.title),
              onTap: () => Navigator.pop(ctx, item),
            ),
        ]),
      ),
    );
    if (selected != null && mounted) await _deleteBook(selected);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: appLanguage == 'en' ? TextDirection.ltr : TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: _appAccentColor,
        foregroundColor: Colors.white,
        title: const Text('دنیای رنگی من', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true,
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: _uiText(appLanguage, 'خروج مدیر', 'Sign out admin', 'تسجيل خروج المدير'),
              onPressed: () => setState(() => isAdmin = false),
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                color: const Color(0xFF7656A5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_stories, color: Colors.white, size: 34),
                    SizedBox(height: 12),
                    Text('دنیای رنگی من', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text(_uiText(appLanguage, 'کتابخانه و دنیای نوشته‌ها', 'Library & your writing world', 'المكتبة وعالم كتاباتك'), style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
                title: Text(_uiText(appLanguage, 'کتابخانه', 'Library', 'المكتبة')),
                onTap: () => Navigator.pop(context),
              ),
              ExpansionTile(
                leading: const Icon(Icons.category_outlined),
                title: Text(_uiText(appLanguage, 'دسته‌بندی کتاب‌ها', 'Book categories', 'تصنيفات الكتب')),
                children: [
                  ListTile(
                    leading: const Icon(Icons.apps),
                    title: Text(_uiText(appLanguage, 'همه کتاب‌ها', 'All books', 'كل الكتب')),
                    onTap: () { Navigator.pop(context); setState(() => selectedCategory = null); },
                  ),
                  for (final category in _libraryCategories)
                    ListTile(
                      dense: true,
                      title: Text(_categoryTitle(category, appLanguage)),
                      selected: selectedCategory == category,
                      onTap: () { Navigator.pop(context); setState(() => selectedCategory = category); },
                    ),
                ],
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(_uiText(appLanguage, 'زبان', 'Language', 'اللغة')),
                subtitle: Text(appLanguage == 'fa' ? 'فارسی' : (appLanguage == 'en' ? 'English' : 'العربية')),
                onTap: () { Navigator.pop(context); _showLanguagePicker(); },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(_uiText(appLanguage, 'حساب کاربری', 'Account', 'الحساب')),
                onTap: () { Navigator.pop(context); _showAccount(); },
              ),
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(_uiText(appLanguage, 'خرید اشتراک', 'Subscription', 'الاشتراك')),
                onTap: () { Navigator.pop(context); _showSubscription(); },
              ),
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: Text(_uiText(appLanguage, 'فعالیت من', 'My activity', 'نشاطي')),
                onTap: () { Navigator.pop(context); _showActivity(); },
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(_uiText(appLanguage, 'شارژ کیف پول', 'Wallet', 'المحفظة')),
                onTap: () { Navigator.pop(context); _showWallet(); },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(_uiText(appLanguage, 'پرداخت‌ها', 'Payments', 'المدفوعات')),
                onTap: () { Navigator.pop(context); _showPayments(); },
              ),
              ListTile(
                leading: const Icon(Icons.group_add_outlined),
                title: Text(_uiText(appLanguage, 'دعوت دوستان', 'Invite friends', 'دعوة الأصدقاء')),
                onTap: () { Navigator.pop(context); _inviteFriends(); },
              ),
              ListTile(
                leading: const Icon(Icons.edit_document),
                title: const Text('خودت بنویس'),
                subtitle: Text(_uiText(appLanguage, 'ارسال کتاب برای بررسی و انتشار', 'Submit a book for review and publication', 'أرسل كتاباً للمراجعة والنشر')),
                onTap: () { Navigator.pop(context); _writeBookSubmission(); },
              ),
              const Divider(),
              if (!isAdmin)
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('ورود مدیر'),
                  subtitle: Text(_uiText(appLanguage, 'بخش مدیریت فقط برای مدیر', 'Management is for the admin only', 'الإدارة مخصصة للمدير فقط')),
                  onTap: () {
                    Navigator.pop(context);
                    _adminLogin();
                  },
                ),
              if (isAdmin) ...[
                ListTile(
                  leading: const Icon(Icons.dashboard_customize_rounded, color: Color(0xFF7656A5)),
                  title: Text(_uiText(appLanguage, 'پنل مدیریت کتابخانه', 'Library admin panel', 'لوحة إدارة المكتبة')),
                  subtitle: Text(_uiText(appLanguage, 'داشبورد مدیریت و پنل مالک', 'Admin dashboard and owner panel', 'لوحة المدير والمالك')),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => AdminDashboardPage(
                        bookTitles: books.map((book) => book.title).toList(),
                        onAddBook: () => _editBook(),
                        onEditBooks: () async {
                          if (books.isEmpty) return;
                          final selected = await showModalBottomSheet<Book>(
                            context: context,
                            builder: (ctx) => SafeArea(
                              child: ListView(shrinkWrap: true, children: [
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                for (final item in books)
                                  ListTile(
                                    leading: const Icon(Icons.menu_book_outlined),
                                    title: Text(item.title),
                                    onTap: () => Navigator.pop(ctx, item),
                                  ),
                              ]),
                            ),
                          );
                          if (selected != null && mounted) await _editBook(book: selected);
                        },
                        onManageChapters: () async {
                          if (books.isEmpty) return;
                          final selected = await showModalBottomSheet<Book>(
                            context: context,
                            builder: (ctx) => SafeArea(
                              child: ListView(shrinkWrap: true, children: [
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text('کتاب موردنظر را انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                for (final item in books)
                                  ListTile(
                                    leading: const Icon(Icons.menu_book_outlined),
                                    title: Text(item.title),
                                    onTap: () => Navigator.pop(ctx, item),
                                  ),
                              ]),
                            ),
                          );
                          if (selected != null && mounted) {
                            await Navigator.push(context, MaterialPageRoute(
                              builder: (_) => BookPage(book: selected, isAdmin: true, onChanged: _saveBooks),
                            ));
                            if (mounted) setState(() {});
                          }
                        },
                        onReviewSubmissions: _reviewSubmissions,
                        onChangePassword: _changeAdminPin,
                        onOpenOwnerPanel: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => OwnerControlPanelPage(
                              onChangePassword: _changeAdminPin,
                              onOpenSection: (section) => _openManagementSection(section),
                            ),
                          ));
                        },
                        onOpenSection: (section) => _openManagementSection(section),
                      ),
                    ));
                  },
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('مدیریت (فقط مدیر)', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7656A5))),
                ),
                ListTile(
                  leading: const Icon(Icons.inbox_outlined),
                  title: Text(_uiText(appLanguage, 'بررسی نوشته‌های کاربران', 'Review user submissions', 'مراجعة مشاركات المستخدمين')),
                  onTap: () { Navigator.pop(context); _reviewSubmissions(); },
                ),
                ListTile(
                  leading: const Icon(Icons.add_box_outlined),
                  title: Text(_uiText(appLanguage, 'افزودن کتاب', 'Add a book', 'إضافة كتاب')),
                  onTap: () {
                    Navigator.pop(context);
                    _editBook();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text(_uiText(appLanguage, 'ویرایش کتاب‌ها و ظاهرشان', 'Edit books and covers', 'تعديل الكتب وأغلفتها')),
                  onTap: () async {
                    Navigator.pop(context);
                    if (books.isEmpty) return;
                    final selected = await showModalBottomSheet<Book>(
                      context: context,
                      builder: (ctx) => SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('کتابی را برای ویرایش انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            for (final item in books)
                              ListTile(
                                leading: const Icon(Icons.menu_book_outlined),
                                title: Text(item.title),
                                onTap: () => Navigator.pop(ctx, item),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (selected != null && mounted) await _editBook(book: selected);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
                  title: Text(_uiText(appLanguage, 'حذف کامل کتاب', 'Delete a complete book', 'حذف كتاب بالكامل')),
                  subtitle: Text(_uiText(appLanguage, 'حذف کتاب و تمام فصل‌های آن', 'Delete a book and all its chapters', 'حذف الكتاب وجميع فصوله')),
                  onTap: () {
                    Navigator.pop(context);
                    _chooseBookToDelete();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.library_add_check_outlined),
                  title: Text(_uiText(appLanguage, 'مدیریت فصل‌ها و متن کتاب', 'Manage chapters and book text', 'إدارة الفصول ونص الكتاب')),
                  onTap: () async {
                    Navigator.pop(context);
                    if (books.isEmpty) return;
                    final selected = await showModalBottomSheet<Book>(
                      context: context,
                      builder: (ctx) => SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('کتاب موردنظر را انتخاب کن', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            for (final item in books)
                              ListTile(
                                leading: const Icon(Icons.menu_book_outlined),
                                title: Text(item.title),
                                onTap: () => Navigator.pop(ctx, item),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (selected != null && mounted) {
                      await Navigator.push(context, MaterialPageRoute(
                        builder: (_) => BookPage(book: selected, isAdmin: true, onChanged: _saveBooks),
                      ));
                      if (mounted) setState(() {});
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(_uiText(appLanguage, 'تنظیمات مدیر و تغییر رمز', 'Admin settings & password', 'إعدادات المدير وكلمة المرور')),
                  onTap: () { Navigator.pop(context); _changeAdminPin(); },
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(_uiText(appLanguage, 'خروج از مدیریت', 'Exit admin mode', 'الخروج من وضع المدير')),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => isAdmin = false);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : UserHomeExperience(
              books: books,
              language: appLanguage,
              isAdmin: isAdmin,
              onEditBook: (book) => _editBook(book: book),
              onDeleteBook: _deleteBook,
              selectedCategory: selectedCategory,
              onSelectCategory: (value) => setState(() => selectedCategory = value),
              onOpenBook: (book) async {
                await Navigator.push(context, MaterialPageRoute(
                  builder: (_) => BookPage(book: book, isAdmin: isAdmin, onChanged: _saveBooks),
                ));
                if (mounted) setState(() {});
              },
              onWriteBook: _writeBookSubmission,
              onFeedback: _sendFeedback,
              onMySubmissions: _mySubmissions,
               onAddBook: () => _editBook(),
            ),
    ),
  );
}



class AppearanceSettingsPage extends StatefulWidget {
  const AppearanceSettingsPage({super.key});
  @override
  State<AppearanceSettingsPage> createState() => _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<AppearanceSettingsPage> {
  static const _colors = <(String, Color)>[
    ('بنفش یاسی', Color(0xFF7656A5)), ('سبز زمردی', Color(0xFF287A61)),
    ('آبی اقیانوسی', Color(0xFF286A9B)), ('صورتی گل‌بهی', Color(0xFFB94E78)),
    ('زرشکی', Color(0xFF8D3455)), ('قهوه‌ای گرم', Color(0xFF8B5E3C)),
    ('فیروزه‌ای', Color(0xFF168A91)), ('سرمه‌ای', Color(0xFF35466E)),
  ];
  static const _fonts = <(String, String)>[
    ('پیش‌فرض گوشی', ''), ('سریف کلاسیک', 'serif'),
    ('گرد و دوستانه', 'sans-serif-rounded'), ('ساده و خوانا', 'sans-serif'),
    ('باریک', 'sans-serif-condensed'), ('تک‌فاصله', 'monospace'),
  ];
  late Color selectedColor;
  late String selectedFont;
  String selectedStyle = 'soft';

  @override
  void initState() {
    super.initState();
    selectedColor = _appAccentColor;
    selectedFont = _appFontFamily;
    _loadStyle();
  }

  Future<void> _loadStyle() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => selectedStyle = prefs.getString('donya_app_layout_v1') ?? 'soft');
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('donya_app_accent_v1', selectedColor.toARGB32());
    await prefs.setString('donya_app_font_v1', selectedFont);
    await prefs.setString('donya_app_layout_v1', selectedStyle);
    _appAccentColor = selectedColor;
    _appFontFamily = selectedFont;
    _appLayoutStyle = selectedStyle;
    _appearanceRevision.value++;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تنظیمات ظاهری ذخیره شد.')),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(backgroundColor: selectedColor, foregroundColor: Colors.white,
        title: const Text('تنظیمات ظاهری')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('رنگ اصلی برنامه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final item in _colors)
              InkWell(
                onTap: () => setState(() => selectedColor = item.$2),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 104, padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: item.$2.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: selectedColor == item.$2 ? item.$2 : Colors.black12,
                      width: selectedColor == item.$2 ? 2 : 1),
                  ),
                  child: Column(children: [
                    CircleAvatar(backgroundColor: item.$2, radius: 17),
                    const SizedBox(height: 5), Text(item.$1, style: const TextStyle(fontSize: 11)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 22),
          const Text('فونت برنامه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: selectedFont, isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [for (final font in _fonts) DropdownMenuItem(value: font.$2, child: Text(font.$1))],
            onChanged: (value) => setState(() => selectedFont = value ?? ''),
          ),
          const SizedBox(height: 22),
          const Text('طرح نمایش کتابخانه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          RadioListTile<String>(value: 'soft', groupValue: selectedStyle,
            title: const Text('نرم و گرد'), subtitle: const Text('گوشه‌های گرد و فاصله‌گذاری لطیف'),
            onChanged: (value) => setState(() => selectedStyle = value ?? 'soft')),
          RadioListTile<String>(value: 'classic', groupValue: selectedStyle,
            title: const Text('کلاسیک'), subtitle: const Text('ظاهر ساده و رسمی‌تر'),
            onChanged: (value) => setState(() => selectedStyle = value ?? 'classic')),
          const SizedBox(height: 12),
          Card(color: selectedColor.withValues(alpha: .10), child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              Icon(Icons.auto_stories_rounded, size: 38, color: selectedColor),
              const SizedBox(height: 8),
              Text('پیش‌نمایش دنیای رنگی من',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: selectedColor,
                  fontFamily: selectedFont.isEmpty ? null : selectedFont)),
              const SizedBox(height: 4),
              Text('کتابخانه‌ای با رنگ، طرح و نوشته دلخواه شما', textAlign: TextAlign.center,
                style: TextStyle(fontFamily: selectedFont.isEmpty ? null : selectedFont)),
            ]),
          )),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: selectedColor, minimumSize: const Size.fromHeight(50)),
            onPressed: _save, icon: const Icon(Icons.save_outlined), label: const Text('ذخیره تنظیمات')),
        ],
      ),
    ),
  );
}

class AudioLibraryPage extends StatefulWidget {
  const AudioLibraryPage({super.key, required this.books});
  final List<Book> books;

  @override
  State<AudioLibraryPage> createState() => _AudioLibraryPageState();
}

class _AudioLibraryPageState extends State<AudioLibraryPage> {
  final FlutterTts _tts = FlutterTts();
  static const Color _purple = Color(0xFF5420C8);
  static const Color _deepPurple = Color(0xFF351080);
  static const List<Map<String, dynamic>> _readingStyles = [
    {'id': 'calm', 'title': 'آرام و شمرده', 'rate': 0.38, 'pitch': 0.92},
    {'id': 'normal', 'title': 'معمولی', 'rate': 0.48, 'pitch': 1.0},
    {'id': 'lively', 'title': 'شاد و پرانرژی', 'rate': 0.56, 'pitch': 1.08},
  ];

  List<Map<String, dynamic>> _voices = [];
  String? _voiceKey;
  String _styleId = 'normal';
  String? _bookId;
  String? _chapterId;
  bool _loading = true;
  bool _speaking = false;
  String? _error;

  Book? get _selectedBook {
    for (final book in widget.books) {
      if (book.id == _bookId) return book;
    }
    return widget.books.isEmpty ? null : widget.books.first;
  }

  Chapter? get _selectedChapter {
    final chapters = _selectedBook?.chapters ?? const <Chapter>[];
    for (final chapter in chapters) {
      if (chapter.id == _chapterId) return chapter;
    }
    return chapters.isEmpty ? null : chapters.first;
  }

  Map<String, dynamic>? get _selectedVoice {
    for (final voice in _voices) {
      if ('${voice['name']}|${voice['locale']}' == _voiceKey) return voice;
    }
    return _voices.isEmpty ? null : _voices.first;
  }

  Map<String, dynamic> get _selectedStyle =>
      _readingStyles.firstWhere((style) => style['id'] == _styleId);

  @override
  void initState() {
    super.initState();
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('fa-IR');
      final raw = await _tts.getVoices;
      final voices = <Map<String, dynamic>>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            final voice = Map<String, dynamic>.from(item);
            final locale = (voice['locale'] ?? '').toString().toLowerCase();
            if (locale.startsWith('fa')) voices.add(voice);
          }
        }
      }
      voices.sort((a, b) => (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()));
      if (!mounted) return;
      setState(() {
        _voices = voices;
        if (voices.isNotEmpty) {
          _voiceKey = '${voices.first['name']}|${voices.first['locale']}';
        } else {
          _error = 'صدای فارسی در موتور گفتار این گوشی پیدا نشد. برنامه تلاش می‌کند از تنظیمات پیش‌فرض موتور گفتار استفاده کند؛ نتیجه به پشتیبانی گوشی بستگی دارد.';
        }
        _loading = false;
      });
      if (voices.isNotEmpty) await _applyVoiceAndStyle();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'راه‌اندازی صدای فارسی ممکن نشد. موتور گفتار گوشی را بررسی کن.';
      });
    }
  }

  Future<void> _applyVoiceAndStyle() async {
    final voice = _selectedVoice;
    if (voice != null) {
      await _tts.setVoice({
        'name': voice['name'].toString(),
        'locale': voice['locale'].toString(),
      });
    }
    final style = _selectedStyle;
    await _tts.setSpeechRate(style['rate'] as double);
    await _tts.setPitch(style['pitch'] as double);
  }

  Future<void> _speakText(String text) async {
    if (text.trim().isEmpty) {
      _showMessage('متنی برای خواندن در این فصل وجود ندارد.');
      return;
    }
    try {
      await _tts.stop();
      if (_voices.isNotEmpty) {
        await _applyVoiceAndStyle();
      } else {
        await _tts.setLanguage('fa-IR');
        await _tts.setSpeechRate(_selectedStyle['rate'] as double);
        await _tts.setPitch(_selectedStyle['pitch'] as double);
      }
      if (mounted) setState(() => _speaking = true);
      // متن‌های طولانی به قسمت‌های کوچک‌تر تقسیم می‌شوند تا محدودیت موتور گفتار رعایت شود.
      final chunks = <String>[];
      var remaining = text.trim();
      while (remaining.length > 2500) {
        var cut = remaining.lastIndexOf(' ', 2500);
        if (cut < 1200) cut = 2500;
        chunks.add(remaining.substring(0, cut));
        remaining = remaining.substring(cut).trimLeft();
      }
      if (remaining.isNotEmpty) chunks.add(remaining);
      for (final chunk in chunks) {
        if (!mounted || !_speaking) break;
        await _tts.speak(chunk);
      }
    } catch (_) {
      _showMessage('پخش صدا با خطا روبه‌رو شد. دوباره امتحان کن.');
    } finally {
      if (mounted) setState(() => _speaking = false);
    }
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    if (mounted) setState(() => _speaking = false);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = _selectedBook;
    final chapter = _selectedChapter;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFEDE4FF), Color(0xFFFFE9F3)]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(children: [
            Icon(Icons.headphones_rounded, size: 48, color: _purple),
            SizedBox(height: 8),
            Text('دنیای شنیدنی من', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _deepPurple)),
            SizedBox(height: 5),
            Text('کتاب را با صدای فارسی بشنو. اگر گوشی صدای فارسی نداشته باشد، برنامه تلاش می‌کند از موتور گفتار پیش‌فرض استفاده کند.',
              textAlign: TextAlign.center, style: TextStyle(height: 1.7)),
          ]),
        ),
        const SizedBox(height: 16),
        if (_loading) const Center(child: Padding(
          padding: EdgeInsets.all(18), child: CircularProgressIndicator(),
        )),
        if (_error != null) Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFF3D9), borderRadius: BorderRadius.circular(12)),
          child: Text(_error!, textAlign: TextAlign.right, style: const TextStyle(height: 1.6)),
        ),
        if (_voices.isNotEmpty) ...[
          const Text('انتخاب صدای گوینده', textAlign: TextAlign.right,
            style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            value: _voiceKey,
            isExpanded: true,
            decoration: const InputDecoration(filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
            items: _voices.map((voice) {
              final key = '${voice['name']}|${voice['locale']}';
              final name = (voice['name'] ?? 'صدای فارسی').toString();
              return DropdownMenuItem(value: key, child: Text(name, overflow: TextOverflow.ellipsis));
            }).toList(),
            onChanged: (value) async {
              if (value == null) return;
              setState(() => _voiceKey = value);
              await _applyVoiceAndStyle();
            },
          ),
          const SizedBox(height: 16),
          const Text('سبک خواندن', textAlign: TextAlign.right,
            style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: _readingStyles.map((style) => ChoiceChip(
              label: Text(style['title'] as String),
              selected: _styleId == style['id'],
              onSelected: (_) async {
                setState(() => _styleId = style['id'] as String);
                await _applyVoiceAndStyle();
              },
            )).toList(),
          ),
          const SizedBox(height: 16),
        ],
        const Text('انتخاب کتاب و فصل', textAlign: TextAlign.right,
          style: TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
        const SizedBox(height: 7),
        if (widget.books.isEmpty)
          const Text('هنوز کتابی در کتابخانه وجود ندارد.')
        else ...[
          DropdownButtonFormField<String>(
            value: book?.id,
            isExpanded: true,
            decoration: const InputDecoration(filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(), labelText: 'کتاب'),
            items: widget.books.map((item) => DropdownMenuItem(
              value: item.id, child: Text(item.title, overflow: TextOverflow.ellipsis),
            )).toList(),
            onChanged: (value) => setState(() {
              _bookId = value;
              _chapterId = null;
            }),
          ),
          const SizedBox(height: 10),
          if (book != null && book.chapters.isNotEmpty)
            DropdownButtonFormField<String>(
              value: chapter?.id,
              isExpanded: true,
              decoration: const InputDecoration(filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(), labelText: 'فصل'),
              items: book.chapters.map((item) => DropdownMenuItem(
                value: item.id, child: Text(item.title, overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (value) => setState(() => _chapterId = value),
            )
          else
            const Text('برای این کتاب هنوز فصلی ثبت نشده است.'),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: FilledButton.icon(
            onPressed: _loading || chapter == null || _speaking
                ? null : () => _speakText(chapter.body),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('خواندن فصل'),
          )),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _speaking ? _stopSpeaking : null,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('توقف'),
          ),
        ]),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _loading || _speaking
              ? null : () => _speakText('سلام! به دنیای شنیدنی من خوش آمدی. این نمونه صدای انتخاب‌شده برای کتاب‌خوانی است.'),
          icon: const Icon(Icons.volume_up_rounded),
          label: const Text('شنیدن نمونه صدا'),
        ),
        const SizedBox(height: 12),
        const Text('توجه: این نسخه هنوز به سرویس آنلاین تبدیل متن به گفتار متصل نیست؛ بنابراین پخش فارسی در گوشی‌هایی که موتور گفتارشان از فارسی پشتیبانی نمی‌کند تضمین‌شده نیست. سبک‌های آرام، معمولی و پرانرژی با تغییر سرعت و زیر و بمی ساخته می‌شوند.',
          textAlign: TextAlign.right, style: TextStyle(fontSize: 11, height: 1.7, color: Colors.black54)),
      ],
    );
  }
}

class UserHomeExperience extends StatefulWidget {
  const UserHomeExperience({
    super.key,
    required this.books,
    required this.language,
    required this.isAdmin,
    required this.onEditBook,
    required this.onDeleteBook,
    required this.selectedCategory,
    required this.onSelectCategory,
    required this.onOpenBook,
    required this.onWriteBook,
    required this.onFeedback,
    required this.onMySubmissions,
    required this.onAddBook,
  });

  final List<Book> books;
  final String language;
  final bool isAdmin;
  final Future<void> Function(Book) onEditBook;
  final Future<void> Function(Book) onDeleteBook;
  final String? selectedCategory;
  final ValueChanged<String?> onSelectCategory;
  final ValueChanged<Book> onOpenBook;
  final VoidCallback onWriteBook;
  final VoidCallback onFeedback;
  final VoidCallback onMySubmissions;
  final Future<void> Function() onAddBook;

  @override
  State<UserHomeExperience> createState() => _UserHomeExperienceState();
}

class _UserHomeExperienceState extends State<UserHomeExperience> {
  static const _favoritesKey = 'donya_user_favorites_v1';
  static const _purple = Color(0xFF5420C8);
  static const _deepPurple = Color(0xFF351080);
  static const _page = Color(0xFFFAF6FF);
  int _tab = 0;
  String _query = '';
  String? _selectedCategory;
  Set<String> _favorites = {};
  bool _favoritesLoaded = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.selectedCategory;
    _loadFavorites();
  }

  @override
  void didUpdateWidget(covariant UserHomeExperience oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory) {
      _selectedCategory = widget.selectedCategory;
    }
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favorites = (prefs.getStringList(_favoritesKey) ?? <String>[]).toSet();
      _favoritesLoaded = true;
    });
  }

  Future<void> _toggleFavorite(Book book) async {
    setState(() {
      if (_favorites.contains(book.id)) {
        _favorites.remove(book.id);
      } else {
        _favorites.add(book.id);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favorites.toList());
  }

  static const Map<String, List<String>> _categoryKeywords = {
    'علمی و آموزشی': ['علم', 'آموزش', 'دانش', 'پژوهش', 'یادگیری'],
    'علمی‌تخیلی': ['تخیلی', 'فضا', 'آینده', 'ربات', 'جهان'],
    'ادبیات و رمان': ['رمان', 'ادبی', 'داستان'],
    'عاشقانه': ['عاشق', 'عشق', 'احساس'],
    'تاریخی': ['تاریخ', 'تاریخی', 'باستان'],
    'معمایی و جنایی': ['معما', 'جنایی', 'راز', 'کارآگاه'],
    'فانتزی و ماجراجویی': ['فانتزی', 'جادو', 'ماجراجویی', 'افسانه'],
    'ترسناک و هیجانی': ['ترسناک', 'وحشت', 'هیجان'],
    'روان‌شناسی و خودشناسی': ['روان', 'خودشناسی', 'شخصیت', 'ذهن'],
    'موفقیت و انگیزشی': ['موفقیت', 'انگیزه', 'هدف', 'پیشرفت'],
    'کودک و نوجوان': ['کودک', 'نوجوان', 'قصه کودک'],
    'قصه کودکانه': ['قصه کودکانه', 'داستان کودکانه', 'قصه'],
    'شعر کودکانه': ['شعر کودکانه', 'شعرهای کودکانه', 'لالایی'],
    'ادبیات خارجی': ['ادبیات خارجی', 'aesop', 'alice', 'ازوپ', 'آلیس'],
    'شعر و ادبیات کلاسیک': ['شعر', 'غزل', 'مثنوی', 'کلاسیک'],
    'زندگی‌نامه و خاطرات': ['زندگی‌نامه', 'خاطرات', 'زندگی نامه'],
    'داستان کوتاه': ['داستان کوتاه', 'داستانک'],
    'طنز و سرگرمی': ['طنز', 'سرگرمی', 'کمدی'],
  };

  List<Book> get _filteredBooks {
    final q = _query.trim().toLowerCase();
    return widget.books.where((b) {
      final searchable = '${b.title} ${b.author} ${b.description}'.toLowerCase();
      final matchesQuery = q.isEmpty || searchable.contains(q);
      final keywords = widget.selectedCategory == null ? null : _categoryKeywords[widget.selectedCategory!];
      final matchesCategory = keywords == null || keywords.any((word) => searchable.contains(word));
      return matchesQuery && matchesCategory;
    }).toList();
  }

  List<Book> get _favoriteBooks =>
      widget.books.where((b) => _favorites.contains(b.id)).toList();

  void _openSpecialOffers() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => SpecialOffersPage(
        books: widget.books,
        onOpenBook: widget.onOpenBook,
        isAdmin: widget.isAdmin,
        onAddBook: widget.onAddBook,
        onDeleteBook: widget.onDeleteBook,
        onEditBook: widget.onEditBook,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _homePage(),
      _booksPage(),
      _favoritesPage(),
      _audioPage(),
      _supportPage(),
    ];
    return Scaffold(
      backgroundColor: _page,
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  Widget _bottomNavigation() {
    final labels = [
      _uiText(widget.language, 'خانه', 'Home', 'الرئيسية'),
      _uiText(widget.language, 'کتاب‌ها', 'Books', 'الكتب'),
      _uiText(widget.language, 'علاقه‌مندی‌ها', 'Favorites', 'المفضلة'),
      _uiText(widget.language, 'کتاب صوتی', 'Audiobooks', 'الكتب الصوتية'),
      _uiText(widget.language, 'پشتیبانی', 'Support', 'الدعم'),
    ];
    const icons = [Icons.home_rounded, Icons.menu_book_rounded, Icons.favorite_rounded, Icons.headphones_rounded, Icons.support_agent_rounded];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        boxShadow: [BoxShadow(color: _purple.withOpacity(.12), blurRadius: 18, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: List.generate(labels.length, (i) {
              final active = _tab == i;
              return Expanded(child: InkWell(
                onTap: () => setState(() => _tab = i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icons[i], size: 25, color: active ? _purple : const Color(0xFF9B91AE)),
                    const SizedBox(height: 4),
                    Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, fontWeight: active ? FontWeight.bold : FontWeight.w500,
                        color: active ? _purple : const Color(0xFF766D84))),
                    if (active) Container(margin: const EdgeInsets.only(top: 4), width: 28, height: 3,
                      decoration: BoxDecoration(color: _purple, borderRadius: BorderRadius.circular(4))),
                  ],
                ),
              ));
            }),
          ),
        ),
      ),
    );
  }

  Widget _homePage() {
    final books = _filteredBooks;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _searchBox()),
        SliverToBoxAdapter(child: _welcomeBanner()),
        SliverToBoxAdapter(child: _shortcutTiles()),
        SliverToBoxAdapter(child: _categorySection()),
        SliverToBoxAdapter(child: _sectionHeader('کتاب‌های پیشنهادی', Icons.star_rounded, onSeeAll: () => setState(() => _tab = 1))),
        SliverToBoxAdapter(child: _horizontalBooks(books)),
        SliverToBoxAdapter(child: _specialOfferBanner()),
        SliverToBoxAdapter(child: _sectionHeader('داستان‌های پرطرفدار', Icons.workspace_premium_rounded, onSeeAll: () => setState(() => _tab = 1))),
        SliverToBoxAdapter(child: _horizontalBooks(books.reversed.toList())),
        const SliverToBoxAdapter(child: SizedBox(height: 18)),
      ],
    );
  }

  Widget _categorySection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Row(children: [
          const Spacer(),
          Text(_uiText(widget.language, 'دسته‌بندی کتاب‌ها', 'Book categories', 'تصنيفات الكتب'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _deepPurple)),
          const SizedBox(width: 6),
          const Icon(Icons.category_rounded, color: _purple),
        ]),
        if (_selectedCategory != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () { setState(() => _selectedCategory = null); widget.onSelectCategory(null); },
              icon: const Icon(Icons.close, size: 16),
              label: Text(_uiText(widget.language, 'دسته انتخاب‌شده: $_selectedCategory  •  نمایش همه', 'Selected: $_selectedCategory  •  Show all', 'المحدد: ${_categoryTitle(_selectedCategory!, widget.language)}  •  عرض الكل')),
            ),
          ),
        if (_selectedCategory != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_uiText(widget.language, 'نتایج دسته «$_selectedCategory» بر اساس عنوان و توضیحات کتاب‌ها نمایش داده می‌شود.', 'Books matching “$_selectedCategory” are shown by title and description.', 'تُعرض الكتب المطابقة لـ «${_categoryTitle(_selectedCategory!, widget.language)}» حسب العنوان والوصف.'),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 10, color: Colors.black54)),
          ),
      ]),
    );
  }

  Widget _searchBox() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: TextField(
      textDirection: widget.language == 'en' ? TextDirection.ltr : TextDirection.rtl,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: _uiText(widget.language, 'جست‌وجو در کتاب‌ها...', 'Search books...', 'ابحث في الكتب...'),
        prefixIcon: const Icon(Icons.search_rounded, color: _purple),
        filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
      ),
    ),
  );

  Widget _welcomeBanner() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
    height: 150,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
        colors: [Color(0xFFFFE6B8), Color(0xFFFFF8E8), Color(0xFFE7F3FF)]),
      border: Border.all(color: const Color(0xFFFFD98A)),
    ),
    child: Stack(children: [
      Positioned(left: 12, bottom: 8, child: Icon(Icons.auto_awesome, color: Colors.orange.shade300, size: 30)),
      Positioned(right: 14, top: 12, child: Icon(Icons.local_florist_rounded, color: Colors.green.shade300, size: 28)),
      Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(_uiText(widget.language, 'به دنیای رنگی من خوش آمدید ❤️', 'Welcome to My Colorful World ❤️', 'أهلاً بك في عالمي الملوّن ❤️'),
            textAlign: TextAlign.right, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: _deepPurple)),
          const SizedBox(height: 8),
          Text(_uiText(widget.language, 'با کتاب‌ها، دنیای بهتری بسازیم', 'Let’s build a better world with books', 'لنبنِ عالماً أجمل بالكتب'),
            style: TextStyle(fontSize: 13, color: _deepPurple)),
          const SizedBox(height: 10),
          Text(_uiText(widget.language, '${widget.books.length} کتاب در کتابخانه', '${widget.books.length} books in the library', '${widget.books.length} كتاب في المكتبة'), style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      ),
    ]),
  );

  Widget _shortcutTiles() {
    final tiles = [
      (_uiText(widget.language, 'کتاب‌های من', 'My books', 'كتبي'), Icons.menu_book_rounded, const Color(0xFFDDF2FF), () => setState(() => _tab = 1)),
      (_uiText(widget.language, 'داستان‌های جدید', 'New stories', 'قصص جديدة'), Icons.star_rounded, const Color(0xFFFFEBCB), () => setState(() => _tab = 1)),
      (_uiText(widget.language, 'علاقه‌مندی‌ها', 'Favorites', 'المفضلة'), Icons.favorite_rounded, const Color(0xFFFFE0F0), () => setState(() => _tab = 2)),
      (_uiText(widget.language, 'کتاب صوتی', 'Audiobooks', 'الكتب الصوتية'), Icons.headphones_rounded, const Color(0xFFECE2FF), () => setState(() => _tab = 3)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Row(children: tiles.map((item) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: item.$4,
            child: Container(
              height: 105,
              decoration: BoxDecoration(color: item.$3, borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _purple.withOpacity(.10))),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(item.$2, color: _purple, size: 31),
                const SizedBox(height: 8),
                Text(item.$1, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: _deepPurple)),
              ]),
            ),
          ),
        ),
      )).toList()),
    );
  }

  Widget _sectionHeader(String title, IconData icon, {VoidCallback? onSeeAll}) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
    child: Row(children: [
      if (onSeeAll != null) TextButton(onPressed: onSeeAll, child: Text(_uiText(widget.language, 'مشاهده همه', 'See all', 'عرض الكل'))),
      const Spacer(),
      Text(title == 'کتاب‌های پیشنهادی' ? _uiText(widget.language, title, 'Recommended books', 'كتب مقترحة') : title == 'داستان‌های پرطرفدار' ? _uiText(widget.language, title, 'Popular stories', 'قصص شائعة') : title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _deepPurple)),
      const SizedBox(width: 6),
      Icon(icon, color: _purple),
    ]),
  );

  Widget _horizontalBooks(List<Book> books) {
    if (books.isEmpty) return Padding(
      padding: const EdgeInsets.all(20), child: Center(child: Text(_uiText(widget.language, 'هنوز کتابی برای نمایش وجود ندارد.', 'No books to display yet.', 'لا توجد كتب للعرض بعد.'))),
    );
    return SizedBox(
      height: 180,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        scrollDirection: Axis.horizontal,
        itemCount: books.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => SizedBox(width: 130, child: _bookCard(books[i], compact: true)),
      ),
    );
  }

  IconData _coverIcon(Book book) {
    final title = book.title.toLowerCase();
    if (title.contains('ماهی') || title.contains('رود')) return Icons.water_rounded;
    if (title.contains('بادبادک') || title.contains('آسمان') || title.contains('ستاره')) return Icons.nights_stay_rounded;
    if (title.contains('گنجشک') || title.contains('پرنده')) return Icons.flutter_dash_rounded;
    if (title.contains('روباه') || title.contains('جنگل')) return Icons.forest_rounded;
    if (title.contains('شعر') || title.contains('لالایی')) return Icons.music_note_rounded;
    if (title.contains('آلیس') || title.contains('عجایب')) return Icons.auto_awesome_rounded;
    if (title.contains('نامه') || title.contains('عاشق')) return Icons.mail_rounded;
    if (title.contains('حکایت') || title.contains('ازوپ')) return Icons.menu_book_rounded;
    return Icons.auto_stories_rounded;
  }

  Widget _bookCard(Book book, {bool compact = false}) {
    final favorite = _favorites.contains(book.id);
    final coverRadius = BorderRadius.circular(_appLayoutStyle == 'classic' ? 5 : 15);
    return InkWell(
      borderRadius: BorderRadius.circular(_appLayoutStyle == 'classic' ? 5 : 17),
      onTap: () => widget.onOpenBook(book),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Stack(children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFE9DDFB),
              borderRadius: coverRadius,
              image: book.coverImageBase64 == null ? null : DecorationImage(
                image: MemoryImage(base64Decode(book.coverImageBase64!)), fit: BoxFit.cover),
              gradient: book.coverImageBase64 == null ? LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [_coverColor(book.coverStyle), _coverColor(book.coverStyle).withValues(alpha: .72)]) : null,
            ),
            child: book.coverImageBase64 == null ? Padding(
              padding: const EdgeInsets.fromLTRB(9, 12, 9, 10),
              child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Align(alignment: Alignment.topRight,
                  child: Icon(Icons.auto_awesome_rounded, color: Colors.white.withValues(alpha: .75), size: 15)),
                Icon(_coverIcon(book), color: Colors.white, size: compact ? 34 : 43),
                Text(book.title, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                Text(book.author.isEmpty ? 'دنیای رنگی من' : book.author,
                  maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: .82), fontSize: 8)),
              ]),
            ) : null,
          ),
          if (widget.isAdmin)
            Positioned(top: 4, right: 4, child: Material(
              color: Colors.white.withOpacity(.95),
              shape: const CircleBorder(),
              child: PopupMenuButton<String>(
                tooltip: 'گزینه‌های کتاب',
                padding: const EdgeInsets.all(4),
                icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF351080), size: 20),
                onSelected: (value) {
                  if (value == 'edit') widget.onEditBook(book);
                  if (value == 'delete') widget.onDeleteBook(book);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: ListTile(
                    dense: true, leading: Icon(Icons.edit_outlined), title: Text('ویرایش کتاب'))),
                  PopupMenuItem(value: 'delete', child: ListTile(
                    dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('حذف کتاب'))),
                ],
              ),
            )),
          Positioned(top: 5, left: 5, child: Material(
            color: Colors.white.withOpacity(.92), shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _toggleFavorite(book),
              child: Padding(padding: const EdgeInsets.all(5), child: Icon(
                favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 17, color: favorite ? Colors.pink : _purple)),
            ),
          )),
        ])),
        const SizedBox(height: 6),
        Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _deepPurple)),
        if (!compact) Text(book.author.isEmpty ? '${book.chapters.length} فصل' : book.author,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Colors.black54)),
      ]),
    );
  }

  Widget _specialOfferBanner() => InkWell(
    onTap: _openSpecialOffers,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      margin: const EdgeInsets.fromLTRB(14, 15, 14, 5),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFFFFD46E), Color(0xFFFFF0BE), Color(0xFFFFE1A2)]),
        border: Border.all(color: const Color(0xFFFFC64D)),
      ),
      child: Row(children: [
        const Icon(Icons.card_giftcard_rounded, size: 48, color: _purple),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_uiText(widget.language, 'پیشنهاد ویژه ⭐', 'Special picks ⭐', 'اختيارات مميزة ⭐'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _deepPurple)),
          SizedBox(height: 5),
          Text(_uiText(widget.language, 'کتاب‌های منتخب و پیشنهادهای تازه را ببینید', 'Explore selected books and new picks', 'اكتشف الكتب المختارة والاقتراحات الجديدة'), textAlign: TextAlign.right,
            style: TextStyle(fontSize: 11, color: _deepPurple)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: _purple, size: 17),
      ]),
    ),
  );

  Widget _booksPage() => Column(children: [
    _pageTitle('کتاب‌های من', 'کتاب موردنظرت را پیدا کن', Icons.menu_book_rounded),
    Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 10), child: _searchBox()),
    Expanded(child: _filteredBooks.isEmpty
      ? Center(child: Text(_uiText(widget.language, 'کتابی پیدا نشد.', 'No books found.', 'لم يتم العثور على كتب.')))
      : GridView.builder(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, childAspectRatio: .72, crossAxisSpacing: 9, mainAxisSpacing: 10),
          itemCount: _filteredBooks.length,
          itemBuilder: (_, i) => _bookCard(_filteredBooks[i]),
        )),
  ]);

  Widget _favoritesPage() => Column(children: [
    _pageTitle('علاقه‌مندی‌های من', 'کتاب‌هایی که دوست داری', Icons.favorite_rounded),
    Expanded(child: !_favoritesLoaded
      ? const Center(child: CircularProgressIndicator())
      : _favoriteBooks.isEmpty
        ? Center(child: Text(_uiText(widget.language, 'هنوز کتابی به علاقه‌مندی‌ها اضافه نکرده‌ای.', 'You have not added any favorites yet.', 'لم تضف أي كتب إلى المفضلة بعد.')))
        : GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, childAspectRatio: .72, crossAxisSpacing: 9, mainAxisSpacing: 10),
            itemCount: _favoriteBooks.length,
            itemBuilder: (_, i) => _bookCard(_favoriteBooks[i]),
          )),
  ]);

  Widget _audioPage() => AudioLibraryPage(books: widget.books);

  Widget _supportPage() => ListView(padding: const EdgeInsets.all(16), children: [
    _pageTitle('پشتیبانی', 'کنار شما هستیم', Icons.support_agent_rounded),
    _supportTile(Icons.chat_bubble_outline_rounded, 'ارسال پیام و پیشنهاد', 'نظر یا مشکل خود را برای ما بفرستید', widget.onFeedback),
    _supportTile(Icons.edit_note_rounded, 'خودت بنویس', 'ارسال نوشته برای بررسی و انتشار', widget.onWriteBook),
    _supportTile(Icons.fact_check_outlined, 'پیگیری نوشته‌ها', 'وضعیت نوشته‌های ارسالی را ببینید', widget.onMySubmissions),
    _supportTile(Icons.help_outline_rounded, 'راهنمای برنامه', 'راهنمای استفاده از کتابخانه', () => _showHelp()),
    const SizedBox(height: 14),
    Center(child: Text(_uiText(widget.language, 'دنیای رنگی من؛ همراه قصه‌ها و نوشته‌های شما ❤️', 'My Colorful World — stories and words with you ❤️', 'عالمي الملوّن؛ رفيق قصصكم وكتاباتكم ❤️'),
      textAlign: TextAlign.center, style: TextStyle(color: Colors.black54))),
  ]);

  Widget _pageTitle(String title, String subtitle, IconData icon) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [_purple, _deepPurple]),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
    ),
    child: Row(children: [
      Icon(icon, size: 34, color: Colors.white),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ])),
    ]),
  );

  Widget _supportTile(IconData icon, String title, String subtitle, VoidCallback action) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFEDE4FF), child: Icon(icon, color: _purple)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: _deepPurple)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_left_rounded, color: _purple),
      onTap: action,
    ),
  );

  void _showHelp() {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('راهنمای دنیای رنگی من'),
      content: const Text('از بخش کتاب‌ها، کتاب دلخواهت را باز کن. با علامت قلب آن را به علاقه‌مندی‌ها اضافه کن. برای ارسال نوشته یا نظر، از بخش پشتیبانی استفاده کن.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
    ));
  }
}

class SpecialOffersPage extends StatefulWidget {
  const SpecialOffersPage({
    super.key,
    required this.books,
    required this.onOpenBook,
    required this.isAdmin,
    required this.onAddBook,
    required this.onDeleteBook,
    required this.onEditBook,
  });
  final List<Book> books;
  final ValueChanged<Book> onOpenBook;
  final bool isAdmin;
  final Future<void> Function() onAddBook;
  final Future<void> Function(Book) onDeleteBook;
  final Future<void> Function(Book) onEditBook;

  @override
  State<SpecialOffersPage> createState() => _SpecialOffersPageState();
}

class _SpecialOffersPageState extends State<SpecialOffersPage> {
  Future<Book?> _chooseBook(String title, IconData icon) async {
    if (widget.books.isEmpty) return null;
    return showModalBottomSheet<Book>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final book in widget.books)
            ListTile(
              leading: Icon(icon, color: const Color(0xFF5420C8)),
              title: Text(book.title),
              subtitle: Text(book.author),
              onTap: () => Navigator.pop(ctx, book),
            ),
        ]),
      ),
    );
  }

  Future<void> _runAdminAction(String action) async {
    if (action == 'new') {
      await widget.onAddBook();
      if (mounted) setState(() {});
      return;
    }
    final selected = await _chooseBook(
      action == 'delete' ? 'کتابی را برای حذف انتخاب کن' : 'کتابی را برای ویرایش انتخاب کن',
      action == 'delete' ? Icons.delete_outline : Icons.edit_outlined,
    );
    if (selected == null) return;
    if (action == 'delete') {
      await widget.onDeleteBook(selected);
    } else {
      await widget.onEditBook(selected);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFFFF8E8),
      appBar: AppBar(
        title: const Text('پیشنهاد ویژه'),
        backgroundColor: const Color(0xFF5420C8),
        foregroundColor: Colors.white,
        actions: [
          if (widget.isAdmin)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              tooltip: 'مدیریت پیشنهاد ویژه',
              onSelected: (value) {
                _runAdminAction(value);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'new', child: Text('جدید')),
                PopupMenuItem(value: 'delete', child: Text('حذف')),
                PopupMenuItem(value: 'edit', child: Text('ویرایش')),
              ],
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFFFFD46E), Color(0xFFFFF0BE)]),
          ),
          child: const Column(children: [
            Icon(Icons.card_giftcard_rounded, size: 54, color: Color(0xFF5420C8)),
            SizedBox(height: 10),
            Text('پیشنهادهای رنگارنگ برای شما', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF351080))),
            SizedBox(height: 6),
            Text('کتاب‌های منتخب دنیای رنگی من را ببینید.', textAlign: TextAlign.center),
          ]),
        ),
        const SizedBox(height: 16),
        if (widget.books.isEmpty)
          const Center(child: Text('هنوز کتابی برای پیشنهاد وجود ندارد.'))
        else
          for (final book in widget.books)
            Card(
              child: ListTile(
                leading: const Icon(Icons.auto_stories_rounded, color: Color(0xFF5420C8)),
                title: Text(book.title),
                subtitle: Text(book.author.isEmpty ? '${book.chapters.length} فصل' : book.author),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => widget.onOpenBook(book),
              ),
            ),
      ]),
    ),
  );
}

class BookPage extends StatefulWidget {
  const BookPage({super.key, required this.book, required this.isAdmin, required this.onChanged});
  final Book book;
  final bool isAdmin;
  final Future<void> Function() onChanged;
  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  static const _freePages = 2;

  Future<void> _editChapter({Chapter? chapter}) async {
    final title = TextEditingController(text: chapter?.title ?? '');
    final body = TextEditingController(text: chapter?.body ?? '');
    final target = chapter ?? Chapter(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'فصل جدید',
    );
    if (chapter == null) {
      widget.book.chapters.add(target);
      await widget.onChanged();
    }
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => ChapterEditorPage(
        titleController: title,
        bodyController: body,
        book: widget.book,
        onSettingsChanged: widget.onChanged,
        onAutoSave: () async {
          target.title = title.text.trim().isEmpty ? 'فصل بدون عنوان' : title.text.trim();
          target.body = body.text;
          await widget.onChanged();
        },
      ),
    ));
    if (saved == true) {
      target.title = title.text.trim().isEmpty ? 'فصل بدون عنوان' : title.text.trim();
      target.body = body.text;
      await widget.onChanged();
    } else if (chapter == null) {
      widget.book.chapters.removeWhere((c) => c.id == target.id);
      await widget.onChanged();
    }
    if (mounted) setState(() {});
    title.dispose();
    body.dispose();
  }

  Future<void> _deleteChapter(Chapter chapter) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف فصل'),
        content: Text('فصل «${chapter.title}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.book.chapters.removeWhere((item) => item.id == chapter.id);
      await widget.onChanged();
      if (mounted) setState(() {});
    }
  }

  List<String> _pages() {
    // هر خطی که نویسنده با Enter تمام می‌کند یک خط حساب می‌شود.
    // پس از ۱۶ خط، ادامه متن به صفحه بعد منتقل می‌شود.
    const linesPerPage = 16;
    final result = <String>[];
    for (final chapter in widget.book.chapters) {
      final lines = chapter.body.split('\n');
      var offset = 0;
      var firstPage = true;

      if (chapter.body.isEmpty) {
        result.add('${chapter.title}\n\n');
        continue;
      }

      while (offset < lines.length) {
        final end = (offset + linesPerPage).clamp(0, lines.length).toInt();
        final pageLines = lines.sublist(offset, end);
        final heading = firstPage ? '${chapter.title}\n\n' : '';
        result.add('$heading${pageLines.join('\n')}');
        offset = end;
        firstPage = false;
      }
    }
    if (result.isEmpty) return ['هنوز متنی برای این کتاب نوشته نشده است.'];
    return result;
  }

  Future<void> _exportPdf() async {
    final encodedFont = await rootBundle.loadString('assets/fonts/Vazirmatn-Regular.ttf.base64');
    final fontBytes = base64Decode(encodedFont);
    final font = pw.Font.ttf(ByteData.sublistView(fontBytes));
    final pdf = pw.Document();

    final coverColor = switch (widget.book.coverStyle) {
      'black' => pdfLib.PdfColor(0.16, 0.14, 0.17),
      'green' => pdfLib.PdfColor(0.25, 0.46, 0.36),
      'floral' => pdfLib.PdfColor(0.72, 0.36, 0.52),
      _ => pdfLib.PdfColor(0.85, 0.56, 0.68),
    };
    final pdfBodySize = widget.book.fontStyle == 'round' ? 13.0 : 12.0;
    final pdfLineSpacing = widget.book.fontStyle == 'serif' ? 8.0 : 6.0;
    final pageColor = switch (widget.book.pageStyle) {
      'pink' => pdfLib.PdfColor(1.0, 0.94, 0.96),
      'green' => pdfLib.PdfColor(0.94, 0.97, 0.94),
      'floral' => pdfLib.PdfColor(1.0, 0.96, 0.97),
      'lavender' => pdfLib.PdfColor(0.95, 0.93, 1.0),
      'blue' => pdfLib.PdfColor(0.93, 0.96, 1.0),
      'mint' => pdfLib.PdfColor(0.91, 0.97, 0.95),
      'peach' => pdfLib.PdfColor(1.0, 0.94, 0.90),
      'gray' => pdfLib.PdfColor(0.95, 0.95, 0.96),
      _ => pdfLib.PdfColor(1.0, 0.99, 0.95),
    };

    // جلد مستقل کتاب
    pdf.addPage(pw.Page(
      pageFormat: pdfLib.PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(34),
      build: (_) => pw.Container(
        width: double.infinity,
        height: double.infinity,
        decoration: pw.BoxDecoration(
          color: coverColor,
          border: pw.Border.all(color: pdfLib.PdfColor(1, 1, 1, 0.65), width: 2),
        ),
        padding: const pw.EdgeInsets.all(28),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Container(
              width: 64,
              height: 64,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                border: pw.Border.all(color: pdfLib.PdfColor(1, 1, 1, 0.8), width: 2),
              ),
              child: pw.Center(
                child: pw.Text('کتاب', style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 15)),
              ),
            ),
            pw.SizedBox(height: 34),
            pw.Text(
              widget.book.title,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 27, fontWeight: pw.FontWeight.bold),
            ),
            if (widget.book.author.trim().isNotEmpty) ...[
              pw.SizedBox(height: 18),
              pw.Text(
                'نویسنده: ${widget.book.author}',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 15),
              ),
            ],
            if (widget.book.description.trim().isNotEmpty) ...[
              pw.SizedBox(height: 24),
              pw.Text(
                widget.book.description,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 12, lineSpacing: 4),
              ),
            ],
            pw.Spacer(),
            pw.Text('دنیای رنگی من', style: pw.TextStyle(font: font, color: pdfLib.PdfColors.white, fontSize: 12)),
          ],
        ),
      ),
    ));

    // صفحات داخلی با رنگ انتخاب‌شده و شماره صفحه
    pdf.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: pdfLib.PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(48, 54, 48, 54),
        theme: pw.ThemeData.withFont(base: font),
        buildBackground: (_) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Stack(children: [
            pw.Positioned.fill(child: pw.Container(color: pageColor)),
            pw.Positioned.fill(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(12),
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    color: pdfLib.PdfColors.white,
                    border: pw.Border.all(
                      color: widget.book.pageStyle == 'floral'
                          ? pdfLib.PdfColor(0.72, 0.36, 0.52)
                          : widget.book.pageStyle == 'pink'
                              ? pdfLib.PdfColor(0.85, 0.56, 0.68)
                              : widget.book.pageStyle == 'green'
                                  ? pdfLib.PdfColor(0.25, 0.46, 0.36)
                                  : pdfLib.PdfColor(0.72, 0.64, 0.48),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.center,
        margin: const pw.EdgeInsets.only(top: 12),
        child: pw.Text(
          '${context.pageNumber}',
          style: pw.TextStyle(font: font, fontSize: 9, color: pdfLib.PdfColors.grey700),
        ),
      ),
      build: (_) => [
        for (final chapter in widget.book.chapters) ...[
          pw.Header(
            level: 1,
            child: pw.Text(
              chapter.title,
              style: pw.TextStyle(font: font, fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          if (chapter.body.trim().isNotEmpty)
            pw.Paragraph(
              text: chapter.body,
              style: pw.TextStyle(font: font, fontSize: pdfBodySize, lineSpacing: pdfLineSpacing),
            ),
          pw.SizedBox(height: 14),
        ],
      ],
    ));

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: '${widget.book.title.replaceAll(RegExp(r'[^a-zA-Z0-9آ-ی_-]'), '-')}.pdf',
    );
  }

  void _paymentNotice(String item) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('درگاه پرداخت هنوز وصل نشده'),
      content: Text('برای فروش امن «${item}»، باید سرور و درگاه پرداخت متصل شود. قیمت ثبت شده است، اما در این نسخه پرداخت واقعی انجام نمی‌شود و دسترسی پولی باز نخواهد شد.'),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم'))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages();
    final allAccess = widget.isAdmin || widget.book.readPrice == 0;
    final pdfAccess = widget.isAdmin || widget.book.pdfPrice == 0;
    final shownCount = allAccess ? pages.length : (pages.length < _freePages ? pages.length : _freePages);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.book.title)),
        floatingActionButton: widget.isAdmin ? FloatingActionButton.extended(
          onPressed: () => _editChapter(), icon: const Icon(Icons.post_add), label: const Text('افزودن فصل'),
        ) : null,
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _coverColor(widget.book.coverStyle),
              image: widget.book.coverImageBase64 == null ? null : DecorationImage(
                image: MemoryImage(base64Decode(widget.book.coverImageBase64!)), fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.30), BlendMode.darken),
              ),
              borderRadius: BorderRadius.circular(18),
              border: widget.book.coverStyle == 'floral'
                  ? Border.all(color: Colors.white70, width: 2)
                  : null,
            ),
            child: Stack(children: [
              if (widget.book.coverStyle == 'floral') ...[
                const Positioned(top: 0, right: 0, child: Icon(Icons.local_florist, color: Colors.white70, size: 25)),
                const Positioned(bottom: 0, left: 0, child: Icon(Icons.local_florist, color: Colors.white70, size: 25)),
              ],
              Column(children: [
                const Icon(Icons.auto_stories, color: Colors.white, size: 34),
                const SizedBox(height: 10),
                Text(widget.book.title, textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold,
                    fontFamily: _bookFontFamily(widget.book.fontStyle))),
                if (widget.book.author.isNotEmpty)
                  Text(widget.book.author, style: const TextStyle(color: Colors.white70)),
                if (widget.book.description.isNotEmpty)
                  Text(widget.book.description, textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70)),
              ]),
            ]),
          ),
          if (widget.isAdmin) ...[
            const SizedBox(height: 12),
            const Text('فصل‌ها و نوشته‌ها', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (widget.book.chapters.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('هنوز فصلی اضافه نکرده‌ای. از دکمه افزودن فصل استفاده کن.'),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: widget.book.chapters.length,
                onReorder: (oldIndex, newIndex) async {
                  setState(() {
                    if (newIndex > oldIndex) newIndex -= 1;
                    final chapter = widget.book.chapters.removeAt(oldIndex);
                    widget.book.chapters.insert(newIndex, chapter);
                  });
                  await widget.onChanged();
                },
                itemBuilder: (context, index) {
                  final chapter = widget.book.chapters[index];
                  return Card(
                    key: ValueKey(chapter.id),
                    child: ListTile(
                      leading: ReorderableDragStartListener(
                        index: index,
                        child: const Icon(Icons.drag_handle, color: Colors.grey),
                      ),
                      title: Text(chapter.title),
                      subtitle: Text(
                        chapter.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'ویرایش فصل',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editChapter(chapter: chapter),
                          ),
                          IconButton(
                            tooltip: 'حذف فصل',
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () => _deleteChapter(chapter),
                          ),
                        ],
                      ),
                      onTap: () => _editChapter(chapter: chapter),
                    ),
                  );
                },
              ),
            const Divider(height: 28),
          ],
          const Text('مطالعه آنلاین', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (shownCount > 0)
            BookFlipReader(
              pages: pages.take(shownCount).toList(),
              book: widget.book,
            ),
          if (!allAccess && pages.length > _freePages) Card(
            color: const Color(0xFFF0E8F8),
            child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
              const Icon(Icons.lock, size: 32),
              const SizedBox(height: 8),
              const Text('ادامه کتاب قفل است', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('برای مطالعه کامل: ${widget.book.readPrice} تومان'),
              const SizedBox(height: 10),
              FilledButton(onPressed: () => _paymentNotice('مطالعه کامل کتاب'), child: const Text('خرید و مطالعه کامل')),
            ])),
          ),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('دریافت فایل کتاب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('قیمت PDF: ${widget.book.pdfPrice == 0 ? 'رایگان' : '${widget.book.pdfPrice} تومان'}'),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: pdfAccess ? _exportPdf : () => _paymentNotice('دانلود PDF کتاب'),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(pdfAccess ? 'ساخت و اشتراک‌گذاری PDF' : 'خرید فایل PDF'),
              ),
            ],
          ))),
        ]),
      ),
    );
  }
}


const List<String> _newPageBorderNames = [
  'رزهای صورتی', 'بابونه‌های بهاری', 'گل‌وبوته رنگی', 'قاب پاییزی', 'برگ‌های نارنجی',
  'شکوفه‌های سفید', 'گل‌های آبرنگی', 'باغ پروانه‌ها', 'قاب گل رز گوشه‌ای', 'گل‌های وحشی',
  'قاب طلایی سلطنتی', 'قاب نقره‌ای نگین‌دار', 'قاب کلاسیک برنزی', 'قاب آبی لاجوردی', 'قاب اسلیمی رنگی',
  'قاب رنگین‌کمانی', 'مدادرنگی‌های رنگی', 'پاشش رنگ شاد', 'بادکنک‌های جشن', 'ابرهای فانتزی',
  'کاغذ پوستی کهنه', 'کاغذ پاره قدیمی', 'کاغذ سوخته آتشین', 'طومار باستانی', 'چوب و برگ پاییزی',
  'قاب گل و چوب', 'قاب بهاری سبز', 'قاب یاسی و بنفش', 'قاب آبی دریایی', 'قاب فانتزی رنگارنگ',
];
const List<String> _pageBorderNames = [..._newPageBorderNames,
  'کلاسیک طلایی', 'دوخط ظریف', 'گل‌های گوشه', 'نقطه‌چین', 'موج آبی',
  'برگ‌های سبز', 'ستاره‌ای', 'هندسی', 'مرواریدی', 'سلطنتی',
  'قاب بنفش', 'رز صورتی', 'شاخه زیتون', 'آجرچین', 'خطوط موازی',
  'چهارگوش تزئینی', 'قاب مینیمال', 'قاب آسمانی', 'قاب مسی', 'قاب لاجوردی',
  'قاب پروانه', 'قاب شکوفه', 'قاب لوزی', 'قاب اسلیمی', 'قاب قدیمی',
  'قاب توری', 'قاب کتاب قدیمی', 'قاب گل‌وبوته', 'قاب مجلل',
  'ساده و بدون طرح',
];

String _pageBorderIdAt(int index) {
  if (index < 30) return 'b${(index + 32).toString().padLeft(2, '0')}';
  if (index == 59) return 'b31'; // طرح ساده
  return 'b${(index - 29).toString().padLeft(2, '0')}';
}

class PageBorderPainter extends CustomPainter {
  PageBorderPainter(this.style);
  final String style;

  @override
  void paint(Canvas canvas, Size size) {
    final parsed = int.tryParse(style.replaceAll('b', '')) ?? 1;
    final n = parsed - 1;
    if (n >= 31) { _paintNewPageBorder(canvas, size, n - 31); return; }
    if (n == 30) return; // صفحه کاملاً ساده، بدون قاب یا نقش

    final palette = <Color>[
      const Color(0xFFB08D57), const Color(0xFF8A6D9E), const Color(0xFFB85D83),
      const Color(0xFF668B72), const Color(0xFF5485A5), const Color(0xFF9A765A),
      const Color(0xFF9A8AC4), const Color(0xFFB58B56), const Color(0xFF779B9B),
      const Color(0xFF92704D),
    ];
    final base = palette[n % palette.length];
    final ink = Paint()..color = base.withOpacity(0.17)..style = PaintingStyle.stroke..strokeWidth = 1.15;
    final soft = Paint()..color = base.withOpacity(0.10)..style = PaintingStyle.fill;
    final strong = Paint()..color = base.withOpacity(0.24)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    final rect = Offset.zero & size;

    void flower(Offset c, double r) {
      for (int i = 0; i < 6; i++) {
        final a = i * 3.1415926535 / 3;
        canvas.drawCircle(Offset(c.dx + r * 0.62 * _cos(a), c.dy + r * 0.62 * _sin(a)), r * 0.43, soft);
      }
      canvas.drawCircle(c, r * 0.22, strong);
    }
    void leaf(Offset c, double w, double h, double angle) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final path = Path()..moveTo(0, -h)..quadraticBezierTo(w, -h * .35, 0, h)..quadraticBezierTo(-w, -h * .35, 0, -h);
      canvas.drawPath(path, soft);
      canvas.drawLine(Offset(0, -h), Offset(0, h), ink);
      canvas.restore();
    }
    void star(Offset c, double r) {
      final path = Path();
      for (int i=0;i<10;i++) {
        final a = -1.5708 + i * 3.1415926535 / 5;
        final rr = i.isEven ? r : r * .38;
        final p = Offset(c.dx + rr * _cos(a), c.dy + rr * _sin(a));
        if (i==0) path.moveTo(p.dx,p.dy); else path.lineTo(p.dx,p.dy);
      }
      path.close(); canvas.drawPath(path, ink);
    }

    // کاغذ سوخته: لبه‌های سوخته همراه با لکه‌های محو که تا داخل صفحه می‌آیند.
    if (n == 29) {
      final edge = Paint()..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0x664A291C), Color(0x22B77A45), Color(0x554A291C)],
      ).createShader(rect)..style = PaintingStyle.stroke..strokeWidth = 19;
      canvas.drawRect(rect.deflate(5), edge);
      final stain = Paint()..color = const Color(0x1873482C);
      for (final p in [Offset(18, size.height*.23), Offset(size.width-22,size.height*.68), Offset(size.width*.72,18), Offset(size.width*.2,size.height-22)]) {
        canvas.drawCircle(p, 18, stain);
      }
      return;
    }

    // هر شماره ترکیب و پخش نقش مستقل دارد؛ نقش‌ها عمداً وارد فضای متن می‌شوند.
    switch (n) {
      case 0: // کلاسیک طلایی
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(8), const Radius.circular(3)), ink);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(14), const Radius.circular(3)), strong);
        for (final p in [Offset(size.width*.18,size.height*.2),Offset(size.width*.82,size.height*.34),Offset(size.width*.22,size.height*.72),Offset(size.width*.76,size.height*.86)]) flower(p,12);
        break;
      case 1: // دوخط ظریف
        for (int i=0;i<5;i++) canvas.drawRect(rect.deflate(8.0+i*5), ink);
        break;
      case 2: // گل‌های گوشه و پراکنده
        for (final p in [Offset(18,20),Offset(size.width-20,55),Offset(size.width*.78,size.height*.42),Offset(25,size.height*.72),Offset(size.width-25,size.height-28)]) flower(p,15);
        break;
      case 3: // نقطه‌چین
        for (double y=12;y<size.height;y+=13) for(double x=12;x<size.width;x+=13) canvas.drawCircle(Offset(x,y),1.1,soft);
        break;
      case 4: // موج آبی
        for(int k=0;k<5;k++){ final path=Path(); for(double x=0;x<=size.width;x+=5){final y=size.height*(.18+k*.16)+12*_sin(x/24+k); if(x==0)path.moveTo(x,y);else path.lineTo(x,y);} canvas.drawPath(path,ink); }
        break;
      case 5: // برگ‌های سبز
        for(int i=0;i<14;i++){final x=(i*47.0+15)%size.width; final y=(i*83.0+25)%size.height; leaf(Offset(x,y),8,17,i.toDouble());}
        break;
      case 6: // ستاره‌ای
        for(int i=0;i<24;i++) star(Offset((i*37.0+17)%size.width,(i*71.0+21)%size.height),4+(i%3)*2.0);
        break;
      case 7: // هندسی
        for(int i=0;i<8;i++){final r=Rect.fromCenter(center:Offset((i*53.0+20)%size.width,(i*79.0+25)%size.height),width:22,height:22);canvas.save();canvas.translate(r.center.dx,r.center.dy);canvas.rotate(.78);canvas.drawRect(Rect.fromCenter(center:Offset.zero,width:18,height:18),ink);canvas.restore();}
        break;
      case 8: // مرواریدی
        for(double y=10;y<size.height;y+=18) for(double x=10;x<size.width;x+=18) canvas.drawCircle(Offset(x,y),3,ink);
        break;
      case 9: // سلطنتی
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(9),const Radius.circular(14)),strong);
        for(final p in [Offset(size.width*.5,24),Offset(size.width*.5,size.height-24),Offset(24,size.height*.5),Offset(size.width-24,size.height*.5)]) star(p,12);
        break;
      case 10: // قاب بنفش با لکه‌های آبرنگی
        for(int i=0;i<9;i++) canvas.drawCircle(Offset((i*61.0+18)%size.width,(i*97.0+30)%size.height),18,soft);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(8),const Radius.circular(22)),ink);
        break;
      case 11: // رز صورتی
        for(int i=0;i<10;i++) flower(Offset((i*43.0+18)%size.width,(i*67.0+24)%size.height),9+(i%2)*3.0);
        break;
      case 12: // شاخه زیتون
        for(int side=0;side<2;side++){final x=side==0?18.0:size.width-18;for(int i=0;i<9;i++)leaf(Offset(x+(side==0?1:-1)*i*2.0,25+i*45.0),7,15,(side==0?-.65:.65));}
        break;
      case 13: // آجرچین
        for(int row=0;row<size.height/24;row++){final shift=row.isEven?0.0:18.0;for(double x=-20+shift;x<size.width;x+=36)canvas.drawRect(Rect.fromLTWH(x,row*24.0,36,24),ink);}
        break;
      case 14: // خطوط موازی
        for(int i=0;i<12;i++){canvas.drawLine(Offset(i*9.0,0),Offset(i*9.0+size.height*.25,size.height),ink);canvas.drawLine(Offset(size.width-i*9.0,0),Offset(size.width-i*9.0-size.height*.25,size.height),ink);}
        break;
      case 15: // چهارگوش تزئینی
        for(int i=0;i<12;i++){final x=(i*41.0+12)%size.width;final y=(i*73.0+20)%size.height;canvas.drawRect(Rect.fromCenter(center:Offset(x,y),width:17,height:17),ink);}
        break;
      case 16: // مینیمال
        canvas.drawLine(Offset(12,12),Offset(size.width-12,12),strong);
        canvas.drawLine(Offset(12,size.height-12),Offset(size.width-12,size.height-12),strong);
        canvas.drawCircle(Offset(size.width*.5,size.height*.5),34,ink);
        break;
      case 17: // آسمانی
        for(int i=0;i<18;i++){final p=Offset((i*53.0+13)%size.width,(i*89.0+17)%size.height);star(p,5);canvas.drawCircle(p.translate(8,5),1.5,soft);}
        break;
      case 18: // مسی
        for(int i=0;i<7;i++){final p=Offset((i*57.0+22)%size.width,(i*91.0+28)%size.height);canvas.drawCircle(p,12,ink);canvas.drawCircle(p,6,strong);}
        break;
      case 19: // لاجوردی
        for(int i=0;i<10;i++){final y=i*size.height/10;canvas.drawLine(Offset(0,y),Offset(size.width,y+22),ink);}
        break;
      case 20: // پروانه
        for(int i=0;i<9;i++){final p=Offset((i*47.0+24)%size.width,(i*79.0+33)%size.height);canvas.drawOval(Rect.fromCenter(center:p.translate(-5,0),width:11,height:17),soft);canvas.drawOval(Rect.fromCenter(center:p.translate(5,0),width:11,height:17),soft);canvas.drawLine(p.translate(0,-8),p.translate(0,8),strong);}
        break;
      case 21: // شکوفه
        for(int i=0;i<13;i++) flower(Offset((i*59.0+15)%size.width,(i*43.0+20)%size.height),7);
        break;
      case 22: // لوزی
        for(int i=0;i<12;i++){final p=Offset((i*41.0+15)%size.width,(i*73.0+19)%size.height);final path=Path()..moveTo(p.dx,p.dy-10)..lineTo(p.dx+7,p.dy)..lineTo(p.dx,p.dy+10)..lineTo(p.dx-7,p.dy)..close();canvas.drawPath(path,ink);}
        break;
      case 23: // اسلیمی
        for(int i=0;i<6;i++){final p=Path()..moveTo(0,i*size.height/5)..cubicTo(size.width*.35,i*size.height/5-45,size.width*.55,i*size.height/5+55,size.width,i*size.height/5);canvas.drawPath(p,ink);}
        break;
      case 24: // قدیمی
        canvas.drawRect(rect.deflate(9),strong);
        for(int i=0;i<8;i++){final x=12+i*size.width/8;canvas.drawLine(Offset(x,10),Offset(x,size.height-10),ink);}
        break;
      case 25: // توری
        for(double y=-size.width;y<size.height;y+=15){canvas.drawLine(Offset(0,y),Offset(size.width,y+size.width),ink);canvas.drawLine(Offset(0,y+size.width),Offset(size.width,y),ink);}
        break;
      case 26: // کتاب قدیمی
        canvas.drawRect(rect.deflate(7),strong);canvas.drawLine(Offset(18,0),Offset(18,size.height),ink);canvas.drawLine(Offset(size.width-18,0),Offset(size.width-18,size.height),ink);
        for(int i=0;i<7;i++) canvas.drawLine(Offset(25,35+i*size.height/8),Offset(size.width-25,35+i*size.height/8),ink);
        break;
      case 27: // گل‌وبوته
        for(int i=0;i<16;i++){final p=Offset((i*31.0+12)%size.width,(i*57.0+18)%size.height);flower(p,6);leaf(p.translate(10,9),4,9,.7);}
        break;
      case 28: // مجلل
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(7),const Radius.circular(5)),strong);
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(13),const Radius.circular(5)),ink);
        for(int i=0;i<4;i++){final x=i.isEven?18.0:size.width-18;final y=i<2?18.0:size.height-18;star(Offset(x,y),10);}
        for(int i=0;i<8;i++) flower(Offset((i*53.0+20)%size.width,(i*89.0+25)%size.height),7);
        break;
    }
  }


  void _paintNewPageBorder(Canvas canvas, Size size, int index) {
    final rect = Offset.zero & size;
    const palette = <Color>[
      Color(0xFFE84A75), Color(0xFFFFB52E), Color(0xFF39A96B), Color(0xFF4B91D1),
      Color(0xFF9B62C8), Color(0xFFFF7043), Color(0xFF26A69A), Color(0xFFEC407A),
      Color(0xFF8D6E63), Color(0xFFFFCA28), Color(0xFF5C6BC0), Color(0xFFAB47BC),
    ];
    final accent = palette[index % palette.length];
    Paint fill(Color c, [double opacity = 1]) => Paint()..color = c.withOpacity(opacity);
    Paint stroke(Color c, double width, [double opacity = 1]) =>
        Paint()..color = c.withOpacity(opacity)..style = PaintingStyle.stroke..strokeWidth = width;
    void frame(Color c, {double inset = 9, double width = 2, double radius = 8}) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(inset), Radius.circular(radius)), stroke(c, width));
    }
    void petalFlower(Offset p, double r, Color c) {
      for (int k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        canvas.drawOval(Rect.fromCenter(
          center: p + Offset(math.cos(a), math.sin(a)) * r * .62,
          width: r * .65, height: r * .42), fill(c, .78));
      }
      canvas.drawCircle(p, r * .22, fill(const Color(0xFFFFD65A)));
    }
    void leaf(Offset p, double r, Color c, double angle) {
      canvas.save(); canvas.translate(p.dx, p.dy); canvas.rotate(angle);
      final path = Path()..moveTo(0, -r)
        ..quadraticBezierTo(r, -r * .25, 0, r)
        ..quadraticBezierTo(-r, -r * .25, 0, -r);
      canvas.drawPath(path, fill(c, .45));
      canvas.drawLine(Offset(0, -r), Offset(0, r), stroke(const Color(0xFF477447), .8, .55));
      canvas.restore();
    }
    void star(Offset p, double r, Color c) {
      final path = Path();
      for (int k = 0; k < 10; k++) {
        final a = -math.pi / 2 + k * math.pi / 5;
        final rr = k.isEven ? r : r * .42;
        final q = p + Offset(math.cos(a), math.sin(a)) * rr;
        if (k == 0) path.moveTo(q.dx, q.dy); else path.lineTo(q.dx, q.dy);
      }
      path.close(); canvas.drawPath(path, fill(c, .65));
    }
    void dotRow(bool horizontal, double at, Color c) {
      final extent = horizontal ? size.width : size.height;
      for (double v = 12; v < extent; v += 13) {
        final p = horizontal ? Offset(v, at) : Offset(at, v);
        canvas.drawCircle(p, 1.8, fill(c, .65));
      }
    }
    void cornerFlowers(Color c) {
      for (final p in [const Offset(18,18), Offset(size.width-18,18),
        Offset(18,size.height-18), Offset(size.width-18,size.height-18)]) {
        petalFlower(p, 11, c);
      }
    }

    // هر شماره یک نقاشی مستقل دارد؛ بافت‌ها کم‌رنگ‌اند تا زیر نوشته دیده شوند.
    switch (index) {
      case 0: // رزهای صورتی
        frame(const Color(0xFFB84C72), width: 2.5, radius: 15);
        for (int i=0;i<18;i++) {
          final p=Offset(i.isEven?15.0:size.width-15.0, 20+i*size.height/18);
          petalFlower(p, 9, const Color(0xFFE95D88));
          leaf(p.translate(i.isEven?8.0:-8.0, 9), 8, const Color(0xFF5D9B58), .7);
        }
        break;
      case 1: // بابونه‌های بهاری
        frame(const Color(0xFF7DA66A), width: 1.8, radius: 5);
        for (int i=0;i<22;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0, i*size.height/21);
          petalFlower(p, 8, const Color(0xFFFFFEF5));
        }
        break;
      case 2: // گل‌وبوته آبرنگی
        for (int i=0;i<34;i++) {
          final p=Offset((i*47.0+12)%size.width,(i*73.0+18)%size.height);
          canvas.drawCircle(p, 13+(i%3)*4.0, fill(palette[i%palette.length], .10));
          if (i%3==0) petalFlower(p, 7, palette[i%palette.length]);
        }
        frame(const Color(0xFFB85D83), width: 1.4, radius: 12);
        break;
      case 3: // قاب پاییزی
        frame(const Color(0xFF9B5B2C), width: 5, radius: 3);
        for (int i=0;i<28;i++) {
          final p=Offset(i.isEven?15.0:size.width-15.0, i*size.height/27);
          leaf(p, 10, palette[(i%3)+1], i.isEven?-.7:.7);
        }
        break;
      case 4: // برگ‌های نارنجی
        for (int i=0;i<42;i++) {
          final p=Offset((i*37.0+10)%size.width,(i*61.0+13)%size.height);
          leaf(p, 11, i.isEven?const Color(0xFFE98B32):const Color(0xFFB94E2B), i*.4);
        }
        frame(const Color(0xFFB96B25), width: 2, radius: 2);
        break;
      case 5: // شکوفه‌های سفید
        frame(const Color(0xFF8BAA87), width: 2);
        for (int i=0;i<20;i++) {
          final p=Offset(i.isEven?16.0:size.width-16.0, i*size.height/19);
          petalFlower(p, 10, const Color(0xFFFFFDF5));
          canvas.drawCircle(p, 2, fill(const Color(0xFFFFD45B)));
        }
        break;
      case 6: // گل‌های آبرنگی
        for (int i=0;i<30;i++) {
          final p=Offset((i*53.0+15)%size.width,(i*79.0+16)%size.height);
          canvas.drawCircle(p, 17, fill(palette[i%palette.length], .12));
          canvas.drawCircle(p.translate(3,-2), 10, fill(palette[(i+3)%palette.length], .15));
        }
        frame(const Color(0xFF9B62C8), width: 2, radius: 18);
        break;
      case 7: // باغ پروانه‌ها
        frame(const Color(0xFF4B91D1), width: 2);
        for (int i=0;i<24;i++) {
          final p=Offset((i*41.0+14)%size.width,(i*67.0+20)%size.height);
          canvas.drawOval(Rect.fromCenter(center:p.translate(-5,-3),width:12,height:18),fill(palette[i%palette.length],.7));
          canvas.drawOval(Rect.fromCenter(center:p.translate(5,-3),width:12,height:18),fill(palette[(i+4)%palette.length],.7));
          canvas.drawLine(p.translate(0,-10),p.translate(0,10),stroke(const Color(0xFF51424A),1));
        }
        break;
      case 8: // قاب گل رز گوشه‌ای
        frame(const Color(0xFFB84C72), width: 3, radius: 13);
        cornerFlowers(const Color(0xFFE95D88));
        break;
      case 9: // گل‌های وحشی
        for (int i=0;i<32;i++) {
          final p=Offset(i.isEven?13.0:size.width-13.0, i*size.height/31);
          petalFlower(p, 7+(i%3)*2.0, palette[i%palette.length]);
          leaf(p.translate(i.isEven?8.0:-8.0,12),7,const Color(0xFF5B9B58),i.isEven?-.5:.5);
        }
        break;
      case 10: // قاب طلایی سلطنتی
        frame(const Color(0xFFD4A52C), width: 5, radius: 3);
        frame(const Color(0xFF8F6821), inset: 16, width: 1.5, radius: 2);
        cornerFlowers(const Color(0xFFFFD76A));
        break;
      case 11: // قاب نقره‌ای نگین‌دار
        frame(const Color(0xFF9AA8B8), width: 4, radius: 10);
        for (double y=15;y<size.height;y+=18) {
          canvas.drawCircle(Offset(13,y),3,fill(const Color(0xFFDCE5F0)));
          canvas.drawCircle(Offset(size.width-13,y),3,fill(const Color(0xFFDCE5F0)));
        }
        break;
      case 12: // قاب کلاسیک برنزی
        frame(const Color(0xFFB66A3C), width: 8, radius: 4);
        frame(const Color(0xFFFFD0A0), inset: 15, width: 2, radius: 2);
        break;
      case 13: // قاب آبی لاجوردی
        frame(const Color(0xFF244C83), width: 8, radius: 8);
        frame(const Color(0xFF56C3D7), inset: 15, width: 2);
        for (int i=0;i<18;i++) star(Offset((i*43.0+10)%size.width,(i*67.0+8)%size.height),5,palette[i%palette.length]);
        break;
      case 14: // قاب اسلیمی رنگی
        for (int i=0;i<12;i++) {
          final y=i*size.height/11;
          final p=Path()..moveTo(0,y)..cubicTo(size.width*.28,y-32,size.width*.68,y+32,size.width,y);
          canvas.drawPath(p,stroke(palette[i%palette.length],2.2,.65));
        }
        break;
      case 15: // قاب رنگین‌کمانی
        for (int i=0;i<9;i++) {
          canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(5+i*3.0),const Radius.circular(15)),
            stroke(palette[i%palette.length],2.4,.75));
        }
        break;
      case 16: // مدادرنگی‌های رنگی
        for (int i=0;i<18;i++) {
          final x=i*size.width/18;
          canvas.drawRect(Rect.fromLTWH(x,0,size.width/18+1,13),fill(palette[i%palette.length],.75));
          canvas.drawRect(Rect.fromLTWH(x,size.height-13,size.width/18+1,13),fill(palette[(i+5)%palette.length],.75));
        }
        break;
      case 17: // پاشش رنگ شاد
        for (int i=0;i<58;i++) {
          final p=Offset((i*47.0+13)%size.width,(i*83.0+9)%size.height);
          canvas.drawCircle(p,2+(i%5)*2.0,fill(palette[i%palette.length],.28));
          if(i%4==0) canvas.drawCircle(p,7,stroke(palette[(i+2)%palette.length],1,.45));
        }
        frame(accent,width:1.5,radius:12);
        break;
      case 18: // بادکنک‌های جشن
        for (int i=0;i<20;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/19);
          canvas.drawOval(Rect.fromCenter(center:p,width:14,height:19),fill(palette[i%palette.length],.65));
          canvas.drawLine(p.translate(0,9),p.translate(i.isEven?5.0:-5.0,25),stroke(const Color(0xFF777777),.8,.6));
        }
        break;
      case 19: // ابرهای فانتزی
        for (int i=0;i<16;i++) {
          final p=Offset(i.isEven?17.0:size.width-17.0,i*size.height/15);
          final cloud=Path()..addOval(Rect.fromCenter(center:p,width:22,height:13))
            ..addOval(Rect.fromCenter(center:p.translate(-7,-3),width:13,height:13))
            ..addOval(Rect.fromCenter(center:p.translate(6,-4),width:14,height:14));
          canvas.drawPath(cloud,fill(const Color(0xFFEAF7FF),.95));
          canvas.drawPath(cloud,stroke(const Color(0xFF7CB9DF),1,.8));
        }
        break;
      case 20: // کاغذ پوستی کهنه
        canvas.drawRect(rect,fill(const Color(0xFFB47A3D),.10));
        for (int i=0;i<24;i++) {
          final p=Offset((i*67.0+10)%size.width,(i*91.0+15)%size.height);
          canvas.drawCircle(p,8+(i%3)*5.0,fill(const Color(0xFF8D572D),.08));
        }
        frame(const Color(0xFF9A5D2F),width:3,radius:2);
        break;
      case 21: // کاغذ پاره قدیمی
        final torn=Path()..moveTo(8,8);
        for(double x=8;x<size.width-8;x+=8) torn.lineTo(x,8+((x/8).round().isEven?0:4));
        for(double y=8;y<size.height-8;y+=8) torn.lineTo(size.width-8+((y/8).round().isEven?0:-4),y);
        for(double x=size.width-8;x>8;x-=8) torn.lineTo(x,size.height-8+((x/8).round().isEven?0:-4));
        for(double y=size.height-8;y>8;y-=8) torn.lineTo(8+((y/8).round().isEven?0:4),y);
        torn.close(); canvas.drawPath(torn,stroke(const Color(0xFF98602F),2));
        canvas.drawRect(rect.deflate(13),fill(const Color(0xFFD6B47A),.07));
        break;
      case 22: // کاغذ سوخته آتشین
        canvas.drawRect(rect,fill(const Color(0xFF5A2B19),.17));
        for(int i=0;i<20;i++) {
          final x=i*size.width/20;
          final flame=Path()..moveTo(x,0)..quadraticBezierTo(x-12,18,x+3,31)..quadraticBezierTo(x+18,18,x+10,0)..close();
          canvas.drawPath(flame,fill(i.isEven?const Color(0xFFFF6D00):const Color(0xFFFFC107),.55));
          final y=i*size.height/20;
          final side=Path()..moveTo(0,y)..quadraticBezierTo(20,y-12,27,y+4)..quadraticBezierTo(18,y+18,0,y+11)..close();
          canvas.drawPath(side,fill(const Color(0xFFFF8F00),.48));
        }
        frame(const Color(0xFF6B351D),width:10,radius:3);
        for(final p in [Offset(23,size.height*.22),Offset(size.width-25,size.height*.61),Offset(size.width*.65,24)]) {
          canvas.drawCircle(p,17,fill(const Color(0xFF6B351D),.12));
        }
        break;
      case 23: // طومار باستانی
        frame(const Color(0xFF98602F),width:7,radius:2);
        canvas.drawLine(const Offset(15,8),Offset(15,size.height-8),stroke(const Color(0xFFD9B77C),5));
        canvas.drawLine(Offset(size.width-15,8),Offset(size.width-15,size.height-8),stroke(const Color(0xFFD9B77C),5));
        break;
      case 24: // چوب و برگ پاییزی
        for(int i=0;i<24;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/23);
          leaf(p,12,palette[(i%4)+1],i.isEven?-.8:.8);
        }
        for(double y=8;y<size.height;y+=22) canvas.drawLine(Offset(4,y),Offset(size.width-4,y),stroke(const Color(0xFF9B6B42),.7,.25));
        break;
      case 25: // قاب گل و چوب
        frame(const Color(0xFF95633D),width:8,radius:4);
        frame(const Color(0xFFD5B58A),inset:15,width:2,radius:2);
        for(final p in [Offset(20,20),Offset(size.width-20,20),Offset(20,size.height-20),Offset(size.width-20,size.height-20)]) petalFlower(p,9,const Color(0xFFE9A0A8));
        break;
      case 26: // قاب بهاری سبز
        frame(const Color(0xFF4D9B58),width:2.5,radius:16);
        for(int i=0;i<24;i++) {
          final p=Offset(i.isEven?14.0:size.width-14.0,i*size.height/23);
          leaf(p,10,const Color(0xFF70AE65),i.isEven?-.6:.6);
        }
        break;
      case 27: // قاب یاسی و بنفش
        frame(const Color(0xFF9866B5),width:3,radius:18);
        for(int i=0;i<26;i++) petalFlower(Offset(i.isEven?13.0:size.width-13.0,i*size.height/25),7,const Color(0xFFB58AD5));
        break;
      case 28: // قاب آبی دریایی
        for(int i=0;i<8;i++) {
          final path=Path();
          for(double x=0;x<=size.width;x+=5) {
            final y=(i.isEven?12.0:size.height-12.0)+8*math.sin(x/22+i);
            if(x==0) path.moveTo(x,y); else path.lineTo(x,y);
          }
          canvas.drawPath(path,stroke(const Color(0xFF3B9FB7),2.2,.65));
        }
        for(int i=0;i<20;i++) canvas.drawCircle(Offset((i*41.0+12)%size.width,(i*73.0+8)%size.height),3,fill(const Color(0xFF63C9DF),.65));
        break;
      case 29: // قاب فانتزی رنگارنگ
        for(int i=0;i<12;i++) {
          final r=Rect.fromCenter(center:Offset((i*43.0+15)%size.width,(i*67.0+20)%size.height),width:20,height:20);
          canvas.save();canvas.translate(r.center.dx,r.center.dy);canvas.rotate(i*.4);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:Offset.zero,width:17,height:17),const Radius.circular(4)),stroke(palette[i%palette.length],2,.7));
          canvas.restore();
        }
        frame(accent,width:2,radius:10);
        break;
    }
  }
  double _sin(double x) => math.sin(x);
  double _cos(double x) => math.cos(x);

  @override
  bool shouldRepaint(covariant PageBorderPainter oldDelegate) => oldDelegate.style != style;
}


class BookFlipReader extends StatefulWidget {
  const BookFlipReader({super.key, required this.pages, required this.book});
  final List<String> pages;
  final Book book;

  @override
  State<BookFlipReader> createState() => _BookFlipReaderState();
}

class _BookFlipReaderState extends State<BookFlipReader> {
  late final PageController _controller;
  int _currentPage = 0;
  late String _readerFontStyle;
  double _readerFontSize = 16;

  String get _settingsKey => 'reader_settings_${widget.book.id}';

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _readerFontStyle = widget.book.fontStyle;
    _loadReaderSettings();
  }

  Future<void> _loadReaderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _readerFontStyle = prefs.getString('${_settingsKey}_font') ?? widget.book.fontStyle;
      _readerFontSize = (prefs.getDouble('${_settingsKey}_size') ?? 16).clamp(12, 30);
    });
  }

  Future<void> _saveReaderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_settingsKey}_font', _readerFontStyle);
    await prefs.setDouble('${_settingsKey}_size', _readerFontSize);
  }

  Future<void> _openReaderSettings() async {
    var selectedFont = _readerFontStyle;
    var selectedSize = _readerFontSize;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Row(children: [
            Icon(Icons.tune, color: Color(0xFF7656A5)),
            SizedBox(width: 8),
            Text('تنظیمات مطالعه'),
          ]),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('نوع فونت', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedFont,
                  isExpanded: true,
                  decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  items: const [
                    DropdownMenuItem(value: 'vazir', child: Text('معمولی')),
                    DropdownMenuItem(value: 'serif', child: Text('سریف')),
                    DropdownMenuItem(value: 'round', child: Text('گرد')),
                  ],
                  onChanged: (value) {
                    if (value != null) updateDialog(() => selectedFont = value);
                  },
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('اندازه نوشته', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('${selectedSize.round()}'),
                  ],
                ),
                Slider(
                  min: 12,
                  max: 30,
                  divisions: 18,
                  value: selectedSize,
                  label: selectedSize.round().toString(),
                  onChanged: (value) => updateDialog(() => selectedSize = value),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFFFFCF2), border: Border.all(color: const Color(0xFFE4D9C8)), borderRadius: BorderRadius.circular(8)),
                  child: Text('نمونه متن کتاب برای نمایش فونت و اندازه نوشته',
                    textAlign: TextAlign.justify,
                    style: TextStyle(fontSize: selectedSize, height: 1.8, fontFamily: _bookFontFamily(selectedFont))),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(
              onPressed: () {
                setState(() {
                  _readerFontStyle = selectedFont;
                  _readerFontSize = selectedSize;
                });
                _saveReaderSettings();
                Navigator.pop(dialogContext);
              },
              child: const Text('ذخیره تنظیمات'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.book.pageStyle == 'floral'
        ? const Color(0xFFB85D83)
        : _coverColor(widget.book.coverStyle).withOpacity(0.55);
    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Text('مطالعه کتاب', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
            IconButton(
              tooltip: 'تنظیمات فونت و اندازه نوشته',
              onPressed: _openReaderSettings,
              icon: const Icon(Icons.settings, color: Color(0xFF7656A5)),
            ),
            Text('${_currentPage + 1} از ${widget.pages.length}',
              style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 510,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.pages.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              child: Container(
                decoration: BoxDecoration(
                  color: _pageColor(widget.book.pageStyle),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 7, offset: const Offset(0, 3))],
                ),
                padding: const EdgeInsets.all(8),
                child: Container(
                  decoration: const BoxDecoration(color: Colors.white),
                  child: CustomPaint(
                    painter: PageBorderPainter(widget.book.pageBorderStyle),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(19, 20, 19, 13),
                      child: Column(
                    children: [
                      if (widget.book.pageStyle == 'floral')
                        const Align(alignment: Alignment.topLeft, child: Icon(Icons.local_florist, color: Color(0xFFB85D83), size: 19)),
                      Expanded(
                        child: SingleChildScrollView(
                          child: SelectableText(
                            widget.pages[index],
                            textAlign: TextAlign.justify,
                            style: TextStyle(
                              color: const Color(0xFF28242A),
                              fontSize: _readerFontSize,
                              height: 2,
                              fontFamily: _bookFontFamily(_readerFontStyle),
                              fontWeight: _readerFontStyle == 'round' ? FontWeight.w500 : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Divider(color: borderColor.withOpacity(0.55), height: 1),
                      const SizedBox(height: 7),
                      Text('${index + 1}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                    ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'صفحه قبل',
              onPressed: _currentPage > 0 ? () => _controller.previousPage(duration: const Duration(milliseconds: 280), curve: Curves.easeInOut) : null,
              icon: const Icon(Icons.chevron_right, size: 30),
            ),
            Expanded(
              child: Slider(
                value: _currentPage.toDouble(),
                min: 0,
                max: (widget.pages.length - 1).clamp(0, 100000).toDouble(),
                onChanged: (value) => _controller.jumpToPage(value.round()),
              ),
            ),
            IconButton(
              tooltip: 'صفحه بعد',
              onPressed: _currentPage < widget.pages.length - 1 ? () => _controller.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeInOut) : null,
              icon: const Icon(Icons.chevron_left, size: 30),
            ),
          ],
        ),
        const Text('برای ورق زدن، صفحه را به چپ یا راست بکش.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      ],
    );
  }
}

class ChapterEditorPage extends StatefulWidget {
  const ChapterEditorPage({
    super.key,
    required this.titleController,
    required this.bodyController,
    required this.book,
    required this.onSettingsChanged,
    required this.onAutoSave,
  });
  final TextEditingController titleController;
  final TextEditingController bodyController;
  final Book book;
  final Future<void> Function() onSettingsChanged;
  final Future<void> Function() onAutoSave;

  @override
  State<ChapterEditorPage> createState() => _ChapterEditorPageState();
}

class _ChapterEditorPageState extends State<ChapterEditorPage> {
  Timer? _saveTimer;
  bool _saving = false;
  bool _dirty = false;

  Future<void> _saveEditorSettings() async {
    await widget.onSettingsChanged();
    if (mounted) setState(() {});
  }

  Future<void> _chooseBorder() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب کادر صفحه'),
        content: SizedBox(
          width: 380,
          height: 480,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemCount: _pageBorderNames.length,
            itemBuilder: (context, index) {
              final id = _pageBorderIdAt(index);
              final selected = widget.book.pageBorderStyle == id;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  widget.book.pageBorderStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFEDE5F7) : Colors.white,
                    border: Border.all(color: selected ? const Color(0xFF7656A5) : Colors.black12, width: selected ? 2 : 1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    Expanded(child: Container(
                      color: const Color(0xFFFFFCF2),
                      child: CustomPaint(
                        painter: PageBorderPainter(id),
                        child: const Center(child: Text('نمونه', style: TextStyle(fontSize: 9, color: Colors.black87))),
                      ),
                    )),
                    const SizedBox(height: 4),
                    Text('${index + 1}. ${_pageBorderNames[index]}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10)),
                    if (selected) const Icon(Icons.check_circle, size: 15, color: Color(0xFF7656A5)),
                  ]),
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  Future<void> _chooseFont() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('انتخاب فونت نوشته'),
        content: SizedBox(
          width: 380,
          height: 470,
          child: ListView.separated(
            itemCount: _editorFontOptions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final option = _editorFontOptions[index];
              final id = option['id']!;
              final selected = widget.book.fontStyle == id;
              return ListTile(
                selected: selected,
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text(option['name']!),
                subtitle: Text('متن نمونه فارسی: دنیای رنگی من',
                  style: TextStyle(fontFamily: _bookFontFamily(id), fontSize: 16)),
                trailing: selected ? const Icon(Icons.check_circle, color: Color(0xFF7656A5)) : null,
                onTap: () async {
                  widget.book.fontStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  Future<void> _choosePageStyle() async {
    const styles = [
      {'id': 'cream', 'name': 'کرم کاغذی'},
      {'id': 'pink', 'name': 'صورتی روشن'},
      {'id': 'green', 'name': 'سبز روشن'},
      {'id': 'floral', 'name': 'گل‌دار'},
      {'id': 'lavender', 'name': 'یاسی'},
      {'id': 'blue', 'name': 'آبی آسمانی'},
      {'id': 'mint', 'name': 'نعنایی'},
      {'id': 'peach', 'name': 'هلویی'},
      {'id': 'gray', 'name': 'طوسی روشن'},
    ];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('طرح و رنگ صفحه داخلی'),
        content: SizedBox(
          width: 380,
          height: 380,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemCount: styles.length,
            itemBuilder: (context, index) {
              final style = styles[index];
              final id = style['id']!;
              final selected = widget.book.pageStyle == id;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  widget.book.pageStyle = id;
                  Navigator.pop(dialogContext);
                  await _saveEditorSettings();
                },
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFEDE5F7) : Colors.white,
                    border: Border.all(color: selected ? const Color(0xFF7656A5) : Colors.black12, width: selected ? 2 : 1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    Expanded(child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(color: _pageColor(id), border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(5)),
                      child: const Center(child: Text('نمونه متن', style: TextStyle(fontSize: 10, color: Colors.black87))),
                    )),
                    const SizedBox(height: 6),
                    Text(style['name']!, style: const TextStyle(fontSize: 11)),
                    if (selected) const Icon(Icons.check_circle, size: 15, color: Color(0xFF7656A5)),
                  ]),
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن'))],
      ),
    );
  }

  void _scheduleSave() {
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), _saveNow);
  }

  Future<void> _saveNow() async {
    _saveTimer?.cancel();
    if (!_dirty || _saving) return;
    _saving = true;
    try {
      await widget.onAutoSave();
      _dirty = false;
      if (mounted) setState(() {});
    } finally {
      _saving = false;
    }
  }

  Future<void> _finish() async {
    await _saveNow();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('نوشتن و ویرایش فصل'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(child: Text(_saving ? 'در حال ذخیره...' : (_dirty ? 'ذخیره‌نشده' : 'ذخیره شد'),
              style: const TextStyle(fontSize: 12))),
          ),
          TextButton(onPressed: _finish, child: const Text('پایان')),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 22, 18, 14),
                child: Text('تنظیمات صفحه کتاب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.crop_square),
                title: const Text('کادر صفحه'),
                onTap: () { Navigator.pop(context); _chooseBorder(); },
              ),
              ListTile(
                leading: const Icon(Icons.text_fields),
                title: const Text('انتخاب فونت (۱۰ مدل)'),
                onTap: () { Navigator.pop(context); _chooseFont(); },
              ),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('طرح و رنگ صفحه'),
                onTap: () { Navigator.pop(context); _choosePageStyle(); },
              ),
            ],
          ),
        ),
      ),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        TextField(
          controller: widget.titleController,
          style: TextStyle(fontFamily: _bookFontFamily(widget.book.fontStyle)),
          onChanged: (_) => _scheduleSave(),
          decoration: const InputDecoration(labelText: 'عنوان فصل', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        Expanded(child: Container(
          decoration: BoxDecoration(
            color: _pageColor(widget.book.pageStyle),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 5, offset: const Offset(0, 2))],
          ),
          child: CustomPaint(
            painter: PageBorderPainter(widget.book.pageBorderStyle),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: widget.bodyController,
                style: TextStyle(fontFamily: _bookFontFamily(widget.book.fontStyle), fontSize: 16, height: 1.9, color: const Color(0xFF28242A)),
                onChanged: (_) => _scheduleSave(),
                expands: true, minLines: null, maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  hintText: 'متن فصل را اینجا بنویس...',
                  border: InputBorder.none,
                  alignLabelWithHint: true,
                ),
              ),
            ),
          ),
        )),
        const SizedBox(height: 8),
        const Text('نوشته‌ها به‌صورت خودکار روی همین گوشی ذخیره می‌شوند.',
          style: TextStyle(color: Colors.black54, fontSize: 12)),
      ])),
    ),
  );
}
