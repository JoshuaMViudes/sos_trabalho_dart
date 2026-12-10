import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import 'public_profile_screen.dart';

class CompaniesScreen extends StatefulWidget {
  const CompaniesScreen({super.key});
  @override
  State<CompaniesScreen> createState() => _CompaniesScreenState();
}

class _CompaniesScreenState extends State<CompaniesScreen> {
  final _api = ApiService();
  final _search = TextEditingController();
  List<Map<String, dynamic>> _companies = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _companies = await _api.getList(
        'empresas',
        queryParameters: {
          if (_search.text.trim().isNotEmpty) 'busca': _search.text.trim(),
        },
      );
    } on DioException catch (e) {
      _error = e.response?.data is Map
          ? (e.response!.data['message']?.toString() ??
                'Não foi possível carregar as empresas.')
          : 'Falha de conexão com o Laravel.';
    } catch (_) {
      _error = 'Não foi possível carregar as empresas.';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      actions: const [AppMenuButton()],
      title: const Text('Empresas'),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Buscar empresa ou cidade',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _load,
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                )
              : _companies.isEmpty
              ? const Center(child: Text('Nenhuma empresa encontrada.'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: _companies.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final company = _companies[index];
                      final id = int.tryParse('${company['id']}') ?? 0;
                      final name = '${company['name'] ?? 'Empresa'}';
                      final photo = '${company['foto_url'] ?? ''}';
                      final location = [company['cidade'], company['sigla']]
                          .where((v) => v != null && '$v'.trim().isNotEmpty)
                          .join(' - ');
                      return Card(
                        color: Colors.white,
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: CircleAvatar(
                            radius: 27,
                            backgroundColor: AppColors.canvas,
                            backgroundImage: photo.isNotEmpty
                                ? NetworkImage(photo)
                                : null,
                            child: photo.isEmpty
                                ? const Icon(
                                    Icons.business,
                                    color: AppColors.primary,
                                  )
                                : null,
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.navy,
                            ),
                          ),
                          subtitle: Text(
                            '${location.isEmpty ? 'Localização não informada' : location}\n${company['vagas_abertas'] ?? 0} vagas abertas • ★ ${company['media_avaliacoes'] ?? '0.0'}',
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: id <= 0
                              ? null
                              : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PublicProfileScreen(
                                      user: Map<String, dynamic>.from(company),
                                    ),
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    ),
  );
}
