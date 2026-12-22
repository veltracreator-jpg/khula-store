import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

// Apni Supabase details yahan daalo (anon key, service_role KABHI nahi)
const url = 'https://bioatrlzjhlmdviarxav.supabase.co';
const anonKey = 'sb_publishable_vj_H1YOVDzmheQHRzXjOVw_jBKOdi2q';
SupabaseClient get db => Supabase.instance.client;
final messenger = GlobalKey<ScaffoldMessengerState>();
void say(String m) => messenger.currentState?.showSnackBar(SnackBar(content: Text(m)));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: url, anonKey: anonKey);
  runApp(MaterialApp(
    title: 'Khula Store',
    scaffoldMessengerKey: messenger,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF0F5C4D)),
    home: const Home(),
  ));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<Map<String, dynamic>> apps = [];
  String query = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await db.from('apps').select().eq('status', 'live').order('created_at', ascending: false);
      if (mounted) setState(() => apps = r);
    } catch (e) {
      say('List load nahi hui. Internet check karo.');
    }
  }

  String link(String path) => db.storage.from('files').getPublicUrl(path);

  Future<void> report(int id) async {
    if (db.auth.currentUser == null) return say('Report ke liye pehle login karo');
    try {
      await db.from('reports').insert({'app_id': id});
      say('Report ho gayi');
    } catch (e) {
      say('Aap pehle hi report kar chuke ho');
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = apps.where((a) => a['name'].toString().toLowerCase().contains(query)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Khula Store')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.upload),
        label: const Text('App upload karo'),
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => db.auth.currentUser == null ? const Login() : const Upload())),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SearchBar(
              hintText: 'App khojo',
              onChanged: (v) => setState(() => query = v.toLowerCase())),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: load,
            child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
              if (shown.isEmpty) const ListTile(title: Text('Koi app nahi mili. Neeche khinch kar refresh karo.')),
              for (final a in shown)
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(link(a['icon_path']), width: 52, height: 52, fit: BoxFit.cover),
                  ),
                  title: Text(a['name']),
                  subtitle: const Text('Lamba dabao: report'),
                  onLongPress: () => report(a['id']),
                  trailing: FilledButton(
                    onPressed: () => launchUrl(Uri.parse(link(a['apk_path'])), mode: LaunchMode.externalApplication),
                    child: const Text('Download'),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController();
  final pass = TextEditingController();

  Future<void> go(bool isNew) async {
    try {
      if (isNew) {
        await db.auth.signUp(email: email.text.trim(), password: pass.text);
        say('Email me link dabao, phir yahan Login karo');
      } else {
        await db.auth.signInWithPassword(email: email.text.trim(), password: pass.text);
        if (mounted) Navigator.pop(context);
        say('Login ho gaya');
      }
    } on AuthException catch (e) {
      say(e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Login')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
          TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
          const SizedBox(height: 20),
          FilledButton(onPressed: () => go(false), child: const Text('Login')),
          TextButton(onPressed: () => go(true), child: const Text('Naya account banao')),
        ]),
      );
}

class Upload extends StatefulWidget {
  const Upload({super.key});
  @override
  State<Upload> createState() => _UploadState();
}

class _UploadState extends State<Upload> {
  final name = TextEditingController();
  PlatformFile? icon, apk;
  bool busy = false;

  Future<PlatformFile?> pick(FileType type) async =>
      (await FilePicker.platform.pickFiles(type: type, withData: true))?.files.first;

  Future<void> send() async {
    final a = apk, i = icon;
    if (name.text.trim().isEmpty || a == null || i == null) return say('Naam, icon aur APK teeno do');
    if (!a.name.toLowerCase().endsWith('.apk')) return say('Sirf APK file chuno');
    if (a.size > 50 * 1024 * 1024) return say('APK 50MB se chhoti honi chahiye');
    setState(() => busy = true);
    try {
      final base = '${db.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}';
      final files = db.storage.from('files');
      await files.uploadBinary('$base.png', i.bytes!, fileOptions: const FileOptions(contentType: 'image/png'));
      await files.uploadBinary('$base.apk', a.bytes!,
          fileOptions: const FileOptions(contentType: 'application/vnd.android.package-archive'));
      await db.from('apps').insert({'name': name.text.trim(), 'icon_path': '$base.png', 'apk_path': '$base.apk'});
      if (mounted) Navigator.pop(context);
      say('Upload ho gaya. 1-2 minute me live hoga.');
    } catch (e) {
      say('Upload fail: $e');
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('App upload karo')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'App ka naam')),
          OutlinedButton(
              onPressed: () async {
                final f = await pick(FileType.image);
                if (mounted) setState(() => icon = f);
              },
              child: Text(icon?.name ?? 'Icon chuno')),
          OutlinedButton(
              onPressed: () async {
                final f = await pick(FileType.any);
                if (mounted) setState(() => apk = f);
              },
              child: Text(apk?.name ?? 'APK chuno')),
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : send, child: Text(busy ? 'Upload ho raha hai...' : 'Publish karo')),
        ]),
      );
}
