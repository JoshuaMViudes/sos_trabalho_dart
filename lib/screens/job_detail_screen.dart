import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../theme.dart';

class JobDetailScreen extends StatefulWidget {
  final Job job;

  const JobDetailScreen({super.key, required this.job});

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  final _api = ApiService();
  late Job _job;
  late bool _favorited;
  bool _busy = false;
  bool _favoriteBusy = false;

  @override
  void initState() {
    super.initState();
    _job = widget.job;
    _favorited = widget.job.favorited;
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final response = await _api.get('vagas/${_job.id}');
      if (!mounted || response['vaga'] is! Map) return;
      setState(() {
        _job = Job.fromJson(Map<String, dynamic>.from(response['vaga']));
        _favorited = _job.favorited;
      });
    } catch (_) {
      // Mantém os dados recebidos na listagem se a atualização falhar.
    }
  }

  Future<void> _toggleFavorite() async {
    if (_favoriteBusy) return;
    setState(() => _favoriteBusy = true);
    try {
      final response = await _api.post('favoritos/${_job.id}/toggle');
      if (!mounted) return;
      setState(() => _favorited = response['favoritada'] == true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message']?.toString() ?? 'Favoritos atualizados.',
          ),
        ),
      );
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            data is Map
                ? data['message']?.toString() ?? 'Não foi possível atualizar favoritos.'
                : 'Falha de conexão.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _favoriteBusy = false);
    }
  }

  Future<void> _apply() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar candidatura'),
        content: Text(
          'Você está prestes a se candidatar à vaga "${_job.title}". '
          'Confira se seus dados de perfil estão atualizados antes de continuar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Revisar depois'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar envio'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final response = await _api.post('vagas/${_job.id}/candidatar');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message']?.toString() ?? 'Candidatura enviada.',
          ),
        ),
      );
      await _refresh();
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            data is Map
                ? data['message']?.toString() ?? 'Não foi possível candidatar-se.'
                : 'Falha de conexão.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes da Vaga'),
        actions: [
          IconButton(
            tooltip: _favorited
                ? 'Remover dos favoritos'
                : 'Adicionar aos favoritos',
            onPressed: _favoriteBusy ? null : _toggleFavorite,
            icon: Icon(
              _favorited ? Icons.favorite : Icons.favorite_border,
              color: _favorited ? Colors.red : null,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            _job.title,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(_job.company),
          const SizedBox(height: 16),
          Text('Local: ${_job.location}'),
          Text('Pagamento: ${_job.payment}'),
          const Divider(height: 30),
          const Text(
            'Descrição',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(_job.description),
          const SizedBox(height: 24),
          if (_job.mine)
            const Text('Esta vaga foi anunciada por você.')
          else
            FilledButton(
              onPressed: _busy || _job.raw['candidatura'] != null
                  ? null
                  : _apply,
              child: Text(
                _busy
                    ? 'Enviando...'
                    : _job.raw['candidatura'] != null
                        ? 'Você já se candidatou'
                        : 'Candidatar-me agora',
              ),
            ),
        ],
      ),
    );
  }
}
