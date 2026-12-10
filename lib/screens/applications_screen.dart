import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import 'chat_detail_screen.dart';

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
      if (!mounted) return;
      setState(() {
        _items = data;
        _loading = false;
        _error = null;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.response?.data is Map
            ? e.response!.data['message']?.toString()
            : 'Falha de conexão. Verifique sua internet.';
      });
    }
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar todas as candidaturas?'),
        content: const Text(
          'Todas as suas candidaturas serão removidas. Essa ação não poderá ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancelar todas'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _api.delete('candidaturas');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Todas as candidaturas foram canceladas.'),
          ),
        );
      }
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorMessage(e, 'Não foi possível cancelar.')),
          ),
        );
      }
    }
  }

  Future<void> _cancel(int id) async {
    if (_cancelling.contains(id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar candidatura?'),
        content: const Text(
          'Tem certeza de que deseja cancelar esta candidatura?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling.add(id));
    try {
      await _api.delete('candidaturas/$id');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Candidatura cancelada.')));
      }
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_errorMessage(e, 'Falha ao cancelar.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling.remove(id));
    }
  }

  String _errorMessage(DioException e, String fallback) {
    final data = e.response?.data;
    return data is Map ? '${data['message'] ?? fallback}' : fallback;
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'aprovado':
        return 'Aprovada';
      case 'rejeitado':
        return 'Não selecionada';
      default:
        return 'Em análise';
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

  Future<void> _openChat(Map<String, dynamic> advertiser) async {
    final id = int.tryParse('${advertiser['id']}') ?? 0;
    if (id <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível identificar o anunciante.'),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          userId: id,
          name: '${advertiser['nome'] ?? 'Anunciante'}',
        ),
      ),
    );
    if (mounted) _load();
  }

  Widget _statusPill(String status) {
    final color = _statusColor(status);
    final icon = status == 'aprovado'
        ? Icons.check_circle_outline
        : status == 'rejeitado'
        ? Icons.cancel_outlined
        : Icons.schedule;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            _statusLabel(status),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _applicationCard(Map<String, dynamic> item) {
    final vacancy = item['vaga'] is Map
        ? Map<String, dynamic>.from(item['vaga'] as Map)
        : <String, dynamic>{};
    final advertiser = item['anunciante'] is Map
        ? Map<String, dynamic>.from(item['anunciante'] as Map)
        : <String, dynamic>{};
    final status = '${item['status'] ?? 'pendente'}';
    final id = int.tryParse('${item['id']}') ?? 0;
    final salary = vacancy['salario'];
    final location = '${vacancy['localizacao'] ?? ''}';
    final advertiserPhoto = '${advertiser['foto_url'] ?? ''}';
    final approved = status == 'aprovado';

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.work_outline_rounded,
                    color: AppColors.brand,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vacancy['titulo'] ?? 'Vaga'}',
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (advertiser['nome'] != null)
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 9,
                              backgroundColor: AppColors.canvas,
                              backgroundImage: advertiserPhoto.isNotEmpty
                                  ? NetworkImage(advertiserPhoto)
                                  : null,
                              child: advertiserPhoto.isEmpty
                                  ? const Icon(
                                      Icons.business_outlined,
                                      size: 11,
                                      color: AppColors.primary,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${advertiser['nome']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Cancelar candidatura',
                  onPressed: id > 0 && !_cancelling.contains(id)
                      ? () => _cancel(id)
                      : null,
                  icon: _cancelling.contains(id)
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.more_vert_rounded,
                          color: AppColors.muted,
                        ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _statusPill(status),
                if (location.isNotEmpty)
                  _metaChip(Icons.location_on_outlined, location),
                if (salary != null && '$salary' != '0')
                  _metaChip(
                    Icons.payments_outlined,
                    'R\$ ${salary.toString()}',
                  ),
              ],
            ),
            if (approved) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openChat(advertiser),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Conversar com o anunciante'),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Sua candidatura foi aprovada. Combine os próximos passos pelo chat.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ] else if (status == 'rejeitado') ...[
              const SizedBox(height: 12),
              const Text(
                'Agradecemos seu interesse. Continue acompanhando novas oportunidades.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metaChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
    decoration: BoxDecoration(
      color: AppColors.canvas,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.navy),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Minhas candidaturas'),
        actions: [
          const AppMenuButton(),
          if (_items.isNotEmpty)
            IconButton(
              tooltip: 'Cancelar todas',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _clearAll,
            ),
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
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
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 48,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: const [
                        SizedBox(height: 90),
                        Icon(
                          Icons.work_history_outlined,
                          size: 68,
                          color: AppColors.primary,
                        ),
                        SizedBox(height: 18),
                        Text(
                          'Suas oportunidades começam aqui',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Quando você se candidatar a uma vaga, poderá acompanhar o andamento nesta tela.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted, height: 1.5),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.hairline),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.assignment_turned_in_outlined,
                                color: AppColors.brand,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${_items.length} ${_items.length == 1 ? 'candidatura enviada' : 'candidaturas enviadas'}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    const Text(
                                      'Acompanhe o retorno dos anunciantes por aqui.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (final item in _items) _applicationCard(item),
                      ],
                    ),
            ),
    );
  }
}
