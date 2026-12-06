import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart' as pdfLib;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DonyaRangiManApp());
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
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'دنیای رنگی من',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7656A5)),
      scaffoldBackgroundColor: const Color(0xFFF8F5FC),
    ),
    home: const LibraryPage(),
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

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        books = (jsonDecode(raw) as List<dynamic>)
          .map((e) => Book.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) { books = []; }
    }
    if (books.isEmpty) {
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
    // کتاب نمونه برای آزمایش ویرایش؛ فقط یک‌بار اضافه می‌شود و کتاب‌های کاربر حفظ می‌شوند.
    if (!books.any((book) => book.id == 'demo-tarbiyat-bedoon-faryad')) {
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
        title: const Text('ورود مدیر'),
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
      } else if (!RegExp('^[0-9]{8}$').hasMatch(next.text)) {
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
      title: const Text('خودت بنویس'),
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
      await _saveBooks();
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('دنیای رنگی من'), centerTitle: true,
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'خروج مدیر',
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
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_stories, color: Colors.white, size: 34),
                    SizedBox(height: 12),
                    Text('دنیای رنگی من', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('کتابخانه و دنیای نوشته‌ها', style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
                title: const Text('کتابخانه'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.rate_review_outlined),
                title: const Text('نظرات و پیشنهادات'),
                onTap: () { Navigator.pop(context); _sendFeedback(); },
              ),
              ListTile(
                leading: const Icon(Icons.edit_document),
                title: const Text('خودت بنویس'),
                subtitle: const Text('ارسال کتاب برای بررسی و انتشار'),
                onTap: () { Navigator.pop(context); _writeBookSubmission(); },
              ),
              ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: const Text('پیگیری ارسال‌ها'),
                onTap: () { Navigator.pop(context); _mySubmissions(); },
              ),
              const Divider(),
              if (!isAdmin)
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('ورود مدیر'),
                  subtitle: const Text('بخش مدیریت فقط برای مدیر'),
                  onTap: () {
                    Navigator.pop(context);
                    _adminLogin();
                  },
                ),
              if (isAdmin) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('مدیریت (فقط مدیر)', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7656A5))),
                ),
                ListTile(
                  leading: const Icon(Icons.inbox_outlined),
                  title: const Text('بررسی نوشته‌های کاربران'),
                  onTap: () { Navigator.pop(context); _reviewSubmissions(); },
                ),
                ListTile(
                  leading: const Icon(Icons.add_box_outlined),
                  title: const Text('افزودن کتاب'),
                  onTap: () {
                    Navigator.pop(context);
                    _editBook();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: const Text('ویرایش کتاب‌ها و ظاهرشان'),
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
                  leading: const Icon(Icons.library_add_check_outlined),
                  title: const Text('مدیریت فصل‌ها و متن کتاب'),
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
                  title: const Text('تنظیمات مدیر و تغییر رمز'),
                  onTap: () { Navigator.pop(context); _changeAdminPin(); },
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('خروج از مدیریت'),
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
      floatingActionButton: isAdmin ? FloatingActionButton.extended(
        onPressed: () => _editBook(), icon: const Icon(Icons.add), label: const Text('افزودن کتاب'),
      ) : null,
      body: loading ? const Center(child: CircularProgressIndicator()) :
        books.isEmpty ? const Center(child: Text('هنوز کتابی اضافه نشده است.')) :
        ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFE9DDF7), Color(0xFFF9E8EF)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('کتابخانه من', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text('کتاب‌هایت را بنویس، ویرایش کن و با دیگران به اشتراک بگذار.'),
            ]),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              alignment: WrapAlignment.start,
              spacing: 18,
              runSpacing: 22,
              children: [
                for (final book in books)
                  SizedBox(
                    width: 150,
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => BookPage(book: book, isAdmin: isAdmin, onChanged: _saveBooks),
                          )).then((_) { if (mounted) setState(() {}); }),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                right: -5,
                                top: 5,
                                child: Container(
                                  width: 136,
                                  height: 185,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFEFC),
                                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(4), left: Radius.circular(10)),
                                    border: Border.all(color: const Color(0xFFE7DFE8)),
                                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4, offset: const Offset(2, 2))],
                                  ),
                                ),
                              ),
                              Container(
                                width: 136,
                                height: 190,
                                decoration: BoxDecoration(
                                  color: _coverColor(book.coverStyle),
                                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(5), left: Radius.circular(13)),
                                  gradient: book.coverImageBase64 == null ? LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [_coverColor(book.coverStyle).withOpacity(0.96), _coverColor(book.coverStyle)]) : null,
                                  image: book.coverImageBase64 == null ? null : DecorationImage(
                                    image: MemoryImage(base64Decode(book.coverImageBase64!)), fit: BoxFit.cover,
                                    colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.28), BlendMode.darken),
                                  ),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withOpacity(0.20), blurRadius: 9, offset: const Offset(3, 5)),
                                    const BoxShadow(color: Colors.white24, blurRadius: 1, offset: Offset(-2, 0)),
                                  ],
                                  border: Border.all(color: Colors.white.withOpacity(0.35), width: 1),
                                ),
                                child: Row(children: [
                                  Container(width: 9, decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.13),
                                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                                  )),
                                  Expanded(child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                      Icon(book.coverStyle == 'floral' ? Icons.local_florist : Icons.auto_stories, color: Colors.white.withOpacity(0.82), size: 28),
                                      const SizedBox(height: 15),
                                      Text(book.title, textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: Colors.white, fontSize: 15, height: 1.5, fontWeight: FontWeight.bold, fontFamily: _bookFontFamily(book.fontStyle))),
                                      const Spacer(),
                                      if (book.author.isNotEmpty)
                                        Text(book.author, maxLines: 1, overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white70, fontSize: 10)),
                                    ]),
                                  )),
                                ]),
                              ),
                              if (isAdmin)
                                Positioned(top: 4, left: 4, child: Material(
                                  color: Colors.white.withOpacity(0.94),
                                  shape: const CircleBorder(),
                                  child: PopupMenuButton<String>(
                                    padding: EdgeInsets.zero,
                                    iconSize: 19,
                                    onSelected: (v) { if (v == 'edit') _editBook(book: book); if (v == 'delete') _deleteBook(book); },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'edit', child: Text('ویرایش کتاب')),
                                      PopupMenuItem(value: 'delete', child: Text('حذف کتاب')),
                                    ],
                                  ),
                                )),
                            ],
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(book.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text('${book.chapters.length} فصل',
                          style: const TextStyle(color: Colors.black54, fontSize: 11)),
                      ],
                    ),
                  ),
              ],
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
        final end = (offset + linesPerPage).clamp(0, lines.length);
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
          PopupMenuButton<String>(
            tooltip: 'تنظیمات صفحه کتاب',
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'border') _chooseBorder();
              if (value == 'font') _chooseFont();
              if (value == 'page') _choosePageStyle();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'border', child: ListTile(
                dense: true, leading: Icon(Icons.crop_square), title: Text('کادر صفحه'))),
              PopupMenuItem(value: 'font', child: ListTile(
                dense: true, leading: Icon(Icons.text_fields), title: Text('انتخاب فونت (۱۰ مدل)'))),
              PopupMenuItem(value: 'page', child: ListTile(
                dense: true, leading: Icon(Icons.palette_outlined), title: Text('طرح و رنگ صفحه'))),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(child: Text(_saving ? 'در حال ذخیره...' : (_dirty ? 'ذخیره‌نشده' : 'ذخیره شد'),
              style: const TextStyle(fontSize: 12))),
          ),
          TextButton(onPressed: _finish, child: const Text('پایان')),
        ],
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
}).hasMatch(next.text)) {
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
      title: const Text('خودت بنویس'),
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
      await _saveBooks();
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('دنیای رنگی من'), centerTitle: true,
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'خروج مدیر',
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
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_stories, color: Colors.white, size: 34),
                    SizedBox(height: 12),
                    Text('دنیای رنگی من', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('کتابخانه و دنیای نوشته‌ها', style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
                title: const Text('کتابخانه'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.rate_review_outlined),
                title: const Text('نظرات و پیشنهادات'),
                onTap: () { Navigator.pop(context); _sendFeedback(); },
              ),
              ListTile(
                leading: const Icon(Icons.edit_document),
                title: const Text('خودت بنویس'),
                subtitle: const Text('ارسال کتاب برای بررسی و انتشار'),
                onTap: () { Navigator.pop(context); _writeBookSubmission(); },
              ),
              ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: const Text('پیگیری ارسال‌ها'),
                onTap: () { Navigator.pop(context); _mySubmissions(); },
              ),
              const Divider(),
              if (!isAdmin)
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('ورود مدیر'),
                  subtitle: const Text('بخش مدیریت فقط برای مدیر'),
                  onTap: () {
                    Navigator.pop(context);
                    _adminLogin();
                  },
                ),
              if (isAdmin) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('مدیریت (فقط مدیر)', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7656A5))),
                ),
                ListTile(
                  leading: const Icon(Icons.inbox_outlined),
                  title: const Text('بررسی نوشته‌های کاربران'),
                  onTap: () { Navigator.pop(context); _reviewSubmissions(); },
                ),
                ListTile(
                  leading: const Icon(Icons.add_box_outlined),
                  title: const Text('افزودن کتاب'),
                  onTap: () {
                    Navigator.pop(context);
                    _editBook();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: const Text('ویرایش کتاب‌ها و ظاهرشان'),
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
                  leading: const Icon(Icons.library_add_check_outlined),
                  title: const Text('مدیریت فصل‌ها و متن کتاب'),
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
                  leading: const Icon(Icons.logout),
                  title: const Text('خروج از مدیریت'),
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
      floatingActionButton: isAdmin ? FloatingActionButton.extended(
        onPressed: () => _editBook(), icon: const Icon(Icons.add), label: const Text('افزودن کتاب'),
      ) : null,
      body: loading ? const Center(child: CircularProgressIndicator()) :
        books.isEmpty ? const Center(child: Text('هنوز کتابی اضافه نشده است.')) :
        ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFE9DDF7), Color(0xFFF9E8EF)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('کتابخانه من', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text('کتاب‌هایت را بنویس، ویرایش کن و با دیگران به اشتراک بگذار.'),
            ]),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              alignment: WrapAlignment.start,
              spacing: 18,
              runSpacing: 22,
              children: [
                for (final book in books)
                  SizedBox(
                    width: 150,
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => BookPage(book: book, isAdmin: isAdmin, onChanged: _saveBooks),
                          )).then((_) { if (mounted) setState(() {}); }),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                right: -5,
                                top: 5,
                                child: Container(
                                  width: 136,
                                  height: 185,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFEFC),
                                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(4), left: Radius.circular(10)),
                                    border: Border.all(color: const Color(0xFFE7DFE8)),
                                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4, offset: const Offset(2, 2))],
                                  ),
                                ),
                              ),
                              Container(
                                width: 136,
                                height: 190,
                                decoration: BoxDecoration(
                                  color: _coverColor(book.coverStyle),
                                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(5), left: Radius.circular(13)),
                                  gradient: book.coverImageBase64 == null ? LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [_coverColor(book.coverStyle).withOpacity(0.96), _coverColor(book.coverStyle)]) : null,
                                  image: book.coverImageBase64 == null ? null : DecorationImage(
                                    image: MemoryImage(base64Decode(book.coverImageBase64!)), fit: BoxFit.cover,
                                    colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.28), BlendMode.darken),
                                  ),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withOpacity(0.20), blurRadius: 9, offset: const Offset(3, 5)),
                                    const BoxShadow(color: Colors.white24, blurRadius: 1, offset: Offset(-2, 0)),
                                  ],
                                  border: Border.all(color: Colors.white.withOpacity(0.35), width: 1),
                                ),
                                child: Row(children: [
                                  Container(width: 9, decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.13),
                                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                                  )),
                                  Expanded(child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                      Icon(book.coverStyle == 'floral' ? Icons.local_florist : Icons.auto_stories, color: Colors.white.withOpacity(0.82), size: 28),
                                      const SizedBox(height: 15),
                                      Text(book.title, textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: Colors.white, fontSize: 15, height: 1.5, fontWeight: FontWeight.bold, fontFamily: _bookFontFamily(book.fontStyle))),
                                      const Spacer(),
                                      if (book.author.isNotEmpty)
                                        Text(book.author, maxLines: 1, overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white70, fontSize: 10)),
                                    ]),
                                  )),
                                ]),
                              ),
                              if (isAdmin)
                                Positioned(top: 4, left: 4, child: Material(
                                  color: Colors.white.withOpacity(0.94),
                                  shape: const CircleBorder(),
                                  child: PopupMenuButton<String>(
                                    padding: EdgeInsets.zero,
                                    iconSize: 19,
                                    onSelected: (v) { if (v == 'edit') _editBook(book: book); if (v == 'delete') _deleteBook(book); },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'edit', child: Text('ویرایش کتاب')),
                                      PopupMenuItem(value: 'delete', child: Text('حذف کتاب')),
                                    ],
                                  ),
                                )),
                            ],
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(book.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text('${book.chapters.length} فصل',
                          style: const TextStyle(color: Colors.black54, fontSize: 11)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (!isAdmin) const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('برای مدیریت کتاب‌ها، از علامت قفل بالای صفحه وارد بخش مدیر شو.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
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
        final end = (offset + linesPerPage).clamp(0, lines.length);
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
          PopupMenuButton<String>(
            tooltip: 'تنظیمات صفحه کتاب',
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'border') _chooseBorder();
              if (value == 'font') _chooseFont();
              if (value == 'page') _choosePageStyle();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'border', child: ListTile(
                dense: true, leading: Icon(Icons.crop_square), title: Text('کادر صفحه'))),
              PopupMenuItem(value: 'font', child: ListTile(
                dense: true, leading: Icon(Icons.text_fields), title: Text('انتخاب فونت (۱۰ مدل)'))),
              PopupMenuItem(value: 'page', child: ListTile(
                dense: true, leading: Icon(Icons.palette_outlined), title: Text('طرح و رنگ صفحه'))),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(child: Text(_saving ? 'در حال ذخیره...' : (_dirty ? 'ذخیره‌نشده' : 'ذخیره شد'),
              style: const TextStyle(fontSize: 12))),
          ),
          TextButton(onPressed: _finish, child: const Text('پایان')),
        ],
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