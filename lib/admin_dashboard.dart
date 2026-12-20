import 'package:flutter/material.dart';

const _purple = Color(0xFF5125A8);
const _purpleLight = Color(0xFFECE5FA);
const _gold = Color(0xFFFFD778);
const _ink = Color(0xFF24164A);

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({
    super.key,
    required this.bookTitles,
    required this.onAddBook,
    required this.onEditBooks,
    required this.onManageChapters,
    required this.onReviewSubmissions,
    required this.onChangePassword,
    required this.onOpenOwnerPanel,
    required this.onOpenSection,
  });

  final List<String> bookTitles;
  final VoidCallback onAddBook;
  final VoidCallback onEditBooks;
  final VoidCallback onManageChapters;
  final VoidCallback onReviewSubmissions;
  final VoidCallback onChangePassword;
  final VoidCallback onOpenOwnerPanel;
  final ValueChanged<String> onOpenSection;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFCFF),
        appBar: AppBar(
          backgroundColor: _purple,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text('دنیای رنگی من', style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              tooltip: 'پنل مالک و سازنده',
              onPressed: onOpenOwnerPanel,
              icon: const Icon(Icons.workspace_premium, color: _gold, size: 29),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _welcomeBanner(),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                _dashboardCard(context, Icons.groups_rounded, 'کاربران', 'مدیریت کاربران', const Color(0xFFECE4FC), () => onOpenSection('کاربران')),
                _dashboardCard(context, Icons.menu_book_rounded, 'مدیریت کتاب‌ها', 'افزودن و ویرایش کتاب', const Color(0xFFE6EDFF), onEditBooks),
                _dashboardCard(context, Icons.monetization_on_rounded, 'فروش و درآمد', 'گزارش فروش', const Color(0xFFFFF0D9), () => onOpenSection('فروش و درآمد')),
                _dashboardCard(context, Icons.bookmark_rounded, 'مدیریت فصل‌ها', 'فصل‌ها و متن کتاب', const Color(0xFFE8E9FF), onManageChapters),
                _dashboardCard(context, Icons.forum_rounded, 'پیام‌ها و پشتیبانی', 'نظرات و درخواست‌ها', const Color(0xFFEDE8FF), onReviewSubmissions),
                _dashboardCard(context, Icons.palette_rounded, 'تنظیمات ظاهری', 'رنگ و ظاهر برنامه', const Color(0xFFEAF1ED), () => onOpenSection('تنظیمات ظاهری')),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: Text('کتاب‌های شما', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _ink))),
                TextButton(onPressed: onEditBooks, child: const Text('مشاهده همه')),
              ],
            ),
            if (bookTitles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text('هنوز کتابی اضافه نشده است.', textAlign: TextAlign.center),
              )
            else
              SizedBox(
                height: 154,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: bookTitles.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => Container(
                    width: 116,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF7652C6), Color(0xFF42208E)], begin: Alignment.topRight, end: Alignment.bottomLeft),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 34),
                        const SizedBox(height: 12),
                        Text(bookTitles[index], maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: OutlinedButton.icon(onPressed: onEditBooks, icon: const Icon(Icons.edit), label: const Text('ویرایش'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton.icon(onPressed: onAddBook, icon: const Icon(Icons.add), label: const Text('افزودن کتاب'))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _welcomeBanner() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFFFF1D9), Color(0xFFFFF8E9)]),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFF3DFB9)),
    ),
    child: const Row(
      children: [
        Icon(Icons.menu_book_rounded, color: _purple, size: 38),
        SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('به پنل مدیریت کتابخانه خوش آمدید', style: TextStyle(fontWeight: FontWeight.bold, color: _ink)),
          SizedBox(height: 5),
          Text('از این بخش می‌توانید کتاب‌ها و تنظیمات مرتبط را مدیریت کنید.', style: TextStyle(fontSize: 12, color: _ink)),
        ])),
        Icon(Icons.eco_rounded, color: Color(0xFF86A66A), size: 30),
      ],
    ),
  );

  Widget _dashboardCard(BuildContext context, IconData icon, String title, String subtitle, Color color, VoidCallback onTap) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: _purple, size: 31),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: _ink)),
                const SizedBox(height: 3),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: _ink)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class OwnerControlPanelPage extends StatelessWidget {
  const OwnerControlPanelPage({
    super.key,
    required this.onChangePassword,
    required this.onOpenSection,
  });

  final VoidCallback onChangePassword;
  final ValueChanged<String> onOpenSection;

  @override
  Widget build(BuildContext context) {
    const entries = [
      (Icons.manage_accounts_rounded, 'مدیریت مدیران', 'افزودن و مدیریت دسترسی مدیران'),
      (Icons.security_rounded, 'امنیت و رمزها', 'تغییر رمز ورود و مدیریت دسترسی‌ها'),
      (Icons.cloud_upload_rounded, 'پشتیبان‌گیری', 'ذخیره نسخه پشتیبان اطلاعات برنامه'),
      (Icons.history_rounded, 'بازیابی اطلاعات', 'بازیابی اطلاعات از نسخه پشتیبان'),
      (Icons.bug_report_rounded, 'گزارش خطاها', 'مشاهده و بررسی خطاهای برنامه'),
      (Icons.rocket_launch_rounded, 'مدیریت نسخه‌ها', 'مدیریت و انتشار نسخه‌های جدید'),
      (Icons.settings_rounded, 'تنظیمات اصلی', 'تنظیمات کلی برنامه و امکانات پیشرفته'),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFCFF),
        appBar: AppBar(
          backgroundColor: _purple,
          foregroundColor: Colors.white,
          title: const Text('پنل مالک و سازنده'),
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFFF0D3), Color(0xFFFFF8E9)]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(children: [
                Icon(Icons.lock_rounded, color: Color(0xFF8A4D16), size: 34),
                SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('این پنل فقط برای مالک و سازنده برنامه است.', style: TextStyle(fontWeight: FontWeight.bold, color: _ink)),
                  SizedBox(height: 4),
                  Text('امکانات پیشرفته و تنظیمات اصلی برنامه در این بخش قرار دارند.', style: TextStyle(fontSize: 11, color: _ink)),
                ])),
              ]),
            ),
            const SizedBox(height: 14),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Material(
                  color: const Color(0xFFF8F4FF),
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    leading: CircleAvatar(backgroundColor: _purpleLight, child: Icon(entry.$1, color: _purple)),
                    title: Text(entry.$2, style: const TextStyle(fontWeight: FontWeight.bold, color: _ink)),
                    subtitle: Text(entry.$3, style: const TextStyle(fontSize: 11)),
                    trailing: const Icon(Icons.chevron_left, color: _purple),
                    onTap: entry.$2 == 'امنیت و رمزها' ? onChangePassword : () => onOpenSection(entry.$2),
                  ),
                ),
              ),
            const SizedBox(height: 4),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.logout),
                label: const Text('خروج از پنل'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class ManagementSectionPage extends StatelessWidget {
  const ManagementSectionPage({
    super.key,
    required this.title,
    required this.bookCount,
    required this.onChangePassword,
  });

  final String title;
  final int bookCount;
  final VoidCallback onChangePassword;

  String get _description {
    switch (title) {
      case 'کاربران':
      case 'مدیریت کاربران':
        return 'در نسخه فعلی ورود و حساب کاربری مستقل برای خوانندگان فعال نشده است؛ بنابراین هنوز فهرست کاربران و مدیریت دسترسی آن‌ها وجود ندارد.';
      case 'فروش و درآمد':
        return 'در نسخه فعلی پرداخت آنلاین و ثبت فروش فعال نشده است. پس از اضافه شدن درگاه پرداخت، گزارش درآمد در همین بخش نمایش داده می‌شود.';
      case 'تنظیمات ظاهری':
        return 'مدیریت رنگ‌ها و ظاهر صفحات هنوز به تنظیمات قابل تغییر متصل نشده است. ظاهر فعلی برنامه بدون تغییر باقی می‌ماند.';
      case 'مدیریت مدیران':
        return 'در حال حاضر فقط رمز مدیر اصلی پشتیبانی می‌شود و افزودن چند مدیر با سطح دسترسی جداگانه هنوز پیاده‌سازی نشده است.';
      case 'پشتیبان‌گیری':
        return 'این نسخه هنوز خروجی فایل پشتیبان و ذخیره امن آن خارج از برنامه را ندارد. برای جلوگیری از حذف ناخواسته اطلاعات، گزینه پشتیبان‌گیری غیرفعال است.';
      case 'بازیابی اطلاعات':
        return 'تا زمانی که فایل پشتیبان معتبر ساخته نشده باشد، بازیابی اطلاعات قابل انجام نیست.';
      case 'گزارش خطاها':
        return 'ثبت و ارسال خودکار گزارش خطا در نسخه فعلی فعال نیست.';
      case 'مدیریت نسخه‌ها':
        return 'نسخه نصب‌شده برنامه: 1.0.0. ساخت و انتشار نسخه جدید از طریق مخزن پروژه انجام می‌شود.';
      case 'تنظیمات اصلی':
        return 'تنظیمات پایه برنامه در این نسخه محدود است. رمز مدیر را می‌توان از بخش امنیت و رمزها تغییر داد.';
      default:
        return 'اطلاعات این بخش در نسخه فعلی برنامه موجود نیست.';
    }
  }

  bool get _hasAction => title == 'امنیت و رمزها';

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFFFFCFF),
      appBar: AppBar(
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _purpleLight,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded, color: _purple, size: 32),
              const SizedBox(width: 12),
              Expanded(child: Text(_description, style: const TextStyle(height: 1.8, color: _ink))),
            ]),
          ),
          const SizedBox(height: 16),
          if (title == 'مدیریت کتاب‌ها' || title == 'مدیریت فصل‌ها')
            Card(
              child: ListTile(
                leading: const Icon(Icons.menu_book_rounded, color: _purple),
                title: const Text('کتاب‌های ثبت‌شده'),
                trailing: Text('$bookCount', style: const TextStyle(fontWeight: FontWeight.bold, color: _purple)),
              ),
            ),
          if (_hasAction)
            FilledButton.icon(
              onPressed: onChangePassword,
              icon: const Icon(Icons.password_rounded),
              label: const Text('تغییر رمز مدیر'),
            ),
        ],
      ),
    ),
  );
}
