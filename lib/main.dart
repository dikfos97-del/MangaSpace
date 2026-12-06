import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const adminEmail = String.fromEnvironment('ADMIN_EMAIL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The app remains usable as a UI prototype without cloud credentials.
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const MangaSpaceApp());
}

class Manga {
  const Manga({
    required this.title,
    required this.description,
    required this.cover,
    required this.genres,
    required this.chapters,
    this.id,
  });

  final String? id;
  final String title;
  final String description;
  final String cover;
  final List<String> genres;
  final int chapters;

  factory Manga.fromMap(Map<String, dynamic> row) {
    final rawGenres = row['genres'];
    return Manga(
      id: row['id']?.toString(),
      title: (row['title'] ?? '').toString(),
      description: (row['description'] ?? '').toString(),
      cover: (row['cover_url'] ?? '').toString(),
      genres: rawGenres is List
          ? rawGenres.map((value) => value.toString()).toList()
          : <String>[],
      chapters: (row['chapter_count'] as num?)?.toInt() ?? 0,
    );
  }
}

const demoManga = [
  Manga(
    title: 'Тень города',
    description: 'Таинственная история о городе, в котором каждую ночь меняются улицы.',
    cover: 'https://images.unsplash.com/photo-1578632767115-351ff675176c?w=700',
    genres: ['Мистика', 'Драма'],
    chapters: 12,
  ),
  Manga(
    title: 'Последний горизонт',
    description: 'Путешествие за пределы известного мира.',
    cover: 'https://images.unsplash.com/photo-1614583225154-5fcdala?auto=format&fit=crop&w=700',
    genres: ['Приключения', 'Фантастика'],
    chapters: 8,
  ),
  Manga(
    title: 'Красная линия',
    description: 'История о выборе, который меняет всё.',
    cover: 'https://images.unsplash.com/photo-1612036782180-6f0b6cd846fe?w=700',
    genres: ['Экшен', 'Драма'],
    chapters: 5,
  ),
];

class MangaSpaceApp extends StatelessWidget {
  const MangaSpaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF090909);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MangaSpace',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          surface: Color(0xFF141414),
          primary: Colors.white,
          secondary: Color(0xFFBDBDBD),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF151515),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF171717),
          hintStyle: const TextStyle(color: Colors.white38),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        useMaterial3: true,
      ),
      home: const LibraryScreen(),
    );
  }
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int tab = 0;
  String query = '';
  final Set<String> favorites = {};
  List<Manga> catalog = demoManga;
  bool loadingCatalog = false;
  String? catalogError;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) return;
    setState(() {
      loadingCatalog = true;
      catalogError = null;
    });
    try {
      final rows = await Supabase.instance.client
          .from('manga')
          .select('id,title,description,cover_url,genres,chapter_count')
          .eq('is_published', true)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        catalog = (rows as List)
            .map((row) => Manga.fromMap(Map<String, dynamic>.from(row)))
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => catalogError = 'Не удалось загрузить каталог из облака.');
    } finally {
      if (mounted) setState(() => loadingCatalog = false);
    }
  }

  List<Manga> get visible {
    final source = tab == 1
        ? catalog.where((m) => favorites.contains(m.title)).toList()
        : catalog;
    return source
        .where((m) => m.title.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MangaSpace',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        actions: [
          IconButton(
            tooltip: 'Панель администратора',
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminScreen()));
              if (mounted) await _loadCatalog();
            },
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: const InputDecoration(
                  hintText: 'Поиск манги...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  _TabPill(label: 'Каталог', selected: tab == 0,
                      onTap: () => setState(() => tab = 0)),
                  const SizedBox(width: 8),
                  _TabPill(label: 'Избранное', selected: tab == 1,
                      onTap: () => setState(() => tab = 1)),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 22, 18, 12),
              child: Text('Твоя библиотека',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
            ),
            if (catalogError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(catalogError!, style: const TextStyle(color: Colors.orangeAccent)),
              ),
            Expanded(
              child: loadingCatalog
                  ? const Center(child: CircularProgressIndicator())
                  : visible.isEmpty
                      ? const Center(child: Text('Здесь пока ничего нет'))
                      : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 210,
                        mainAxisSpacing: 18,
                        crossAxisSpacing: 14,
                        childAspectRatio: .59,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final manga = visible[index];
                        return MangaCard(
                          manga: manga,
                          isFavorite: favorites.contains(manga.title),
                          onFavorite: () => setState(() {
                            if (!favorites.add(manga.title)) {
                              favorites.remove(manga.title);
                            }
                          }),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(30),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? Colors.white : const Color(0xFF191919),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(label, style: TextStyle(
        color: selected ? Colors.black : Colors.white70,
        fontWeight: FontWeight.w600,
      )),
    ),
  );
}

class MangaCard extends StatelessWidget {
  const MangaCard({super.key, required this.manga, required this.isFavorite,
    required this.onFavorite});
  final Manga manga;
  final bool isFavorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: () => Navigator.push(context,
      MaterialPageRoute(builder: (_) => MangaDetailsScreen(manga: manga))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(manga.cover, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF222222),
                    child: const Icon(Icons.menu_book, size: 44, color: Colors.white38),
                  )),
              ),
              Positioned(
                right: 7, top: 7,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onFavorite,
                    icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.redAccent : Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        Text(manga.title, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 3),
        Text('${manga.chapters} глав • ${manga.genres.first}',
          style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ],
    ),
  );
}

class MangaDetailsScreen extends StatelessWidget {
  const MangaDetailsScreen({super.key, required this.manga});
  final Manga manga;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(manga.title)),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(manga.cover, height: 260, width: 180,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                height: 260, child: Icon(Icons.menu_book, size: 70))),
          ),
        ),
        const SizedBox(height: 20),
        Text(manga.title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(manga.description, style: const TextStyle(color: Colors.white70, height: 1.5)),
        const SizedBox(height: 22),
        const Text('Главы', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...List.generate(manga.chapters, (i) => Card(
          child: ListTile(
            title: Text('Глава ${i + 1}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => ReaderScreen(title: manga.title, chapter: i + 1))),
          ),
        )),
      ],
    ),
  );
}

class ReaderScreen extends StatelessWidget {
  const ReaderScreen({super.key, required this.title, required this.chapter});
  final String title;
  final int chapter;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('$title • Глава $chapter')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Здесь будет отображаться страница манги. После подключения облачного хранилища страницы будут загружаться автоматически.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, height: 1.5),
        ),
      ),
    ),
  );
}


class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final configured = supabaseUrl.isNotEmpty &&
        supabaseAnonKey.isNotEmpty &&
        adminEmail.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Вход администратора')),
      body: configured
          ? const AdminLoginForm()
          : const _AdminSetupNotice(),
    );
  }
}

class _AdminSetupNotice extends StatelessWidget {
  const _AdminSetupNotice();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.cloud_off_outlined, size: 48, color: Colors.white54),
          SizedBox(height: 16),
          Text('Нужно подключить авторизацию',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center),
          SizedBox(height: 10),
          Text(
            'Экран входа готов, но для реального входа нужен проект Supabase и адрес электронной почты администратора. Логин pampam192 будет использоваться в приложении; пароль задаётся в Supabase и не хранится в коде.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, height: 1.5),
          ),
        ],
      ),
    ),
  );
}

class AdminLoginForm extends StatefulWidget {
  const AdminLoginForm({super.key});

  @override
  State<AdminLoginForm> createState() => _AdminLoginFormState();
}

class _AdminLoginFormState extends State<AdminLoginForm> {
  final usernameController = TextEditingController(text: 'pampam192');
  final passwordController = TextEditingController();
  bool obscure = true;
  bool loading = false;
  String? error;

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> signIn() async {
    if (usernameController.text.trim() != 'pampam192') {
      setState(() => error = 'Неверный логин или пароль.');
      return;
    }
    if (passwordController.text.isEmpty) {
      setState(() => error = 'Введите пароль.');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: adminEmail,
        password: passwordController.text,
      );
      final isAdmin = await Supabase.instance.client
          .rpc('is_mangaspace_admin');
      if (isAdmin != true) {
        await Supabase.instance.client.auth.signOut();
        if (mounted) {
          setState(() => error = 'У этой учётной записи нет прав администратора.');
        }
        return;
      }
      if (!mounted) return;
      Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => const AdminDashboard()));
    } on AuthException {
      if (mounted) setState(() => error = 'Не удалось войти. Проверьте пароль и настройки администратора.');
    } catch (_) {
      if (mounted) setState(() => error = 'Ошибка соединения. Попробуйте позже.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_outline, size: 52, color: Colors.white70),
            const SizedBox(height: 18),
            const Text('MangaSpace Admin',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Войди, чтобы управлять публикациями',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54)),
            const SizedBox(height: 28),
            TextField(
              controller: usernameController,
              decoration: const InputDecoration(
                labelText: 'Логин',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passwordController,
              obscureText: obscure,
              onSubmitted: (_) => loading ? null : signIn(),
              decoration: InputDecoration(
                labelText: 'Пароль',
                prefixIcon: const Icon(Icons.key_outlined),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: loading ? null : signIn,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: loading
                  ? const SizedBox(height: 19, width: 19,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Войти', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    ),
  );
}

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  Future<void> signOut(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Панель администратора'),
      actions: [
        IconButton(
          tooltip: 'Выйти',
          onPressed: () => signOut(context),
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Icon(Icons.admin_panel_settings_outlined, size: 48),
        const SizedBox(height: 14),
        const Text('Управление библиотекой',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
          'Ты вошёл как администратор. Следующий этап — подключить загрузку обложек, глав и страниц к облачному хранилищу.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, height: 1.5)),
        const SizedBox(height: 24),
        _AdminAction(icon: Icons.add_box_outlined, title: 'Добавить мангу',
          subtitle: 'Название, описание, жанры и загрузка обложки с устройства',
          onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddMangaScreen()))),
        const _AdminAction(icon: Icons.library_add_outlined, title: 'Добавить главу',
          subtitle: 'Создать главу и загрузить страницы'),
        const _AdminAction(icon: Icons.edit_outlined, title: 'Управление публикациями',
          subtitle: 'Редактировать или снять мангу с публикации'),
      ],
    ),
  );
}

class _AdminAction extends StatelessWidget {
  const _AdminAction({required this.icon, required this.title, required this.subtitle,
    this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white38),
      onTap: onTap,
    ),
  );
}


class AddMangaScreen extends StatefulWidget {
  const AddMangaScreen({super.key});

  @override
  State<AddMangaScreen> createState() => _AddMangaScreenState();
}

class _AddMangaScreenState extends State<AddMangaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _genres = TextEditingController();
  PlatformFile? _coverFile;
  Uint8List? _coverBytes;
  bool _saving = false;
  bool _pickingCover = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _genres.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    setState(() {
      _pickingCover = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        setState(() => _error = 'Не удалось прочитать изображение. Попробуй выбрать файл ещё раз.');
        return;
      }
      if (bytes.length > 10 * 1024 * 1024) {
        setState(() => _error = 'Размер обложки не должен превышать 10 МБ.');
        return;
      }
      setState(() {
        _coverFile = file;
        _coverBytes = bytes;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Не удалось открыть файл: $e');
    } finally {
      if (mounted) setState(() => _pickingCover = false);
    }
  }

  String _contentType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  Future<String> _uploadCover() async {
    final file = _coverFile!;
    final bytes = _coverBytes!;
    final extension = file.extension?.toLowerCase() ?? 'jpg';
    final safeExtension = ['jpg', 'jpeg', 'png', 'webp'].contains(extension)
        ? extension
        : 'jpg';
    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
    final path = 'covers/$fileName';
    final storage = Supabase.instance.client.storage.from('manga-covers');
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        contentType: _contentType(file.name),
        upsert: false,
      ),
    );
    return storage.getPublicUrl(path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_coverFile == null || _coverBytes == null) {
      setState(() => _error = 'Сначала выбери изображение обложки.');
      return;
    }
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      setState(() => _error = 'Supabase не настроен в этой сборке приложения.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final genres = _genres.text
          .split(',')
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList();

      final coverUrl = await _uploadCover();

      await Supabase.instance.client.from('manga').insert({
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'cover_url': coverUrl,
        'genres': genres,
        'is_published': true,
        'chapter_count': 0,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Манга успешно добавлена в каталог.')),
      );
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) {
        setState(() => _error = 'Ошибка базы данных: ${e.message}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Не удалось добавить мангу. Проверь подключение и права администратора.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Заполни это поле.' : null;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Добавить мангу')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Новая публикация',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Заполни информацию. После сохранения опубликованная манга появится в общем каталоге.',
                style: TextStyle(color: Colors.white60, height: 1.45),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _title,
                validator: _required,
                decoration: const InputDecoration(
                  labelText: 'Название манги',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _description,
                validator: _required,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Описание',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _genres,
                validator: _required,
                decoration: const InputDecoration(
                  labelText: 'Жанры',
                  hintText: 'Экшен, Фэнтези, Драма',
                  helperText: 'Разделяй жанры запятыми',
                ),
              ),
              const SizedBox(height: 14),
              const Text('Обложка манги',
                style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 116,
                    height: 160,
                    decoration: BoxDecoration(
                      color: const Color(0xFF202020),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _coverBytes == null
                        ? const Icon(Icons.image_outlined, size: 42, color: Colors.white38)
                        : Image.memory(_coverBytes!, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        OutlinedButton.icon(
                          onPressed: (_saving || _pickingCover) ? null : _pickCover,
                          icon: _pickingCover
                              ? const SizedBox(width: 16, height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.upload_file),
                          label: Text(_pickingCover ? 'Открываю...' : 'Выбрать изображение'),
                        ),
                        if (_coverFile != null) ...[
                          const SizedBox(height: 6),
                          Text(_coverFile!.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          Text('${(_coverBytes!.length / 1024 / 1024).toStringAsFixed(2)} МБ',
                            style: const TextStyle(color: Colors.white38, fontSize: 12)),
                          TextButton.icon(
                            onPressed: _saving ? null : () => setState(() {
                              _coverFile = null;
                              _coverBytes = null;
                            }),
                            icon: const Icon(Icons.close, size: 16),
                            label: const Text('Убрать'),
                          ),
                        ] else
                          const Text('JPG, PNG или WebP. Максимум 10 МБ.',
                            style: TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Сохраняю...' : 'Сохранить мангу'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
