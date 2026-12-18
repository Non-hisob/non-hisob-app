import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kFirebaseApiKey = 'AIzaSyAcwQtvhJB_LbS1Inzkaoh9IzV_vPC9YgE';
const String kFirebaseProjectId = 'non-hisob-f5f7a';

void main() {
  runApp(const NonHisobApp());
}

class NonHisobApp extends StatelessWidget {
  const NonHisobApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'НОН ҲИСОБ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF256852)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F5F1),
      ),
      home: const RootGate(),
    );
  }
}

class UserSession {
  final String uid;
  final String email;
  final String idToken;
  final String refreshToken;

  UserSession({
    required this.uid,
    required this.email,
    required this.idToken,
    required this.refreshToken,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'idToken': idToken,
        'refreshToken': refreshToken,
      };

  factory UserSession.fromJson(Map<String, dynamic> m) => UserSession(
        uid: m['uid'] ?? '',
        email: m['email'] ?? '',
        idToken: m['idToken'] ?? '',
        refreshToken: m['refreshToken'] ?? '',
      );
}

class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  UserSession? _session;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('nh_session');
    if (raw != null && raw.isNotEmpty) {
      setState(() {
        _session = UserSession.fromJson(jsonDecode(raw));
      });
    }
    setState(() => _loading = false);
  }

  Future<void> _onLogin(UserSession s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nh_session', jsonEncode(s.toJson()));
    setState(() => _session = s);
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('nh_session');
    setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_session == null) {
      return AuthPage(onAuthenticated: _onLogin);
    }
    return HomeShell(session: _session!, onLogout: _logout);
  }
}

class AuthPage extends StatefulWidget {
  final ValueChanged<UserSession> onAuthenticated;
  const AuthPage({super.key, required this.onAuthenticated});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _loginCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  String _normalizeEmail(String raw) {
    final s = raw.trim().toLowerCase();
    if (s.contains('@')) return s;
    return '${s.replaceAll(RegExp(r'[^a-z0-9._-]'), '')}@nonhisob.app';
  }

  Future<void> _login() async {
    final email = _normalizeEmail(_loginCtrl.text);
    final pass = _passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Логин ва паролни киритинг');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$kFirebaseApiKey',
      );
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': pass,
          'returnSecureToken': true,
        }),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode != 200) {
        setState(() => _error = data['error']?['message'] ?? 'Киришда хатолик');
        return;
      }
      widget.onAuthenticated(UserSession(
        uid: data['localId'],
        email: data['email'] ?? email,
        idToken: data['idToken'],
        refreshToken: data['refreshToken'],
      ));
    } catch (e) {
      setState(() => _error = 'Интернет хатолиги: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🥖 НОН ҲИСОБ',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF122E26))),
                  const SizedBox(height: 6),
                  const Text('Сайт билан битта Firebase базада', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _loginCtrl,
                    decoration: const InputDecoration(labelText: 'Логин ёки Email', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Пароль', border: OutlineInputBorder()),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _login,
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF256852)),
                      child: _busy
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Кириш'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String todayStr() {
  final n = DateTime.now();
  return '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}

class HomeShell extends StatefulWidget {
  final UserSession session;
  final VoidCallback onLogout;
  const HomeShell({super.key, required this.session, required this.onLogout});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  bool _syncing = false;
  String _selectedDate = todayStr();
  String _statFrom = todayStr();
  String _statTo = todayStr();

  Map<String, dynamic> _db = {
    'stores': ['Сузоқ маҳалла', 'Барака', 'Аббос'],
    'sales': [],
    'payments': [],
    'expenses': [],
    'dadPayments': [],
    'price': 30,
  };

  @override
  void initState() {
    super.initState();
    _fetchFromCloud();
  }

  Future<void> _fetchFromCloud() async {
    setState(() => _syncing = true);
    try {
      final url = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$kFirebaseProjectId/databases/(default)/documents/users/${widget.session.uid}',
      );
      final res = await http.get(url, headers: {'Authorization': 'Bearer ${widget.session.idToken}'});
      if (res.statusCode == 200) {
        final doc = jsonDecode(res.body);
        final payload = doc['fields']?['payload']?['stringValue'];
        if (payload != null && payload.isNotEmpty) {
          setState(() => _db = jsonDecode(payload));
        }
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _saveToCloud() async {
    _db['updatedAt'] = DateTime.now().millisecondsSinceEpoch;
    final url = Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$kFirebaseProjectId/databases/(default)/documents/users/${widget.session.uid}?updateMask.fieldPaths=payload&updateMask.fieldPaths=updatedAt',
    );
    await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.session.idToken}',
      },
      body: jsonEncode({
        'fields': {
          'payload': {'stringValue': jsonEncode(_db)},
          'updatedAt': {'integerValue': _db['updatedAt'].toString()},
        }
      }),
    );
    setState(() {});
  }

  List<Map<String, dynamic>> get _sales =>
      ((_db['sales'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e)).toList();

  List<String> get _stores =>
      ((_db['stores'] as List?) ?? []).map((e) => e.toString()).toList();

  Widget _buildDailyTab() {
    final daySales = _sales.where((x) => x['date'] == _selectedDate).toList();
    final stores = {..._stores, ...daySales.map((e) => e['store'].toString())}.toList();

    return RefreshIndicator(
      onRefresh: _fetchFromCloud,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('📅 Кунлик: $_selectedDate',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              TextButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.tryParse(_selectedDate) ?? DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedDate =
                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                    });
                  }
                },
                icon: const Icon(Icons.calendar_month),
                label: const Text('Календар'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...stores.map((st) {
            final trips = daySales.where((x) => x['store'] == st).toList();
            final totalQty = trips.fold<num>(0, (s, x) => s + (x['qty'] ?? 0));
            final totalSum = trips.fold<num>(0, (s, x) => s + (x['total'] ?? 0));
            return Card(
              child: ListTile(
                title: Text('🏪 $st (${trips.length} марта)',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  trips.isEmpty
                      ? 'Нон берилмаган'
                      : trips
                          .asMap()
                          .entries
                          .map((e) =>
                              '${e.key + 1}-рейс (${e.value['createdAt'] ?? ''}): ${e.value['qty']} дона${(e.value['note'] ?? '').toString().isNotEmpty ? ' · 📝 ${e.value['note']}' : ''}')
                          .join('\n'),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$totalQty дона',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF256852))),
                    Text('${totalSum.round()} сўм', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAddSaleTab() {
    final stores = _stores.isEmpty ? ['Умумий'] : _stores;
    String selectedStore = stores.first;
    String saleType = 'cash';
    final qtyCtrl = TextEditingController(text: '30');
    final priceCtrl = TextEditingController(text: (_db['price'] ?? 30).toString());
    final noteCtrl = TextEditingController();

    return StatefulBuilder(builder: (context, setLocal) {
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const Text('🥖 Нон бериш / савдо', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedStore,
            decoration: const InputDecoration(labelText: 'Дўкон', border: OutlineInputBorder()),
            items: stores.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) => setLocal(() => selectedStore = v ?? selectedStore),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: qtyCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Нон сони', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: priceCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: '1 дона нархи', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: saleType,
            decoration: const InputDecoration(labelText: 'Тўлов тури', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'cash', child: Text('Нақд')),
              DropdownMenuItem(value: 'bank', child: Text('MBank')),
              DropdownMenuItem(value: 'credit', child: Text('Қарзга')),
              DropdownMenuItem(value: 'dad', child: Text('Дадамга')),
            ],
            onChanged: (v) => setLocal(() => saleType = v ?? 'cash'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: noteCtrl,
            decoration: const InputDecoration(
              labelText: 'Изоҳ (ихтиёрий)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF256852)),
            onPressed: () async {
              final qty = int.tryParse(qtyCtrl.text) ?? 0;
              final price = int.tryParse(priceCtrl.text) ?? 0;
              if (qty <= 0 || price <= 0) return;
              final now = DateTime.now();
              final entry = {
                'id': now.millisecondsSinceEpoch,
                'date': todayStr(),
                'store': selectedStore,
                'qty': qty,
                'price': price,
                'total': qty * price,
                'type': saleType,
                'note': noteCtrl.text.trim(),
                'createdAt':
                    '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}',
                'timestampMs': now.millisecondsSinceEpoch,
              };
              final list = List.from(_db['sales'] ?? []);
              list.insert(0, entry);
              _db['sales'] = list;
              _db['price'] = price;
              noteCtrl.clear();
              await _saveToCloud();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✔ Савдо сақланди ва сайт билан синхронланди!')),
                );
              }
            },
            child: const Text('Сақлаш'),
          ),
        ],
      );
    });
  }

  Widget _buildStatsTab() {
    final inRange = _sales.where((x) {
      final d = (x['date'] ?? '').toString();
      return d.compareTo(_statFrom) >= 0 && d.compareTo(_statTo) <= 0;
    }).toList();
    final qty = inRange.fold<num>(0, (s, x) => s + (x['qty'] ?? 0));
    final rev = inRange.fold<num>(0, (s, x) => s + (x['total'] ?? 0));

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('📊 Статистика (Оралиқ)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final p = await showDatePicker(
                    context: context,
                    initialDate: DateTime.tryParse(_statFrom) ?? DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (p != null) {
                    setState(() => _statFrom =
                        '${p.year}-${p.month.toString().padLeft(2, '0')}-${p.day.toString().padLeft(2, '0')}');
                  }
                },
                child: Text('Дан: $_statFrom'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final p = await showDatePicker(
                    context: context,
                    initialDate: DateTime.tryParse(_statTo) ?? DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (p != null) {
                    setState(() => _statTo =
                        '${p.year}-${p.month.toString().padLeft(2, '0')}-${p.day.toString().padLeft(2, '0')}');
                  }
                },
                child: Text('Гача: $_statTo'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Сотилган нон: $qty дона',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('Жами тушум: ${rev.round()} сўм',
                    style: const TextStyle(fontSize: 16, color: Color(0xFF256852))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🥖 НОН ҲИСОБ'),
        backgroundColor: const Color(0xFF122E26),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _syncing ? null : _fetchFromCloud, icon: const Icon(Icons.sync)),
          IconButton(onPressed: widget.onLogout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _buildDailyTab(),
          _buildAddSaleTab(),
          _buildStatsTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.calendar_today), label: 'Кунлик'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Нон'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Стат.'),
        ],
      ),
    );
  }
}
