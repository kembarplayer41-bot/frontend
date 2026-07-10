// -----------------------------------------------------------------------
// Aplikasi Flutter: Sistem Deteksi & Pemfilteran Iklan (Client Windows Desktop)
//
// Alur:
//   1. Pengguna mengisi alamat server API (backend Node.js/Express) dan
//      URL website yang ingin dibuka.
//   2. Aplikasi memanggil GET {apiBase}/api/filter?url=... untuk mendapat
//      statistik jumlah elemen iklan yang berhasil difilter (JSON).
//   3. Aplikasi memuat "viewUrl" (halaman HTML yang sudah bersih dari iklan,
//      dihasilkan oleh endpoint /view di server yang sama) ke dalam WebView Windows.
// -----------------------------------------------------------------------

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:webview_windows/webview_windows.dart'; // Menggunakan package Windows

void main() {
  runApp(const AdFilterApp());
}

class AdFilterApp extends StatelessWidget {
  const AdFilterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Deteksi & Pemfilteran Iklan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF5EEAD4),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

/// Model statistik hasil pemfilteran, sesuai field JSON dari server.js.
class FilterStats {
  final int removedByClassId;
  final int removedByDomain;
  final int removedByDataAttr;
  final int removedScriptsGeneral;
  final int removedInlineHandlers;
  final int removedMetaRefresh;
  final int totalRemoved;

  FilterStats({
    required this.removedByClassId,
    required this.removedByDomain,
    required this.removedByDataAttr,
    required this.removedScriptsGeneral,
    required this.removedInlineHandlers,
    required this.removedMetaRefresh,
    required this.totalRemoved,
  });

  factory FilterStats.fromJson(Map<String, dynamic> json) {
    return FilterStats(
      removedByClassId: (json['removedByClassId'] ?? 0) as int,
      removedByDomain: (json['removedByDomain'] ?? 0) as int,
      removedByDataAttr: (json['removedByDataAttr'] ?? 0) as int,
      removedScriptsGeneral: (json['removedScriptsGeneral'] ?? 0) as int,
      removedInlineHandlers: (json['removedInlineHandlers'] ?? 0) as int,
      removedMetaRefresh: (json['removedMetaRefresh'] ?? 0) as int,
      totalRemoved: (json['totalRemoved'] ?? 0) as int,
    );
  }

  int get elemenIklan => removedByClassId + removedByDomain + removedByDataAttr;
  int get skripRedirect => removedScriptsGeneral + removedMetaRefresh;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Karena berjalan di sesama sistem Windows Desktop,
  // kita bisa langsung menembak localhost komputer dengan aman.
  final TextEditingController _apiBaseController =
      TextEditingController(text: 'http://localhost:3000');
  final TextEditingController _urlController = TextEditingController();

  // Memakai WebviewController milik webview_windows
  final WebviewController _webViewController = WebviewController();

  FilterStats? _stats;
  bool _isLoading = false;
  bool _isWebViewInitialized = false;
  bool _hasLoadedUrl = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeWindowsWebView();
  }

  // WebView Windows mendambakan inisialisasi runtime di awal runtime
  Future<void> _initializeWindowsWebView() async {
    try {
      await _webViewController.initialize();
      setState(() {
        _isWebViewInitialized = true;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Gagal memuat komponen WebView Windows: $e';
      });
    }
  }

  Future<void> _filterAndOpen() async {
    final apiBase =
        _apiBaseController.text.trim().replaceAll(RegExp(r'/+$'), '');
    final targetUrl = _urlController.text.trim();

    if (apiBase.isEmpty) {
      setState(() => _errorMessage = 'Alamat server API belum diisi.');
      return;
    }
    if (targetUrl.isEmpty ||
        !(targetUrl.startsWith('http://') ||
            targetUrl.startsWith('https://'))) {
      setState(() =>
          _errorMessage = 'URL harus dimulai dengan http:// atau https://');
      return;
    }
    if (!_isWebViewInitialized) {
      setState(() =>
          _errorMessage = 'Komponen WebView Windows belum siap digunakan.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _stats = null;
    });

    try {
      final apiUrl = Uri.parse(
          '$apiBase/api/filter?url=${Uri.encodeComponent(targetUrl)}');
      final response =
          await http.get(apiUrl).timeout(const Duration(seconds: 20));

      final Map<String, dynamic> data =
          json.decode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || data['success'] != true) {
        setState(() {
          _isLoading = false;
          _errorMessage = (data['message'] as String?) ??
              'Gagal memproses URL (status ${response.statusCode}).';
        });
        return;
      }

      final stats = FilterStats.fromJson(data['stats'] as Map<String, dynamic>);
      final viewUrl = data['viewUrl'] as String;

      // Memuat halaman bersih (viewUrl) ke dalam komponen Windows
      await _webViewController.loadUrl(viewUrl);

      setState(() {
        _stats = stats;
        _hasLoadedUrl = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Tidak bisa terhubung ke server API.\n($e)';
      });
    }
  }

  @override
  void dispose() {
    _apiBaseController.dispose();
    _urlController.dispose();
    _webViewController
        .dispose(); // Wajib didispose demi menghindari memory leak
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deteksi & Pemfilteran Iklan')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _apiBaseController,
              decoration: const InputDecoration(
                labelText: 'Alamat Server API',
                hintText: 'contoh: http://localhost:3000',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'URL website yang ingin difilter',
                hintText: 'https://contoh-situs.com',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _filterAndOpen,
                icon: _isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.shield_outlined),
                label: Text(_isLoading ? 'Memfilter...' : 'Filter & Buka'),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(_errorMessage!,
                  style: const TextStyle(color: Colors.redAccent)),
            ],
            if (_stats != null) ...[
              const SizedBox(height: 12),
              _buildStatsCard(_stats!),
            ],
            const SizedBox(height: 12),
            Expanded(
              child: !_hasLoadedUrl
                  ? const Center(
                      child: Text(
                        'Belum ada halaman yang dibuka.\nMasukkan URL lalu tekan "Filter & Buka".',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      // Memanggil widget penampil Webview khusus sistem operasi Windows
                      child: Webview(_webViewController),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _buildStatsCard(FilterStats stats) {
  return Card(
    color: const Color(0xFF111827),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield, color: Color(0xFF5EEAD4), size: 18),
              const SizedBox(width: 6),
              Text(
                '${stats.totalRemoved} elemen dibersihkan',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _statText('Elemen iklan', stats.elemenIklan),
              _statText('Skrip/redirect', stats.skripRedirect),
              _statText('Handler klik', stats.removedInlineHandlers),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _statText(String label, int value) {
  return Text('$label: $value',
      style: TextStyle(color: Colors.grey[400], fontSize: 12));
}
