import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../services/api_service.dart';
import '../theme.dart';

class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  final _api = ApiService();

  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;
  final Set<int> _cancelling = <int>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _api.getList('candidaturas');

      if (mounted) {
        setState(() {
          _items = data;
          _loading = false;
          _error = null;
        });
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.response?.data is Map
              ? e.response!.data['message']?.toString()
              : 'Falha de conexão';
        });
      }
    }
  }

  Future<void> _cancel(int id) async {
    if (_cancelling.contains(id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar candidatura?'),
        content: const Text('Tem certeza de que deseja cancelar esta candidatura? Essa ação não poderá ser desfeita.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Voltar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirmar cancelamento')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling.add(id));
    try {
      await _api.delete('candidaturas/$id');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Candidatura cancelada.')));
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.response?.data is Map
                  ? e.response!.data['message']?.toString() ?? 'Erro'
                  : 'Falha ao cancelar',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Minhas Candidaturas')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(
                          child: Text(
                            'Você ainda não se candidatou a nenhuma vaga.',
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, i) => const Divider(),
                      itemBuilder: (context, i) {
                        final c = _items[i];
                        final v = c['vaga'] is Map ? c['vaga'] as Map : {};

                        final status = '${c['status'] ?? 'pendente'}';
                        final id = int.tryParse('${c['id']}') ?? 0;

                        return ListTile(
                          leading: const Icon(
                            Icons.work_outline,
                            color: AppColors.primary,
                          ),
                          title: Text('${v['titulo'] ?? 'Vaga'}'),
                          subtitle: Text(
                            'Status: $status\n'
                            '${v['localizacao'] ?? ''}',
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Cancelar candidatura',
                            onPressed: id > 0 && !_cancelling.contains(id) ? () => _cancel(id) : null,
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
