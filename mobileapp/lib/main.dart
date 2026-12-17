import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'api_client.dart';

const ink = Color(0xFF2E4638);
const sage = Color(0xFF78957C);
const paper = Color(0xFFF6F7F2);
const moods = ['great', 'good', 'okay', 'low', 'stressed'];
Map<String, dynamic> asMap(dynamic value) =>
    Map<String, dynamic>.from(value as Map);

void main() => runApp(const MindMenderApp());

class MindMenderApp extends StatelessWidget {
  const MindMenderApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MindMender',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: sage),
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    ),
    home: const SessionGate(),
  );
}

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  Map<String, dynamic>? user;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final api = ApiClient.instance;
    await api.restoreSettings();
    await api.discoverServer();
    await api.restoreToken();
    if (api.token != null) {
      try {
        user = asMap(await api.get('/auth/me'));
      } catch (_) {
        await api.clearToken();
      }
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _logout() async {
    try {
      await ApiClient.instance.post('/auth/logout', {});
    } catch (_) {}
    await ApiClient.instance.clearToken();
    if (mounted) setState(() => user = null);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (user == null) {
      return AuthPage(onSignedIn: (value) => setState(() => user = value));
    }
    return MainShell(user: user!, onLogout: _logout);
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.onSignedIn});
  final ValueChanged<Map<String, dynamic>> onSignedIn;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool registering = false, busy = false;
  String? error;

  Future<void> configureServer() async {
    final api = ApiClient.instance;
    final controller = TextEditingController(text: api.baseUrl);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect to your server'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Server API URL',
            hintText: defaultApiBaseUrl,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, defaultApiBaseUrl),
            child: const Text('Use default'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save and test'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;

    final previousUrl = api.baseUrl;
    try {
      await api.setBaseUrl(value);
      await api.get('/health');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connected to the MindMender server.')),
      );
    } on ApiException catch (exception) {
      try {
        await api.setBaseUrl(previousUrl);
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(exception.message)));
    } catch (_) {
      try {
        await api.setBaseUrl(previousUrl);
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the server address.')),
      );
    }
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = asMap(
        await ApiClient.instance.post(
          registering ? '/auth/register' : '/auth/login',
          {
            if (registering) 'name': name.text.trim(),
            'email': email.text.trim(),
            'password': password.text,
          },
        ),
      );
      await ApiClient.instance.saveToken(result['token'] as String);
      widget.onSignedIn(asMap(result['user']));
    } on ApiException catch (exception) {
      setState(() => error = exception.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Brand(),
                  const SizedBox(height: 32),
                  Text(
                    registering
                        ? 'A softer moment starts here.'
                        : 'Welcome back.',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: ink, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    registering
                        ? 'Create your account for a private space to check in.'
                        : 'Take a breath. Your little pause is waiting.',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: busy ? null : configureServer,
                    icon: const Icon(Icons.wifi_tethering),
                    label: const Text('Connect to your server'),
                  ),
                  const SizedBox(height: 26),
                  if (registering) ...[
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Your name'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Enter your name.'
                          : null,
                    ),
                    const SizedBox(height: 13),
                  ],
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Enter a valid email.'
                        : null,
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: (v) => v == null || v.length < 8
                        ? 'Use at least 8 characters.'
                        : null,
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: busy ? null : submit,
                      child: busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(registering ? 'Create account' : 'Log in'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      registering = !registering;
                      error = null;
                    }),
                    child: Text(
                      registering
                          ? 'Already have an account? Log in'
                          : 'New here? Create an account',
                    ),
                  ),
                  const Text(
                    'A gentle wellbeing companion, not a substitute for professional care.',
                    style: TextStyle(fontSize: 12, color: Colors.black45),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.user, required this.onLogout});
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Brand(),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: CircleAvatar(
            backgroundColor: const Color(0xFFE2EBDD),
            child: Text(
              (widget.user['name'] as String? ?? 'M')[0].toUpperCase(),
              style: const TextStyle(color: ink),
            ),
          ),
        ),
      ],
    ),
    body: IndexedStack(
      index: tab,
      children: [
        TodayPage(name: widget.user['name'] as String? ?? 'friend'),
        const JournalPage(),
        const CategoriesPage(),
        ProfilePage(user: widget.user, onLogout: widget.onLogout),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (value) => setState(() => tab = value),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.spa_outlined), label: 'Today'),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          label: 'Journal',
        ),
        NavigationDestination(
          icon: Icon(Icons.grid_view_outlined),
          label: 'Categories',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'Account',
        ),
      ],
    ),
  );
}

class TodayPage extends StatefulWidget {
  const TodayPage({super.key, required this.name});
  final String name;
  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  String affirmation = 'Take a gentle moment for yourself today.';
  List<Map<String, dynamic>> sounds = [];
  List<Map<String, dynamic>> breathingExercises = [];
  Map<String, dynamic> selectedBreath = {
    'title': 'Box breathing',
    'description': 'A steady four-count rhythm to settle into the present.',
    'inhale_seconds': 4,
    'hold_seconds': 4,
    'exhale_seconds': 4,
    'rounds': 4,
  };
  String? selectedSound;
  final player = AudioPlayer();
  Timer? timer;
  bool breathing = false;
  int phase = 0, seconds = 0, rounds = 0;
  List<MapEntry<String, int>> get phases => [
    MapEntry('Breathe in', int.parse('${selectedBreath['inhale_seconds']}')),
    MapEntry('Hold', int.parse('${selectedBreath['hold_seconds']}')),
    MapEntry('Breathe out', int.parse('${selectedBreath['exhale_seconds']}')),
    MapEntry('Hold', int.parse('${selectedBreath['hold_seconds']}')),
  ].where((phase) => phase.value > 0).toList();
  @override
  void initState() {
    super.initState();
    player.setPlayerMode(PlayerMode.mediaPlayer);
    player.setVolume(0.8);
    player.setReleaseMode(ReleaseMode.loop);
    load();
  }

  Future<void> load() async {
    try {
      final response = await Future.wait([
        ApiClient.instance.get('/affirmations/daily'),
        ApiClient.instance.get('/sounds'),
        ApiClient.instance.get('/breathing'),
      ]);
      if (!mounted) return;
      setState(() {
        affirmation = asMap(response[0])['text'] as String? ?? affirmation;
        sounds = (response[1] as List).map(asMap).toList();
        breathingExercises = (response[2] as List).map(asMap).toList();
        if (breathingExercises.isNotEmpty) {
          selectedBreath = breathingExercises.first;
        }
      });
    } catch (error) {
      if (mounted) message(error.toString());
    }
  }

  void breath() {
    if (breathing) {
      timer?.cancel();
      setState(() {
        breathing = false;
        phase = 0;
        seconds = 0;
        rounds = 0;
      });
      return;
    }
    final practicePhases = phases;
    if (practicePhases.isEmpty) return;
    setState(() {
      breathing = true;
      phase = 0;
      seconds = practicePhases[0].value;
      rounds = 0;
    });
    timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {
        if (seconds > 1) {
          seconds--;
          return;
        }
        phase = (phase + 1) % practicePhases.length;
        if (phase == 0) rounds++;
        if (rounds >= int.parse('${selectedBreath['rounds']}')) {
          timer?.cancel();
          breathing = false;
          seconds = 0;
        } else {
          seconds = practicePhases[phase].value;
        }
      }),
    );
  }

  Future<void> play(String? url) async {
    if (url == null || url.isEmpty) {
      await player.stop();
      if (mounted) setState(() => selectedSound = null);
      return;
    }
    try {
      await player.stop();
      await player.setPlayerMode(PlayerMode.mediaPlayer);
      await player.setVolume(0.8);
      await player.setReleaseMode(ReleaseMode.loop);
      final bytes = await ApiClient.instance.getBytes(url);
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
      if (mounted) setState(() => selectedSound = url);
    } catch (error) {
      if (mounted) {
        message(error.toString().replaceFirst('ApiException: ', ''));
      }
    }
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  @override
  void dispose() {
    timer?.cancel();
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'A little pause, ${widget.name.split(' ').first}.',
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(color: ink, fontWeight: FontWeight.w700),
      ),
      const Text(
        'Choose what feels right for you today.',
        style: TextStyle(color: Colors.black54),
      ),
      const SizedBox(height: 20),
      SoftCard(
        color: const Color(0xFFE4ECDF),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Label('A MOMENT FOR YOU'),
            const SizedBox(height: 14),
            Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 900),
                width: breathing && phase == 0 ? 148 : 124,
                height: breathing && phase == 0 ? 148 : 124,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: sage, width: 2),
                  color: Colors.white38,
                ),
                child: Center(
                  child: Text(
                    breathing
                        ? '${phases[phase].key}\n$seconds'
                        : 'Ready when you are',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: ink),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              selectedBreath['title'] as String? ?? 'Breathing practice',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: ink),
            ),
            Text(
              selectedBreath['description'] as String? ?? 'A gentle breathing practice. Stop if you feel uncomfortable.',
            ),
            if (breathingExercises.isNotEmpty) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: int.parse('${selectedBreath['id']}'),
                decoration: const InputDecoration(labelText: 'Practice'),
                items: breathingExercises
                    .map(
                      (exercise) => DropdownMenuItem(
                        value: int.parse('${exercise['id']}'),
                        child: Text(exercise['title'] as String? ?? 'Practice'),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id == null) return;
                  timer?.cancel();
                  setState(() {
                    selectedBreath = breathingExercises.firstWhere(
                      (exercise) => int.parse('${exercise['id']}') == id,
                    );
                    breathing = false;
                    phase = 0;
                    seconds = 0;
                    rounds = 0;
                  });
                },
              ),
            ],
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: breath,
              child: Text(
                breathing ? 'Finish practice' : 'Start a short practice',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SoftCard(
        color: const Color(0xFFECE7DA),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Label('A GENTLE REMINDER'),
            const SizedBox(height: 10),
            Text(
              '“$affirmation”',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: ink, fontWeight: FontWeight.w600),
            ),
            TextButton.icon(
              onPressed: load,
              icon: const Icon(Icons.refresh),
              label: const Text('Another reminder'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SoftCard(
        color: const Color(0xFFE4EAE8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Label('CALM SOUNDS'),
            Text(
              'A little quiet',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: ink),
            ),
            const Text('Choose a sound and let it fill your space.'),
            const SizedBox(height: 12),
            if (sounds.isEmpty)
              const Text('No sounds have been added yet.')
            else ...[
              DropdownButtonFormField<String>(
                initialValue: selectedSound,
                decoration: const InputDecoration(labelText: 'Choose a sound'),
                items: sounds
                    .map(
                      (s) => DropdownMenuItem(
                        value: s['audio_url'] as String,
                        child: Text(s['title'] as String? ?? 'Calm sound'),
                      ),
                    )
                    .toList(),
                onChanged: play,
              ),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: player.resume,
                    icon: const Icon(Icons.play_arrow),
                  ),
                  IconButton.filledTonal(
                    onPressed: player.pause,
                    icon: const Icon(Icons.pause),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => play(null),
                    icon: const Icon(Icons.stop),
                  ),
                  const Expanded(child: Text('Listen at your own volume.')),
                ],
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 18),
      const Center(
        child: Text('One breath at a time. ✳', style: TextStyle(color: sage)),
      ),
    ],
  );
}

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});
  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  List<Map<String, dynamic>> entries = [];
  bool loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await ApiClient.instance.get('/journal') as List;
      if (mounted) setState(() => entries = result.map(asMap).toList());
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> edit([Map<String, dynamic>? entry]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: paper,
      builder: (_) => JournalEditor(entry: entry),
    );
    if (saved == true) load();
  }

  Future<void> remove(Map<String, dynamic> entry) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this check-in?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await ApiClient.instance.delete('/journal/${entry['id']}');
      load();
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(exception.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: load,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Label('A PRIVATE CHECK-IN'),
                  Text(
                    'Your journal',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: ink, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: () => edit(),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const Text(
          'Your entries are linked to your account. Write only what feels comfortable.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 16),
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (error != null)
          EmptyMessage(message: error!, action: 'Try again', onPressed: load)
        else if (entries.isEmpty)
          EmptyMessage(
            message:
                'No check-ins yet. Save your first whenever you are ready.',
            action: 'Write a check-in',
            onPressed: () => edit(),
          )
        else
          ...entries.map(
            (entry) => Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${entry['entry_date']} · ${entry['mood']}',
                            style: const TextStyle(
                              color: sage,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) =>
                              value == 'edit' ? edit(entry) : remove(entry),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Text(
                      entry['entry_text'] as String? ?? '',
                      style: const TextStyle(height: 1.5, color: ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class JournalEditor extends StatefulWidget {
  const JournalEditor({super.key, this.entry});
  final Map<String, dynamic>? entry;
  @override
  State<JournalEditor> createState() => _JournalEditorState();
}

class _JournalEditorState extends State<JournalEditor> {
  final form = GlobalKey<FormState>();
  late final text = TextEditingController(
    text: widget.entry?['entry_text'] as String? ?? '',
  );
  late String mood = widget.entry?['mood'] as String? ?? '';
  late DateTime date =
      DateTime.tryParse(widget.entry?['entry_date'] as String? ?? '') ??
      DateTime.now();
  bool busy = false;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    final dateText =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    try {
      final body = {
        'mood': mood,
        'entry_text': text.text.trim(),
        'entry_date': dateText,
      };
      final id = widget.entry?['id'];
      if (id == null) {
        await ApiClient.instance.post('/journal', body);
      } else {
        await ApiClient.instance.put('/journal/$id', body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(exception.toString())));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: Form(
      key: form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.entry == null
                  ? 'A moment to check in'
                  : 'Edit your check-in',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: ink, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              initialValue: mood.isEmpty ? null : mood,
              decoration: const InputDecoration(
                labelText: 'How are you feeling?',
              ),
              items: moods
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text(m[0].toUpperCase() + m.substring(1)),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => mood = value ?? ''),
              validator: (value) => value == null ? 'Choose a mood.' : null,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final chosen = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                );
                if (chosen != null) setState(() => date = chosen);
              },
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('${date.year}-${date.month}-${date.day}'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: text,
              minLines: 4,
              maxLines: 8,
              maxLength: 5000,
              decoration: const InputDecoration(
                labelText: 'A few words for yourself',
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Write a few words to save.'
                  : null,
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: busy ? null : save,
                child: Text(busy ? 'Saving…' : 'Save check-in'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});
  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  List<Map<String, dynamic>> categories = [];
  bool loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await ApiClient.instance.get('/categories') as List;
      if (mounted) setState(() => categories = result.map(asMap).toList());
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> edit([Map<String, dynamic>? category]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: paper,
      builder: (_) => CategoryEditor(category: category),
    );
    if (saved == true) load();
  }

  Future<void> remove(Map<String, dynamic> category) async {
    try {
      await ApiClient.instance.delete('/categories/${category['id']}');
      load();
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(exception.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: load,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Label('CONTENT ORGANIZATION'),
                  Text(
                    'Categories',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: ink, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: () => edit(),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const Text(
          'Organize breathing practices, affirmations, and sounds.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 16),
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (error != null)
          EmptyMessage(message: error!, action: 'Try again', onPressed: load)
        else if (categories.isEmpty)
          EmptyMessage(
            message: 'No categories are set up yet.',
            action: 'Add a category',
            onPressed: () => edit(),
          )
        else
          ...categories.map(
            (category) => Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 9),
              child: ListTile(
                title: Text(
                  category['name'] as String? ?? '',
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${category['kind']} · ${category['description'] ?? category['slug']}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) =>
                      value == 'edit' ? edit(category) : remove(category),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class CategoryEditor extends StatefulWidget {
  const CategoryEditor({super.key, this.category});
  final Map<String, dynamic>? category;
  @override
  State<CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<CategoryEditor> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(
    text: widget.category?['name'] as String? ?? '',
  );
  late final description = TextEditingController(
    text: widget.category?['description'] as String? ?? '',
  );
  late String kind = widget.category?['kind'] as String? ?? 'breathing';
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final body = {
        'name': name.text.trim(),
        'kind': kind,
        'description': description.text.trim(),
      };
      final id = widget.category?['id'];
      if (id == null) {
        await ApiClient.instance.post('/categories', body);
      } else {
        await ApiClient.instance.put('/categories/$id', body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(exception.toString())));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.category == null ? 'New category' : 'Edit category',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: ink, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: name,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Enter a name.' : null,
          ),
          DropdownButtonFormField<String>(
            initialValue: kind,
            decoration: const InputDecoration(labelText: 'Kind'),
            items: const [
              DropdownMenuItem(value: 'breathing', child: Text('Breathing')),
              DropdownMenuItem(
                value: 'affirmation',
                child: Text('Affirmation'),
              ),
              DropdownMenuItem(value: 'sound', child: Text('Sound')),
            ],
            onChanged: (value) => setState(() => kind = value ?? 'breathing'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: description,
            maxLength: 255,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: busy ? null : save,
              child: Text(busy ? 'Saving…' : 'Save category'),
            ),
          ),
        ],
      ),
    ),
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.user, required this.onLogout});
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(22),
    children: [
      const Label('YOUR ACCOUNT'),
      Text(
        'A little space for you.',
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(color: ink, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 18),
      SoftCard(
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user['name'] as String? ?? '',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: ink),
            ),
            const SizedBox(height: 5),
            Text(
              user['email'] as String? ?? '',
              style: const TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
      const SizedBox(height: 15),
      const SoftCard(
        color: Color(0xFFE8ECE3),
        child: Text(
          'MindMender offers lightweight wellbeing activities, not diagnosis or treatment. Pause any exercise that feels uncomfortable and seek professional support when needed.',
        ),
      ),
      const SizedBox(height: 18),
      OutlinedButton.icon(
        onPressed: onLogout,
        icon: const Icon(Icons.logout),
        label: const Text('Log out'),
      ),
      const SizedBox(height: 16),
      const Text(
        'Server API',
        style: TextStyle(fontWeight: FontWeight.w600, color: ink),
      ),
      SelectableText(
        ApiClient.instance.baseUrl,
        style: const TextStyle(fontSize: 12, color: Colors.black54),
      ),
      const Text(
        'On a phone, use Connect to your server on the sign-in screen and enter your computer LAN IP. Keep both devices on the same Wi-Fi.',
        style: TextStyle(fontSize: 12, color: Colors.black54),
      ),
    ],
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CircleAvatar(
        radius: 16,
        backgroundColor: Color(0xFFDCE8D8),
        child: Text(
          'm',
          style: TextStyle(
            fontSize: 22,
            height: 1,
            color: ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      SizedBox(width: 9),
      Text(
        'mindmender',
        style: TextStyle(
          color: ink,
          fontWeight: FontWeight.w800,
          letterSpacing: -.5,
          fontSize: 17,
        ),
      ),
    ],
  );
}

class Label extends StatelessWidget {
  const Label(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 11,
      letterSpacing: 1.5,
      fontWeight: FontWeight.w700,
      color: sage,
    ),
  );
}

class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.color, required this.child});
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage({
    super.key,
    required this.message,
    required this.action,
    required this.onPressed,
  });
  final String message, action;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 18),
    child: Column(
      children: [
        const Icon(Icons.spa_outlined, size: 34, color: sage),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
        TextButton(onPressed: onPressed, child: Text(action)),
      ],
    ),
  );
}
