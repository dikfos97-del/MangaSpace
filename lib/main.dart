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
  });

  final String title;
  final String description;
  final String cover;
  final List<String> genres;
  final int chapters;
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

  List<Manga> get visible {
    final source = tab == 1
        ? demoManga.where((m) => favorites.contains(m.title)).toList()
        : demoManga;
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
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AdminScreen())),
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
            Expanded(
              child: visible.isEmpty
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
        const _AdminAction(icon: Icons.add_box_outlined, title: 'Добавить мангу',
          subtitle: 'Название, описание, жанры и обложка'),
        const _AdminAction(icon: Icons.library_add_outlined, title: 'Добавить главу',
          subtitle: 'Создать главу и загрузить страницы'),
        const _AdminAction(icon: Icons.edit_outlined, title: 'Управление публикациями',
          subtitle: 'Редактировать или снять мангу с публикации'),
      ],
    ),
  );
}

class _AdminAction extends StatelessWidget {
  const _AdminAction({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white38),
    ),
  );
}
