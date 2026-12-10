import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../widgets/app_menu_button.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'job_detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _api = ApiService();
  List<Job> _jobs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final items = await _api.getList('favoritos');
      if (!mounted) return;
      setState(() {
        _jobs = items.map(Job.fromJson).toList();
        _loading = false;
        _error = null;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.response?.data is Map
            ? e.response!.data['message']?.toString()
            : 'Não foi possível carregar os favoritos. Verifique sua conexão.';
      });
    }
  }

  Future<void> _remove(Job job) async {
    try {
      await _api.post('favoritos/${job.id}/toggle');
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vaga removida dos favoritos.')),
        );
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            data is Map
                ? data['message']?.toString() ?? 'Não foi possível remover.'
                : 'Falha de conexão.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vagas favoritas'),
        actions: const [AppMenuButton()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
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
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: _jobs.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(
                          child: Text('Você ainda não salvou nenhuma vaga.'),
                        ),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _jobs.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final job = _jobs[index];
                        return ListTile(
                          leading: const Icon(
                            Icons.work_outline,
                            color: AppColors.primary,
                          ),
                          title: Text(job.title),
                          subtitle: Text('${job.company} • ${job.location}'),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => JobDetailScreen(job: job),
                              ),
                            );
                            _load();
                          },
                          trailing: IconButton(
                            tooltip: 'Remover dos favoritos',
                            icon: const Icon(Icons.favorite, color: Colors.red),
                            onPressed: () => _remove(job),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
