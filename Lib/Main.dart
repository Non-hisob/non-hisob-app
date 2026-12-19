import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

const String kAppUrl = 'https://mykassa.online';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NonHisobWebApp());
}

class NonHisobWebApp extends StatelessWidget {
  const NonHisobWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'НОН ҲИСОБ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF256852)),
        useMaterial3: true,
      ),
      home: const NonHisobWebShell(),
    );
  }
}

class NonHisobWebShell extends StatefulWidget {
  const NonHisobWebShell({super.key});

  @override
  State<NonHisobWebShell> createState() => _NonHisobWebShellState();
}

class _NonHisobWebShellState extends State<NonHisobWebShell> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _hasError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF3F5F1))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress);
          },
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _hasError = false;
                _errorMessage = '';
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _progress = 100);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _hasError = true;
                _errorMessage = error.description;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(kAppUrl));
  }

  Future<void> _reload() async {
    setState(() {
      _hasError = false;
      _progress = 0;
    });
    await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF122E26),
        body: SafeArea(
          child: Stack(
            children: [
              if (!_hasError)
                RefreshIndicator(
                  onRefresh: _reload,
                  child: WebViewWidget(controller: _controller),
                )
              else
                _OfflineFallbackView(
                  message: _errorMessage,
                  onRetry: _reload,
                ),
              if (_progress > 0 && _progress < 100 && !_hasError)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    value: _progress / 100,
                    minHeight: 3,
                    backgroundColor: Colors.transparent,
                    color: const Color(0xFF349976),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineFallbackView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _OfflineFallbackView({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🥖', style: TextStyle(fontSize: 42)),
              const SizedBox(height: 10),
              const Text(
                'НОН ҲИСОБ',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF122E26),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Интернет уланмаган ёки сервер вақтинча жавоб бермаяпти.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF55665E)),
              ),
              if (message.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Color(0xFFB54D43)),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onRetry,
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF256852)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Қайта уриниш'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
