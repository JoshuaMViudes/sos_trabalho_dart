import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import 'public_profile_screen.dart';
import 'chat_detail_screen.dart';

class JobCandidatesScreen extends StatefulWidget {
  final int jobId;
  final String jobTitle;

  const JobCandidatesScreen({
    super.key,
    required this.jobId,
    required this.jobTitle,
  });

  @override
  State<JobCandidatesScreen> createState() => _JobCandidatesScreenState();
}

class _JobCandidatesScreenState extends State<JobCandidatesScreen> {
  final ApiService _api = ApiService();

  List<Map<String, dynamic>> _candidates = [];
  bool _loading = true;
  String? _error;
  final Set<int> _updating = {};

  @override
  void initState() {
    super.initState();
    _loadCandidates();
  }

  Future<void> _loadCandidates() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      _candidates = await _api.getList(
        'minhas-vagas/${widget.jobId}/candidatos',
      );
    } on DioException catch (error) {
      final data = error.response?.data;
      _error = data is Map && data['message'] != null
          ? data['message'].toString()
          : error.response == null
          ? 'Não foi possível conectar ao servidor.'
          : 'Não foi possível carregar os candidatos.';
    } catch (_) {
      _error = 'Não foi possível carregar os candidatos.';
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _changeStatus(
    Map<String, dynamic> application,
    String status,
  ) async {
    final id = int.tryParse('${application['id']}');
    if (id == null || _updating.contains(id)) return;

    setState(() => _updating.add(id));

    try {
      await _api.patch('candidaturas/$id/status', data: {'status': status});

      final index = _candidates.indexWhere((item) => '${item['id']}' == '$id');
      if (index >= 0) {
        _candidates[index] = {..._candidates[index], 'status': status};
      }

      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status atualizado: ${_statusLabel(status)}.'),
          action: status == 'aprovado'
              ? SnackBarAction(
                  label: 'CONVERSAR',
                  onPressed: () => _openChat(
                    application['candidato'] is Map
                        ? Map<String, dynamic>.from(
                            application['candidato'] as Map,
                          )
                        : <String, dynamic>{},
                  ),
                )
              : null,
        ),
      );
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      final message = data is Map && data['message'] != null
          ? data['message'].toString()
          : 'Não foi possível atualizar a candidatura.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _updating.remove(id));
    }
  }

  Future<void> _openChat(Map<String, dynamic> candidate) async {
    final id = int.tryParse('${candidate['id']}') ?? 0;
    if (id <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível identificar o candidato.'),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          userId: id,
          name: '${candidate['name'] ?? 'Candidato'}',
        ),
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'aprovado':
        return 'Aprovada';
      case 'rejeitado':
        return 'Rejeitada';
      default:
        return 'Pendente';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'aprovado':
        return AppColors.success;
      case 'rejeitado':
        return Colors.red.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Candidatos'),
        actions: [
          const AppMenuButton(),
          IconButton(
            onPressed: _loading ? null : _loadCandidates,
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _loadCandidates,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            )
          : _candidates.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.people_outline,
                      size: 60,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Esta vaga ainda não recebeu candidaturas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.navy, fontSize: 16),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadCandidates,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.jobTitle,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_candidates.length} candidatura(s)',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  for (final item in _candidates) _candidateCard(item),
                ],
              ),
            ),
    );
  }

  Widget _candidateCard(Map<String, dynamic> item) {
    final candidate = item['candidato'] is Map
        ? Map<String, dynamic>.from(item['candidato'] as Map)
        : <String, dynamic>{};
    final name = '${candidate['name'] ?? 'Candidato'}';
    final photo = '${candidate['foto_url'] ?? ''}';
    final status = '${item['status'] ?? 'pendente'}';
    final message = '${item['mensagem'] ?? ''}';
    final id = int.tryParse('${item['id']}') ?? -1;
    final busy = _updating.contains(id);

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: AppColors.canvas,
                  backgroundImage: photo.isNotEmpty
                      ? NetworkImage(photo)
                      : null,
                  child: photo.isEmpty
                      ? Text(
                          name.isEmpty ? '?' : name[0].toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.navy,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                          fontSize: 16,
                        ),
                      ),
                      if ('${candidate['cargo'] ?? ''}'.isNotEmpty)
                        Text(
                          '${candidate['cargo']}',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                    ],
                  ),
                ),
                _CandidateStatus(
                  label: _statusLabel(status),
                  color: _statusColor(status),
                ),
              ],
            ),
            if (message.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Mensagem do candidato',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 5),
              Text(message),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: candidate.isEmpty
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PublicProfileScreen(user: candidate),
                        ),
                      );
                    },
              icon: const Icon(Icons.person_outline),
              label: const Text('Ver perfil'),
            ),
            if (status == 'aprovado') ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy ? null : () => _openChat(candidate),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Conversar / negociar próximos passos'),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (busy)
              const Center(child: CircularProgressIndicator())
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (status != 'aprovado')
                    FilledButton.icon(
                      onPressed: () => _changeStatus(item, 'aprovado'),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Aprovar'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
                      ),
                    ),
                  if (status != 'rejeitado')
                    OutlinedButton.icon(
                      onPressed: () => _changeStatus(item, 'rejeitado'),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Rejeitar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                      ),
                    ),
                  if (status != 'pendente')
                    TextButton(
                      onPressed: () => _changeStatus(item, 'pendente'),
                      child: const Text('Voltar para pendente'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _CandidateStatus extends StatelessWidget {
  final String label;
  final Color color;

  const _CandidateStatus({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
