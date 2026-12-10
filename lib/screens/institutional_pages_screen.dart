import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';

class InstitutionalPagesScreen extends StatefulWidget {
  const InstitutionalPagesScreen({super.key});
  @override
  State<InstitutionalPagesScreen> createState() =>
      _InstitutionalPagesScreenState();
}

class _InstitutionalPagesScreenState extends State<InstitutionalPagesScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _pages = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _pages = await _api.getList('paginas');
    } on DioException catch (e) {
      _error = e.response?.data is Map
          ? e.response!.data['message']?.toString()
          : 'Falha de conexão.';
    }
    if (mounted) setState(() => _loading = false);
  }

  IconData _icon(String value) => switch (value) {
    'info' => Icons.info_outline,
    'route' => Icons.route_outlined,
    'help' => Icons.help_outline,
    'gavel' => Icons.gavel_outlined,
    'lock' => Icons.lock_outline,
    _ => Icons.article_outlined,
  };
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Informações')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!),
                TextButton(
                  onPressed: _load,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _pages.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final page = _pages[i];
              return Card(
                color: Colors.white,
                child: ListTile(
                  leading: Icon(
                    _icon('${page['icone'] ?? ''}'),
                    color: AppColors.primary,
                  ),
                  title: Text(
                    '${page['titulo'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('${page['resumo'] ?? ''}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InstitutionalPageDetailScreen(
                        slug: '${page['slug']}',
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
  );
}

class InstitutionalPageDetailScreen extends StatefulWidget {
  final String slug;
  const InstitutionalPageDetailScreen({super.key, required this.slug});
  @override
  State<InstitutionalPageDetailScreen> createState() =>
      _InstitutionalPageDetailScreenState();
}

class _InstitutionalPageDetailScreenState
    extends State<InstitutionalPageDetailScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _page;
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await _api.get('paginas/${widget.slug}');
      if (result['pagina'] is Map) {
        _page = Map<String, dynamic>.from(result['pagina']);
      }
    } on DioException catch (e) {
      _error = e.response?.data is Map
          ? e.response!.data['message']?.toString()
          : 'Falha de conexão.';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${_page?['titulo'] ?? 'Informações'}')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null || _page == null
        ? Center(child: Text(_error ?? 'Página não encontrada.'))
        : ListView(
            padding: const EdgeInsets.all(18),
            children: [
              if (_page!['atualizado_em'] != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    'Atualizado em ${_page!['atualizado_em']}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ),
              for (final section in (_page!['secoes'] as List? ?? const []))
                if (section is Map) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 8),
                    child: Text(
                      '${section['titulo'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  if (section['texto'] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${section['texto']}',
                        style: const TextStyle(height: 1.55),
                      ),
                    ),
                  if (section['itens'] is List)
                    ...(section['itens'] as List).map((item) {
                      if (item is Map) {
                        return Card(
                          color: Colors.white,
                          child: ListTile(
                            title: Text(
                              '${item['p'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text('${item['r'] ?? ''}'),
                          ),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('•  '),
                            Expanded(
                              child: Text(
                                '$item',
                                style: const TextStyle(height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
            ],
          ),
  );
}
