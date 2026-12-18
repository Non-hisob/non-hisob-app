import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kFirebaseApiKey = 'AIzaSyAcwQtvhJB_LbS1Inzkaoh9IzV_vPC9YgE';
const String kFirebaseProjectId = 'non-hisob-f5f7a';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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

  const UserSession({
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
        uid: (m['uid'] ?? '').toString(),
        email: (m['email'] ?? '').toString(),
        idToken: (m['idToken'] ?? '').toString(),
        refreshToken: (m['refreshToken'] ?? '').toString(),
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
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('nh_session_v2');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _session = UserSession.fromJson(decoded);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveSession(UserSession s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nh_session_v2', jsonEncode(s.toJson()));
    if (mounted) setState(() => _session = s);
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('nh_session_v2');
    if (mounted) setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_session == null) {
      return AuthScreen(onLogin: _saveSession);
    }
    return MainDashboard(session: _session!, onLogout: _logout);
  }
}

class AuthScreen extends StatefulWidget {
  final ValueChanged<UserSession> onLogin;
  const AuthScreen({super.key, required this.onLogin});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _loginCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  String _toEmail(String raw) {
    final t = raw.trim().toLowerCase();
    if (t.contains('@')) return t;
    final clean = t.replaceAll(RegExp(r'[^a-z0-9._-]'), '');
    return '$clean@nonhisob.app';
  }

  Future<void> _submit() async {
    final email = _toEmail(_loginCtrl.text);
    final pass = _passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Логин ва паролни киритинг');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final uri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$kFirebaseApiKey',
      );
      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': pass,
          'returnSecureToken': true,
        }),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode != 200 || data is! Map<String, dynamic>) {
        setState(() {
          _error = (data is Map && data['error'] is Map)
              ? (data['error']['message'] ?? 'Киришда хатолик').toString()
              : 'Киришда хатолик';
        });
        return;
      }

      widget.onLogin(
        UserSession(
          uid: (data['localId'] ?? '').toString(),
          email: (data['email'] ?? email).toString(),
          idToken: (data['idToken'] ?? '').toString(),
          refreshToken: (data['refreshToken'] ?? '').toString(),
        ),
      );
    } catch (e) {
      setState(() => _error = 'Тармоқ хатолиги: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _loginCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '🥖 НОН ҲИСОБ',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF122E26),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Сайт билан битта Firebase базада',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _loginCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Логин ёки Email',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Пароль',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: _loading ? null : _submit,
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF256852)),
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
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

String formatDateYmd(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

class MainDashboard extends StatefulWidget {
  final UserSession session;
  final VoidCallback onLogout;
  const MainDashboard({super.key, required this.session, required this.onLogout});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _index = 0;
  bool _syncing = false;
  String _selectedDate = formatDateYmd(DateTime.now());
  String _rangeFrom = formatDateYmd(DateTime.now().subtract(const Duration(days: 7)));
  String _rangeTo = formatDateYmd(DateTime.now());

  Map<String, dynamic> _db = {
    'stores': ['Сузоқ маҳалла', 'Барака', 'Аббос'],
    'sales': <dynamic>[],
    'payments': <dynamic>[],
    'expenses': <dynamic>[],
    'dadPayments': <dynamic>[],
    'price': 30,
  };

  @override
  void initState() {
    super.initState();
    _pullCloud();
  }

  Future<void> _pullCloud() async {
    setState(() => _syncing = true);
    try {
      final uri = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$kFirebaseProjectId/databases/(default)/documents/users/${widget.session.uid}',
      );
      final res = await http.get(
        uri,
        headers: {'Authorization': 'Bearer ${widget.session.idToken}'},
      );
      if (res.statusCode == 200) {
        final doc = jsonDecode(res.body);
        final payload = doc['fields']?['payload']?['stringValue'];
        if (payload is String && payload.isNotEmpty) {
          final parsed = jsonDecode(payload);
          if (parsed is Map<String, dynamic> && mounted) {
            setState(() => _db = parsed);
          }
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _pushCloud() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _db['updatedAt'] = nowMs;
    final uri = Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$kFirebaseProjectId/databases/(default)/documents/users/${widget.session.uid}?updateMask.fieldPaths=payload&updateMask.fieldPaths=updatedAt',
    );
    await http.patch(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.session.idToken}',
      },
      body: jsonEncode({
        'fields': {
          'payload': {'stringValue': jsonEncode(_db)},
          'updatedAt': {'integerValue': nowMs.toString()},
        }
      }),
    );
    if (mounted) setState(() {});
  }

  List<Map<String, dynamic>> get _sales {
    final raw = _db['sales'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  List<String> get _stores {
    final raw = _db['stores'];
    if (raw is! List) return const ['Умумий'];
    final list = raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    return list.isEmpty ? const ['Умумий'] : list;
  }

  num _numVal(dynamic v) {
    if (v is num) return v;
    return num.tryParse(v?.toString() ?? '0') ?? 0;
  }

  Widget _dailyView() {
    final daySales = _sales.where((s) => (s['date'] ?? '').toString() == _selectedDate).toList();
    final storeNames = <String>{
      ..._stores,
      ...daySales.map((s) => (s['store'] ?? 'Умумий').toString()),
    }.toList();

    return RefreshIndicator(
      onRefresh: _pullCloud,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '📅 Кунлик: $_selectedDate',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.tryParse(_selectedDate) ?? DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2032),
                  );
                  if (picked != null && mounted) {
                    setState(() => _selectedDate = formatDateYmd(picked));
                  }
                },
                icon: const Icon(Icons.calendar_today),
                label: const Text('Сана'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...storeNames.map((store) {
            final trips = daySales.where((s) => (s['store'] ?? '').toString() == store).toList();
            final qty = trips.fold<num>(0, (acc, item) => acc + _numVal(item['qty']));
            final total = trips.fold<num>(0, (acc, item) => acc + _numVal(item['total']));
            final details = trips.isEmpty
                ? 'Бу кун нон берилмаган'
                : trips.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final item = entry.value;
                    final note = (item['note'] ?? '').toString().trim();
                    final time = (item['createdAt'] ?? '').toString();
                    return '$idx-рейс ($time): ${_numVal(item['qty']).round()} дона${note.isNotEmpty ? ' · 📝 $note' : ''}';
                  }).join('\n');

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text('🏪 $store (${trips.length} марта)',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(details),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${qty.round()} дона',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF256852))),
                    Text('${total.round()} сўм', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _addSaleView() {
    final stores = _stores;
    String selectedStore = stores.first;
    String saleType = 'cash';
    final qtyCtrl = TextEditingController(text: '30');
    final priceCtrl = TextEditingController(text: _numVal(_db['price'] ?? 30).round().toString());
    final noteCtrl = TextEditingController();

    return StatefulBuilder(
      builder: (context, setLocal) {
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Text('🥖 Нон бериш / савдо',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
              decoration: const InputDecoration(labelText: 'Изоҳ (ихтиёрий)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF256852)),
                onPressed: () async {
                  final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                  final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                  if (qty <= 0 || price <= 0) return;

                  final now = DateTime.now();
                  final entry = {
                    'id': now.millisecondsSinceEpoch,
                    'date': formatDateYmd(now),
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

                  final list = List<dynamic>.from((_db['sales'] as List?) ?? const []);
                  list.insert(0, entry);
                  _db['sales'] = list;
                  _db['price'] = price;
                  noteCtrl.clear();

                  await _pushCloud();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('✔ Савдо сақланди ва синхронланди')),
                    );
                  }
                },
                child: const Text('Сақлаш'),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statsView() {
    final filtered = _sales.where((s) {
      final d = (s['date'] ?? '').toString();
      return d.compareTo(_rangeFrom) >= 0 && d.compareTo(_rangeTo) <= 0;
    }).toList();

    final totalQty = filtered.fold<num>(0, (acc, item) => acc + _numVal(item['qty']));
    final totalSum = filtered.fold<num>(0, (acc, item) => acc + _numVal(item['total']));

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('📊 Статистика', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final p = await showDatePicker(
                    context: context,
                    initialDate: DateTime.tryParse(_rangeFrom) ?? DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2032),
                  );
                  if (p != null && mounted) {
                    setState(() => _rangeFrom = formatDateYmd(p));
                  }
                },
                child: Text('Дан: $_rangeFrom'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final p = await showDatePicker(
                    context: context,
                    initialDate: DateTime.tryParse(_rangeTo) ?? DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2032),
                  );
                  if (p != null && mounted) {
                    setState(() => _rangeTo = formatDateYmd(p));
                  }
                },
                child: Text('Гача: $_rangeTo'),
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
                Text('Сотилган нон: ${totalQty.round()} дона',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('Жами тушум: ${totalSum.round()} сўм',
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
          IconButton(
            onPressed: _syncing ? null : _pullCloud,
            icon: const Icon(Icons.sync),
          ),
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          _dailyView(),
          _addSaleView(),
          _statsView(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.calendar_today), label: 'Кунлик'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Нон'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Стат.'),
        ],
      ),
    );
  }
}
