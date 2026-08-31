import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

const String _defaultBaseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'http://localhost:8000',
);

class PagedDebiturListPage extends StatefulWidget {
  const PagedDebiturListPage({super.key, this.baseUrl = _defaultBaseUrl});

  final String baseUrl;

  @override
  State<PagedDebiturListPage> createState() => _PagedDebiturListPageState();
}

class _PagedDebiturListPageState extends State<PagedDebiturListPage> {
  final int _limit = 7;
  int _page = 1;
  int _totalPages = 0;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(1));
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = HttpClient();
    try {
      final base = (widget.baseUrl.isEmpty ? 'http://localhost:8000' : widget.baseUrl).replaceAll(RegExp(r'/+$'), '');
      final uri = Uri.parse('$base/api/v1/debiturs?limit=$_limit&page=$page');
      final request = await client.getUrl(uri);
      request.headers.set('accept', 'application/json');
      final response = await request.close();
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      final dynamic body = jsonDecode(await response.transform(utf8.decoder).join());
      List<Map<String, dynamic>> results;
      int count;
      if (body is List) {
        results = body.cast<Map<String, dynamic>>();
        count = results.length;
      } else if (body is Map<String, dynamic>) {
        final raw = body['results'] ?? body['data'] ?? body['items'] ?? <Map<String, dynamic>>[];
        results = raw is List ? raw.cast<Map<String, dynamic>>() : [];
        final rawCount = body['count'] ?? body['total'] ?? results.length;
        count = rawCount is int ? rawCount : int.tryParse(rawCount.toString()) ?? results.length;
      } else {
        results = [];
        count = 0;
      }
      if (!mounted) return;
      setState(() {
        _items = results;
        _page = page;
        _totalPages = count == 0 ? 0 : (count / _limit).ceil();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _items = [];
        _totalPages = 0;
      });
    } finally {
      client.close();
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<int> _pageNumbers() {
    if (_totalPages <= 7) {
      return List.generate(_totalPages, (i) => i + 1);
    }
    final numbers = <int>[];
    final start = _page - 2 > 1 ? _page - 2 : 1;
    final end = _page + 2 < _totalPages ? _page + 2 : _totalPages;
    if (start > 1) {
      numbers.add(1);
      if (start > 2) {
        numbers.add(-1);
      }
    }
    for (var p = start; p <= end; p++) {
      numbers.add(p);
    }
    if (end < _totalPages) {
      if (end < _totalPages - 1) {
        numbers.add(-1);
      }
      numbers.add(_totalPages);
    }
    return numbers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('List Debitur')),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _buildBody(),
          ),
          _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.red)),
            TextButton(
              onPressed: _loading ? null : () => _load(_page),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(child: Text('Tidak ada data debitur.'));
    }
    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, index) {
        final item = _items[index];
        return ListTile(
          title: Text(item['peminjam1']?.toString() ?? 'Debitur'),
          subtitle: Text(item['no_debitur']?.toString() ?? '-'),
        );
      },
    );
  }

  Widget _buildPagination() {
    if (_totalPages == 0) {
      return const SizedBox.shrink();
    }
    final canNavigate = !_loading;
    return SafeArea(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: canNavigate && _page > 1 ? () => _load(_page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            ..._pageNumbers().map(
              (p) => p == -1 ? _buildEllipsis() : _buildPageButton(p),
            ),
            IconButton(
              onPressed: canNavigate && _page < _totalPages ? () => _load(_page + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageButton(int page) {
    final current = page == _page;
    return InkWell(
      onTap: current || _loading ? null : () => _load(page),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: current ? const Color(0xFF0e44c2) : Colors.white,
          border: Border.all(color: const Color(0xFFDDDDDD)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          '$page',
          style: TextStyle(
            color: current ? Colors.white : const Color(0xFF0e44c2),
            fontWeight: current ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildEllipsis() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      constraints: const BoxConstraints(minWidth: 24, minHeight: 36),
      alignment: Alignment.center,
      child: const Text('...', style: TextStyle(color: Colors.grey)),
    );
  }
}
