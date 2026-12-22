import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

const url = 'https://bioatrlzjhlmdviarxav.supabase.co';
const anonKey = 'sb_publishable_vj_H1YOVDzmheQHRzXjOVw_jBKOdi2q';
const appVersion = 1; // har naye release me badhao
const green = Color(0xFF0F5C4D);
const gold = Color(0xFFF2A900);
const bg = Color(0xFFF6F8F5);
const mb50 = 50 * 1024 * 1024;
const cats = ['Games', 'Tools', 'Social', 'Education', 'Entertainment', 'Other'];

final tick = ValueNotifier<int>(0);
bool isAdmin = false;
SupabaseClient get db => Supabase.instance.client;
final messenger = GlobalKey<ScaffoldMessengerState>();
void say(String m) => messenger.currentState?.showSnackBar(SnackBar(content: Text(m)));
String link(String p) => db.storage.from('files').getPublicUrl(p);
Future<void> openUrl(String u) => launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
String ext(String n) => n.contains('.') ? n.split('.').last.toLowerCase() : 'bin';
String ctype(String e) =>
    const {
      'png': 'image/png', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'webp': 'image/webp',
      'mp4': 'video/mp4', 'webm': 'video/webm', 'mov': 'video/quicktime', 'mkv': 'video/x-matroska',
      'apk': 'application/vnd.android.package-archive',
    }[e] ?? 'application/octet-stream';

Future<void> download(Map a) async {
  try {
    await db.rpc('count_download', params: {'p_id': a['id']});
  } catch (_) {}
  await openUrl(link(a['apk_path']));
}

Widget avatar(Map? p, double s) {
  final path = p?['avatar_path'];
  final n = (p?['name'] ?? '?').toString();
  return CircleAvatar(
    radius: s / 2,
    backgroundColor: green,
    backgroundImage: path == null ? null : NetworkImage(link(path)),
    child: path == null
        ? Text(n.isEmpty ? '?' : n[0].toUpperCase(), style: TextStyle(color: Colors.white, fontSize: s / 2.2))
        : null,
  );
}

Widget appIcon(Map a, double s) => ClipRRect(
      borderRadius: BorderRadius.circular(s * 0.24),
      child: Image.network(link(a['icon_path']), width: s, height: s, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(width: s, height: s, color: Colors.black12, child: const Icon(Icons.apps))),
    );

Widget starRow(num v, {double size = 16}) => Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++) Icon(i <= v.round() ? Icons.star : Icons.star_border, size: size, color: gold),
    ]);

Widget appTile(BuildContext c, Map a, {int? rank}) {
  final owner = a['profiles'] as Map?;
  return GestureDetector(
    onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => Detail(Map<String, dynamic>.from(a)))),
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        if (rank != null)
          SizedBox(width: 28, child: Text('$rank', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: rank <= 3 ? gold : Colors.black45))),
        appIcon(a, 56),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a['name'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text(owner?['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            Row(children: [
              const Icon(Icons.star, size: 14, color: gold),
              Text(' ${a['rating_count'] == 0 ? '-' : a['rating_avg']}  •  ${a['downloads']} downloads', style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ]),
        ),
        FilledButton(
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
          onPressed: () => download(a),
          child: const Text('Download'),
        ),
      ]),
    ),
  );
}

Future<void> askNewPassword(BuildContext c) async {
  final t = TextEditingController();
  await showDialog(
    context: c,
    barrierDismissible: false,
    builder: (d) => AlertDialog(
      title: const Text('Naya password set karo'),
      content: TextField(controller: t, obscureText: true, decoration: const InputDecoration(hintText: 'Kam se kam 6 akshar')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Abhi nahi')),
        FilledButton(
          onPressed: () async {
            if (t.text.length < 6) return say('Password kam se kam 6 akshar ka ho');
            try {
              await db.auth.updateUser(UserAttributes(password: t.text));
              say('Password badal gaya');
              if (d.mounted) Navigator.pop(d);
            } on AuthException catch (e) {
              say(e.message);
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: url, anonKey: anonKey);
  runApp(MaterialApp(
    title: 'Khula Store',
    scaffoldMessengerKey: messenger,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green, secondary: gold),
      scaffoldBackgroundColor: bg,
      appBarTheme: const AppBarTheme(backgroundColor: bg, elevation: 0, scrolledUnderElevation: 0),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: const StadiumBorder())),
    ),
    home: const Shell(),
  ));
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;

  @override
  void initState() {
    super.initState();
    loadAdmin();
    db.auth.onAuthStateChange.listen((_) => loadAdmin());
    WidgetsBinding.instance.addPostFrameCallback((_) => checkUpdate());
  }

  Future<void> loadAdmin() async {
    try {
      final r = await db.rpc('is_admin');
      isAdmin = r == true;
    } catch (_) {
      isAdmin = false;
    }
    if (mounted) setState(() {});
  }

  Future<void> checkUpdate() async {
    try {
      final r = await db.from('store_config').select().maybeSingle();
      if (r == null || (r['latest_version'] as int) <= appVersion || !mounted) return;
      showDialog(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Naya update aaya hai'),
          content: Text((r['notes'] ?? 'Khula Store ka naya version available hai.').toString()),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('Baad me')),
            FilledButton(
              onPressed: () {
                if (r['apk_url'] != null) openUrl(r['apk_url']);
              },
              child: const Text('Update karo'),
            ),
          ],
        ),
      );
    } catch (_) {}
  }

  Future<void> startUpload() async {
    if (db.auth.currentUser == null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthPage()));
    }
    if (db.auth.currentUser != null && mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const Upload()));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: IndexedStack(index: i, children: const [HomeTab(), HomeTab(top: true), ProfileTab()])),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: gold,
          foregroundColor: Colors.black,
          icon: const Icon(Icons.add),
          label: const Text('App daalo', style: TextStyle(fontWeight: FontWeight.w700)),
          onPressed: startUpload,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (v) => setState(() => i = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Top'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      );
}

class HomeTab extends StatefulWidget {
  final bool top;
  const HomeTab({super.key, this.top = false});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  List<Map<String, dynamic>> apps = [];
  String query = '', cat = 'Sab';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
    tick.addListener(load);
  }

  @override
  void dispose() {
    tick.removeListener(load);
    super.dispose();
  }

  Future<void> load() async {
    try {
      final q = db.from('apps').select('*, profiles(name,avatar_path)').eq('status', 'live');
      final r = await (widget.top
          ? q.order('downloads', ascending: false).order('created_at', ascending: false)
          : q.order('created_at', ascending: false));
      if (mounted) setState(() { apps = r; loading = false; });
    } catch (e) {
      if (mounted) setState(() => loading = false);
      say('List load nahi hui. Internet check karo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = apps.where((a) => (cat == 'Sab' || a['category'] == cat) && a['name'].toString().toLowerCase().contains(query)).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(widget.top ? 'Top apps' : 'Khula Store', style: const TextStyle(fontWeight: FontWeight.w800, color: green, fontSize: 26)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: TextField(
          onChanged: (v) => setState(() => query = v.toLowerCase()),
          decoration: InputDecoration(
            hintText: 'App khojo',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
          ),
        ),
      ),
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final c in ['Sab', ...cats])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(c),
                selected: cat == c,
                selectedColor: green,
                showCheckmark: false,
                labelStyle: TextStyle(color: cat == c ? Colors.white : Colors.black87),
                onSelected: (_) => setState(() => cat = c),
              ),
            ),
        ]),
      ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: load,
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 90), children: [
                  if (shown.isEmpty)
                    const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('Abhi koi app nahi.\nNeeche khinch kar refresh karo.', textAlign: TextAlign.center))),
                  for (var k = 0; k < shown.length; k++) appTile(context, shown[k], rank: widget.top ? k + 1 : null),
                ]),
        ),
      ),
    ]);
  }
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: db.auth.onAuthStateChange,
        builder: (context, _) {
          final u = db.auth.currentUser;
          if (u == null) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.account_circle_outlined, size: 80, color: green),
                const SizedBox(height: 12),
                const Text('Apni profile dekhne ke liye login karo'),
                const SizedBox(height: 16),
                FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthPage())), child: const Text('Login / Sign up')),
              ]),
            );
          }
          return ProfileView(key: ValueKey(u.id), uid: u.id, mine: true);
        },
      );
}

class ProfileView extends StatefulWidget {
  final String uid;
  final bool mine;
  const ProfileView({super.key, required this.uid, required this.mine});
  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  Map<String, dynamic>? p;
  List<Map<String, dynamic>> apps = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
    tick.addListener(load);
  }

  @override
  void dispose() {
    tick.removeListener(load);
    super.dispose();
  }

  Future<void> load() async {
    try {
      final pr = await db.from('profiles').select().eq('id', widget.uid).maybeSingle();
      final ap = await db.from('apps').select('*, profiles(name,avatar_path)').eq('owner', widget.uid).eq('status', 'live').order('created_at', ascending: false);
      if (mounted) setState(() { p = pr; apps = ap; loading = false; });
    } catch (_) {
      if (mounted) setState(() => loading = false);
      say('Profile load nahi hui');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final wa = (p?['whatsapp'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: avatar(p, 96)),
        const SizedBox(height: 12),
        Text(p?['name'] ?? 'User', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        Text('${apps.length} app upload ki', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
        if ((p?['bio'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(p!['bio'], textAlign: TextAlign.center)),
        const SizedBox(height: 12),
        if (wa.isNotEmpty)
          Center(child: OutlinedButton.icon(onPressed: () => openUrl('https://wa.me/$wa'), icon: const Icon(Icons.chat), label: Text('WhatsApp: +$wa'))),
        if (widget.mine) ...[
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            OutlinedButton(
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfile(p ?? {})));
                load();
              },
              child: const Text('Profile badlo'),
            ),
            OutlinedButton(onPressed: () => askNewPassword(context), child: const Text('Password badlo')),
            OutlinedButton(
              onPressed: () async {
                await db.auth.signOut();
                say('Logout ho gaya');
              },
              child: const Text('Logout'),
            ),
          ]),
        ],
        const SizedBox(height: 20),
        const Text('Apps', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (apps.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('Abhi koi app nahi'))),
        for (final a in apps) appTile(context, a),
      ]),
    );
  }
}

class DevProfile extends StatelessWidget {
  final String uid;
  const DevProfile(this.uid, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(), body: ProfileView(uid: uid, mine: false));
}

class EditProfile extends StatefulWidget {
  final Map p;
  const EditProfile(this.p, {super.key});
  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  late final name = TextEditingController(text: widget.p['name']);
  late final wa = TextEditingController(text: widget.p['whatsapp']);
  late final bio = TextEditingController(text: widget.p['bio']);
  PlatformFile? pic;
  bool busy = false;

  Future<void> save() async {
    final uid = db.auth.currentUser!.id;
    if (name.text.trim().isEmpty) return say('Naam likho');
    setState(() => busy = true);
    try {
      final data = <String, dynamic>{'name': name.text.trim(), 'whatsapp': wa.text.trim(), 'bio': bio.text.trim()};
      final f = pic;
      if (f != null) {
        final path = '$uid/avatar_${DateTime.now().millisecondsSinceEpoch}.${ext(f.name)}';
        await db.storage.from('files').upload(path, File(f.path!), fileOptions: FileOptions(contentType: ctype(ext(f.name))));
        data['avatar_path'] = path;
      }
      await db.from('profiles').update(data).eq('id', uid);
      tick.value++;
      if (mounted) Navigator.pop(context);
      say('Profile save ho gayi');
    } catch (e) {
      say('Save nahi hui: $e');
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profile badlo')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: GestureDetector(
              onTap: () async {
                final r = await FilePicker.platform.pickFiles(type: FileType.image);
                if (r != null && mounted) setState(() => pic = r.files.first);
              },
              child: Stack(alignment: Alignment.bottomRight, children: [
                pic != null ? CircleAvatar(radius: 52, backgroundImage: FileImage(File(pic!.path!))) : avatar(widget.p, 104),
                const CircleAvatar(radius: 16, backgroundColor: gold, child: Icon(Icons.camera_alt, size: 16, color: Colors.black)),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'Naam', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: wa, keyboardType: TextInputType.phone, maxLength: 20, decoration: const InputDecoration(labelText: 'WhatsApp number (country code ke saath, jaise 919876543210)', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: bio, maxLength: 200, maxLines: 3, decoration: const InputDecoration(labelText: 'Apne baare me', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          FilledButton(onPressed: busy ? null : save, child: Text(busy ? 'Save ho raha hai...' : 'Save karo')),
        ]),
      );
}

class Detail extends StatefulWidget {
  final Map<String, dynamic> a;
  const Detail(this.a, {super.key});
  @override
  State<Detail> createState() => _DetailState();
}

class _DetailState extends State<Detail> {
  late Map<String, dynamic> a = widget.a;
  List<Map<String, dynamic>> reviews = [];
  int myStars = 0;
  final myReview = TextEditingController();
  bool saving = false;

  String? get me => db.auth.currentUser?.id;
  bool get canDelete => me != null && (me == a['owner'] || isAdmin);

  @override
  void initState() {
    super.initState();
    loadReviews();
  }

  Future<void> loadReviews() async {
    try {
      final r = await db.from('ratings').select('stars,review,user_id,profiles(name)').eq('app_id', a['id']).order('created_at', ascending: false).limit(30);
      for (final x in r) {
        if (x['user_id'] == me) {
          myStars = x['stars'];
          myReview.text = (x['review'] ?? '').toString();
        }
      }
      if (mounted) setState(() => reviews = r);
    } catch (_) {}
  }

  Future<void> sendRating() async {
    if (myStars == 0) return say('Pehle star chuno');
    setState(() => saving = true);
    try {
      await db.from('ratings').upsert({'app_id': a['id'], 'stars': myStars, 'review': myReview.text.trim()}, onConflict: 'app_id,user_id');
      final fresh = await db.from('apps').select('*, profiles(name,avatar_path)').eq('id', a['id']).single();
      if (mounted) setState(() => a = fresh);
      await loadReviews();
      tick.value++;
      say('Rating save ho gayi');
    } catch (e) {
      say('Rating nahi gayi: $e');
    }
    if (mounted) setState(() => saving = false);
  }

  Future<void> report() async {
    if (me == null) return say('Report ke liye pehle login karo');
    try {
      await db.from('reports').insert({'app_id': a['id']});
      say('Report ho gayi. Shukriya.');
    } catch (_) {
      say('Aap pehle hi report kar chuke ho');
    }
  }

  Future<void> remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('App hataoge?'),
        content: const Text('Ye app aur uski files hamesha ke liye hat jayengi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Nahi')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Haan, hatao')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await db.from('apps').delete().eq('id', a['id']);
      final files = <String>[a['icon_path'], a['apk_path'], if (a['video_path'] != null) a['video_path'], ...List<String>.from(a['screenshots'] ?? [])];
      try {
        await db.storage.from('files').remove(files);
      } catch (_) {}
      tick.value++;
      if (mounted) Navigator.pop(context);
      say('App hat gayi');
    } catch (e) {
      say('Nahi hat payi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = a['profiles'] as Map?;
    final shots = List<String>.from(a['screenshots'] ?? []);
    final desc = (a['description'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(icon: const Icon(Icons.flag_outlined), tooltip: 'Report', onPressed: report),
        if (canDelete) IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), tooltip: 'Hatao', onPressed: remove),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          appIcon(a, 92),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a['name'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DevProfile(a['owner']))),
                child: Row(children: [
                  avatar(owner, 22),
                  const SizedBox(width: 6),
                  Flexible(child: Text(owner?['name'] ?? 'Developer', overflow: TextOverflow.ellipsis, style: const TextStyle(color: green, fontWeight: FontWeight.w600))),
                ]),
              ),
              Text(a['category'] ?? 'Other', style: const TextStyle(color: Colors.black54)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          Column(children: [
            Text(a['rating_count'] == 0 ? '-' : '${a['rating_avg']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text('${a['rating_count']} rating', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
          Column(children: [
            Text('${a['downloads']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const Text('downloads', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
        ]),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          onPressed: () async {
            await download(a);
            if (mounted) setState(() => a['downloads'] = (a['downloads'] as int) + 1);
          },
          icon: const Icon(Icons.download),
          label: const Text('Download karo'),
        ),
        if (a['video_path'] != null || shots.isNotEmpty) ...[
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              if (a['video_path'] != null)
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPage(link(a['video_path'])))),
                  child: Container(
                    width: 300,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14)),
                    child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.play_circle_fill, color: Colors.white, size: 64),
                      SizedBox(height: 6),
                      Text('Video dekho', style: TextStyle(color: Colors.white)),
                    ]),
                  ),
                ),
              for (final s in shots)
                GestureDetector(
                  onTap: () => showDialog(
                    context: context,
                    builder: (_) => Dialog(backgroundColor: Colors.black, insetPadding: EdgeInsets.zero, child: InteractiveViewer(child: Image.network(link(s)))),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(link(s), height: 200, fit: BoxFit.cover)),
                  ),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 20),
        const Text('Is app ke baare me', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(desc.isEmpty ? 'Developer ne koi jaankari nahi di.' : desc, style: const TextStyle(height: 1.5)),
        const SizedBox(height: 20),
        const Text('Rating aur review', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (me == null)
          OutlinedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthPage())), child: const Text('Rating dene ke liye login karo'))
        else ...[
          Row(children: [
            for (var s = 1; s <= 5; s++)
              IconButton(onPressed: () => setState(() => myStars = s), icon: Icon(s <= myStars ? Icons.star : Icons.star_border, color: gold, size: 34)),
          ]),
          TextField(controller: myReview, maxLength: 300, maxLines: 2, decoration: const InputDecoration(hintText: 'Review likho (zaroori nahi)', border: OutlineInputBorder())),
          FilledButton(onPressed: saving ? null : sendRating, child: Text(saving ? 'Ruko...' : 'Rating bhejo')),
        ],
        const SizedBox(height: 12),
        for (final r in reviews)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Row(children: [Flexible(child: Text((r['profiles'] as Map?)?['name'] ?? 'User', overflow: TextOverflow.ellipsis)), const SizedBox(width: 8), starRow(r['stars'], size: 14)]),
            subtitle: (r['review'] ?? '').toString().isEmpty ? null : Text(r['review']),
          ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFF4D6), borderRadius: BorderRadius.circular(12)),
          child: const Text('Ye app kisi aur developer ne daali hai. Install karne se pehle dhyan rakho. Kuch galat lage to flag icon se report karo.'),
        ),
      ]),
    );
  }
}

class VideoPage extends StatefulWidget {
  final String url;
  const VideoPage(this.url, {super.key});
  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  late final VideoPlayerController c = VideoPlayerController.networkUrl(Uri.parse(widget.url));

  @override
  void initState() {
    super.initState();
    c.initialize().then((_) {
      if (!mounted) return;
      c.addListener(() {
        if (mounted) setState(() {});
      });
      setState(() {});
      c.play();
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: Center(
          child: c.value.isInitialized
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
                  VideoProgressIndicator(c, allowScrubbing: true),
                  IconButton(
                    iconSize: 48,
                    color: Colors.white,
                    icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow),
                    onPressed: () => c.value.isPlaying ? c.pause() : c.play(),
                  ),
                ])
              : const CircularProgressIndicator(),
        ),
      );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController(), pass = TextEditingController(), name = TextEditingController();
  final code = TextEditingController(), phone = TextEditingController();
  String mode = 'login'; // login, signup, forgot, ecode, phone, pcode
  bool reset = false, busy = false, hide = true;
  String? err, info;

  String get ph => phone.text.trim().startsWith('+') ? phone.text.trim() : '+91${phone.text.trim()}';

  String fix(String m) {
    final s = m.toLowerCase();
    if (s.contains('invalid login')) return 'Password galat hai (ya ye email register nahi hai). Forgot password dabao.';
    if (s.contains('not confirmed')) return 'Pehle email me aaye link se account confirm karo.';
    if (s.contains('rate limit') || s.contains('security purposes')) return 'Thoda ruko, phir dobara try karo.';
    if (s.contains('expired') || s.contains('token')) return 'Code galat ya purana hai.';
    if (s.contains('already registered')) return 'Ye email pehle se register hai. Login karo.';
    if (s.contains('provider') || s.contains('sms')) return 'Phone OTP abhi chalu nahi hai.';
    if (s.contains('signups not allowed') || s.contains('not found')) return 'Is email se koi account nahi mila.';
    return m;
  }

  Future<void> run(Future<void> Function() f) async {
    setState(() { busy = true; err = null; info = null; });
    try {
      await f();
    } on AuthException catch (e) {
      err = fix(e.message);
    } catch (_) {
      err = 'Kuch galat hua. Internet check karo.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> done() async {
    if (reset && mounted) await askNewPassword(context);
    if (mounted) Navigator.pop(context);
  }

  void go(String m, {bool r = false}) => setState(() { mode = m; reset = r; err = null; info = null; });

  InputDecoration dd(String h, IconData i, {Widget? suffix}) => InputDecoration(
        hintText: h,
        hintStyle: const TextStyle(color: Colors.white38),
        prefixIcon: Icon(i, color: Colors.white38),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0x14FFFFFF),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  Widget tf(TextEditingController c, String h, IconData i, {bool pw = false, TextInputType? kt}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: kt,
          obscureText: pw && hide,
          style: const TextStyle(color: Colors.white),
          decoration: dd(h, i, suffix: pw ? IconButton(icon: Icon(hide ? Icons.visibility_off : Icons.visibility, color: Colors.white38), onPressed: () => setState(() => hide = !hide)) : null),
        ),
      );

  Widget goldBtn(String t, VoidCallback f) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
          onPressed: busy ? null : f,
          child: Text(busy ? 'Ruko...' : t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
      );

  Widget link2(String t, VoidCallback f) => TextButton(onPressed: f, child: Text(t, style: const TextStyle(color: gold)));

  @override
  Widget build(BuildContext context) {
    final titles = {
      'login': ['Welcome ', 'Back', 'Apne account me login karo'],
      'signup': ['Naya ', 'Account', 'Khula Store par account banao'],
      'forgot': [reset ? 'Password ' : 'Email se ', reset ? 'Bhool gaye?' : 'Login', 'Email dalo, hum code bhejenge'],
      'ecode': ['Code ', 'Dalo', '${email.text.trim()} par bheja code dalo'],
      'phone': ['Phone ', 'Login', 'Apna mobile number dalo'],
      'pcode': ['OTP ', 'Dalo', '$ph par aaya OTP dalo'],
    }[mode]!;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF000000), Color(0xFF3A2700), Color(0xFF000000)]),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: const Color(0x0FFFFFFF), borderRadius: BorderRadius.circular(26), border: Border.all(color: const Color(0x33FFFFFF))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Align(alignment: Alignment.centerLeft, child: IconButton(padding: EdgeInsets.zero, onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white54))),
                  RichText(text: TextSpan(style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800), children: [TextSpan(text: titles[0], style: const TextStyle(color: Colors.white)), TextSpan(text: titles[1], style: const TextStyle(color: gold))])),
                  const SizedBox(height: 6),
                  Text(titles[2], style: const TextStyle(color: Colors.white54)),
                  const SizedBox(height: 20),
                  if (mode == 'signup') tf(name, 'Aapka naam', Icons.person_outline),
                  if (mode == 'login' || mode == 'signup' || mode == 'forgot') tf(email, 'Email', Icons.mail_outline, kt: TextInputType.emailAddress),
                  if (mode == 'login' || mode == 'signup') tf(pass, 'Password', Icons.lock_outline, pw: true),
                  if (mode == 'phone') tf(phone, 'Mobile number (+91 apne aap judega)', Icons.phone_outlined, kt: TextInputType.phone),
                  if (mode == 'ecode' || mode == 'pcode') tf(code, 'OTP code', Icons.pin_outlined, kt: TextInputType.number),
                  if (err != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(err!, style: const TextStyle(color: Colors.redAccent))),
                  if (info != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(info!, style: const TextStyle(color: Colors.greenAccent))),
                  if (mode == 'login') Align(alignment: Alignment.centerRight, child: link2('Forgot password?', () => go('forgot', r: true))),
                  if (mode == 'login') goldBtn('Sign In  →', () => run(() async {
                        await db.auth.signInWithPassword(email: email.text.trim(), password: pass.text);
                        if (mounted) Navigator.pop(context);
                      })),
                  if (mode == 'signup') goldBtn('Account banao', () => run(() async {
                        if (name.text.trim().isEmpty) throw const AuthException('Naam likho');
                        final r = await db.auth.signUp(email: email.text.trim(), password: pass.text, data: {'name': name.text.trim()});
                        if (r.session != null) {
                          if (mounted) Navigator.pop(context);
                        } else {
                          mode = 'login';
                          info = 'Email me confirm link bheja hai. Use dabao, phir yahan login karo.';
                        }
                      })),
                  if (mode == 'forgot') goldBtn('Code bhejo', () => run(() async {
                        await db.auth.signInWithOtp(email: email.text.trim(), shouldCreateUser: !reset);
                        mode = 'ecode';
                        info = 'Code bhej diya. Email check karo.';
                      })),
                  if (mode == 'ecode') goldBtn('Verify karo', () => run(() async {
                        await db.auth.verifyOTP(email: email.text.trim(), token: code.text.trim(), type: OtpType.email);
                        await done();
                      })),
                  if (mode == 'phone') goldBtn('OTP bhejo', () => run(() async {
                        await db.auth.signInWithOtp(phone: ph);
                        mode = 'pcode';
                        info = 'OTP bhej diya.';
                      })),
                  if (mode == 'pcode') goldBtn('Verify karo', () => run(() async {
                        await db.auth.verifyOTP(phone: ph, token: code.text.trim(), type: OtpType.sms);
                        if (mounted) Navigator.pop(context);
                      })),
                  if (mode == 'login') ...[
                    const SizedBox(height: 14),
                    const Center(child: Text('OR CONTINUE WITH', style: TextStyle(color: Colors.white38, fontSize: 11))),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0x33FFFFFF)), foregroundColor: Colors.white), onPressed: () => go('forgot'), child: const Text('Email code'))),
                      const SizedBox(width: 10),
                      Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0x33FFFFFF)), foregroundColor: Colors.white), onPressed: () => go('phone'), child: const Text('Phone OTP'))),
                    ]),
                    Center(child: link2('Account nahi hai? Sign Up', () => go('signup'))),
                  ] else
                    Center(child: link2('← Wapas Login', () => go('login'))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Upload extends StatefulWidget {
  const Upload({super.key});
  @override
  State<Upload> createState() => _UploadState();
}

class _UploadState extends State<Upload> {
  final name = TextEditingController(), desc = TextEditingController();
  String cat = 'Other', step = '';
  PlatformFile? icon, apk, video;
  List<PlatformFile> shots = [];
  bool busy = false;
  double prog = 0;

  Future<List<PlatformFile>> pick(FileType t, {bool multi = false}) async =>
      (await FilePicker.platform.pickFiles(type: t, allowMultiple: multi))?.files ?? [];

  Future<void> send() async {
    final a = apk, i = icon, v = video;
    final uid = db.auth.currentUser?.id;
    if (uid == null) return say('Pehle login karo');
    if (name.text.trim().isEmpty || a == null || i == null) return say('Naam, icon aur APK zaroori hain');
    if (!a.name.toLowerCase().endsWith('.apk')) return say('App ki file .apk honi chahiye');
    if (a.size > mb50) return say('APK 50MB se chhoti honi chahiye');
    if (v != null && v.size > mb50) return say('Video 50MB se chhoti honi chahiye');
    final total = 2 + shots.length + (v == null ? 0 : 1);
    var done = 0;
    final base = '$uid/${DateTime.now().millisecondsSinceEpoch}';
    setState(() { busy = true; prog = 0; step = 'Shuru ho raha hai...'; });
    Future<String> up(String path, PlatformFile f, String label) async {
      setState(() => step = '$label upload ho raha hai...');
      await db.storage.from('files').upload(path, File(f.path!), fileOptions: FileOptions(contentType: ctype(ext(f.name))));
      done++;
      if (mounted) setState(() => prog = done / total);
      return path;
    }

    try {
      final ip = await up('${base}_icon.${ext(i.name)}', i, 'Icon');
      final sp = <String>[];
      for (var k = 0; k < shots.length; k++) {
        sp.add(await up('${base}_s$k.${ext(shots[k].name)}', shots[k], 'Photo ${k + 1}'));
      }
      final vp = v == null ? null : await up('${base}_video.${ext(v.name)}', v, 'Video');
      final ap = await up('$base.apk', a, 'App');
      setState(() => step = 'Live kar rahe hain...');
      await db.from('apps').insert({
        'name': name.text.trim(), 'category': cat, 'description': desc.text.trim(),
        'icon_path': ip, 'apk_path': ap, 'video_path': vp, 'screenshots': sp,
      });
      tick.value++;
      if (mounted) Navigator.pop(context);
      say('Aapki app live ho gayi!');
    } catch (e) {
      say('Upload fail: $e');
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Nayi app daalo', style: TextStyle(fontWeight: FontWeight.w700))),
        body: AbsorbPointer(
          absorbing: busy,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'App ka naam', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: cat,
              decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
              items: [for (final c in cats) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => cat = v ?? 'Other'),
            ),
            const SizedBox(height: 16),
            TextField(controller: desc, maxLength: 500, maxLines: 4, decoration: const InputDecoration(labelText: 'Apni app ki khasiyat likho', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.image),
              onPressed: () async {
                final f = await pick(FileType.image);
                if (f.isNotEmpty && mounted) setState(() => icon = f.first);
              },
              label: Text(icon?.name ?? 'Icon chuno'),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.photo_library),
              onPressed: () async {
                final f = await pick(FileType.image, multi: true);
                if (f.isNotEmpty && mounted) setState(() => shots = f);
              },
              label: Text(shots.isEmpty ? 'Screenshots chuno (jitne chaho)' : '${shots.length} screenshots chune'),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.videocam),
              onPressed: () async {
                final f = await pick(FileType.video);
                if (f.isNotEmpty && mounted) setState(() => video = f.first);
              },
              label: Text(video?.name ?? 'Video chuno (zaroori nahi, 50MB tak)'),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.android),
              onPressed: () async {
                final f = await pick(FileType.any);
                if (f.isNotEmpty && mounted) setState(() => apk = f.first);
              },
              label: Text(apk?.name ?? 'APK chuno'),
            ),
            const SizedBox(height: 20),
            if (busy) ...[
              LinearProgressIndicator(value: prog == 0 ? null : prog, minHeight: 8, borderRadius: BorderRadius.circular(8)),
              const SizedBox(height: 8),
              Text('${(prog * 100).round()}%  •  $step', textAlign: TextAlign.center),
            ] else
              FilledButton(style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)), onPressed: send, child: const Text('Publish karo')),
          ]),
        ),
      );
}
