import 'package:flutter/material.dart';

void main() {
  runApp(const DonyaRangiManApp());
}

class DonyaRangiManApp extends StatelessWidget {
  const DonyaRangiManApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'دنیای رنگی من',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7656A5)),
        useMaterial3: true,
      ),
      home: const LibraryPage(),
    );
  }
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final List<String> books = ['کتاب اول من'];

  Future<void> addBook() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('کتاب جدید'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'نام کتاب'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('ایجاد'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null && name.isNotEmpty) {
      setState(() => books.add(name));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('دنیای رنگی من'),
          centerTitle: true,
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: books.length,
          itemBuilder: (context, index) => Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: Text(books[index]),
              subtitle: const Text('کتاب‌های من'),
              trailing: const Icon(Icons.chevron_left),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: addBook,
          icon: const Icon(Icons.add),
          label: const Text('کتاب جدید'),
        ),
      ),
    );
  }
}
