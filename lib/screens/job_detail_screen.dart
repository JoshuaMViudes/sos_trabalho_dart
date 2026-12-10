import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'public_profile_screen.dart';

class JobDetailScreen extends StatefulWidget {
  final Job job;
  const JobDetailScreen({super.key, required this.job});
  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  final _api = ApiService();
  late Job _job;
  bool _busy = false, _favoriteBusy = false;

  @override
  void initState() {
    super.initState();
    _job = widget.job;
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final response = await _api.get('vagas/${_job.id}');
      if (!mounted || response['vaga'] is! Map) return;
      setState(
        () => _job = Job.fromJson(Map<String, dynamic>.from(response['vaga'])),
      );
    } catch (_) {}
  }

  Future<void> _toggleFavorite() async {
    if (_favoriteBusy) return;
    setState(() => _favoriteBusy = true);
    try {
      final response = await _api.post('favoritos/${_job.id}/toggle');
      if (!mounted) return;
      setState(
        () => _job = Job.fromJson({
          ..._job.raw,
          'favoritada': response['favoritada'] == true,
        }),
      );
      _message(response['message']?.toString() ?? 'Favoritos atualizados.');
    } on DioException catch (e) {
      _message(_errorMessage(e, 'Não foi possível atualizar os favoritos.'));
    } finally {
      if (mounted) setState(() => _favoriteBusy = false);
    }
  }

  Future<void> _reportJob() async {
    final motivo = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Denunciar vaga',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ...[
              'fraude',
              'assédio',
              'discriminação',
              'spam',
              'informação falsa',
              'outro',
            ].map(
              (m) => ListTile(
                title: Text(m[0].toUpperCase() + m.substring(1)),
                onTap: () => Navigator.pop(ctx, m),
              ),
            ),
          ],
        ),
      ),
    );
    if (motivo == null || !mounted) return;
    try {
      await _api.post(
        'denuncias',
        data: {'vaga_id': _job.id, 'motivo': motivo},
      );
      if (mounted) _message('Denúncia enviada para análise.');
    } on DioException catch (e) {
      _message(_errorMessage(e, 'Não foi possível enviar a denúncia.'));
    }
  }

  Future<void> _apply() async {
    if (_busy) return;
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enviar candidatura'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Você está se candidatando para ${_job.title}.'),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Mensagem de apresentação',
                  hintText:
                      'Conte um pouco sobre você e seu interesse (opcional).',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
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
    if (confirmed != true || !mounted) {
      controller.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await _api.post(
        'vagas/${_job.id}/candidatar',
        data: {
          if (controller.text.trim().isNotEmpty)
            'mensagem': controller.text.trim(),
        },
      );
      _message(
        response['message']?.toString() ?? 'Candidatura enviada com sucesso!',
      );
      await _refresh();
    } on DioException catch (e) {
      _message(_errorMessage(e, 'Não foi possível enviar a candidatura.'));
    } finally {
      controller.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  String _errorMessage(DioException e, String fallback) {
    final data = e.response?.data;
    return data is Map
        ? '${data['message'] ?? fallback}'
        : (e.response == null ? 'Falha de conexão com o servidor.' : fallback);
  }

  void _message(String value) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(value)));
    }
  }

  Widget _infoTile(IconData icon, String label, String value) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6FC),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brand, size: 19),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _section(String title, String? body, IconData icon) {
    if (body == null || body.trim().isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.brand, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: const TextStyle(
                height: 1.5,
                color: Color(0xFF344054),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = _job.raw['categoria'] is Map
        ? '${_job.raw['categoria']['titulo'] ?? ''}'
        : '${_job.raw['categoria'] ?? ''}';
    final advertiser = _job.raw['anunciante'] is Map
        ? Map<String, dynamic>.from(_job.raw['anunciante'])
        : <String, dynamic>{};
    final advertiserId = int.tryParse('${advertiser['id'] ?? ''}') ?? 0;
    final advertiserName = '${advertiser['nome'] ?? _job.company}';
    final applied = _job.raw['candidatura'] != null;
    final expired = _job.raw['expirada'] == true;
    final alreadyApplied = applied
        ? 'Você já se candidatou'
        : 'Candidatar-me agora';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes da vaga'),
        actions: [
          const AppMenuButton(),
          IconButton(
            tooltip: _job.favorited ? 'Remover dos favoritos' : 'Salvar vaga',
            onPressed: _favoriteBusy ? null : _toggleFavorite,
            icon: Icon(
              _job.favorited
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _job.favorited ? Colors.red : AppColors.brand,
            ),
          ),
          if (!_job.mine)
            PopupMenuButton<String>(
              tooltip: 'Mais opções',
              onSelected: (value) {
                if (value == 'report') _reportJob();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'report',
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.flag_outlined),
                    title: Text('Denunciar vaga'),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (category.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF0FC),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          category,
                          style: const TextStyle(
                            color: AppColors.brand,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      _job.title,
                      style: const TextStyle(
                        fontSize: 24,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      advertiserName,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 17),
                    Row(
                      children: [
                        _infoTile(
                          Icons.location_on_outlined,
                          'LOCAL',
                          _job.location,
                        ),
                        const SizedBox(width: 9),
                        _infoTile(
                          Icons.payments_outlined,
                          'PAGAMENTO',
                          _job.payment,
                        ),
                      ],
                    ),
                    if (_job.raw['horario'] != null) ...[
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          _infoTile(
                            Icons.schedule_outlined,
                            'HORÁRIO',
                            '${_job.raw['horario']}',
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (advertiserId > 0) ...[
              const SizedBox(height: 12),
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PublicProfileScreen(user: advertiser),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: const Color(0xFFEAF0FC),
                          backgroundImage:
                              '${advertiser['foto_url'] ?? ''}'.isNotEmpty
                              ? NetworkImage('${advertiser['foto_url']}')
                              : null,
                          child: '${advertiser['foto_url'] ?? ''}'.isEmpty
                              ? const Icon(
                                  Icons.business_outlined,
                                  color: AppColors.brand,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Anunciado por',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.muted,
                                ),
                              ),
                              Text(
                                advertiserName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Text(
                          'Ver perfil',
                          style: TextStyle(
                            color: AppColors.brand,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right, color: AppColors.brand),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _section(
              'Descrição da oportunidade',
              _job.description,
              Icons.description_outlined,
            ),
            const SizedBox(height: 10),
            _section(
              'Requisitos',
              '${_job.raw['requisito'] ?? ''}',
              Icons.checklist_rounded,
            ),
            const SizedBox(height: 10),
            _section(
              'Benefícios',
              '${_job.raw['beneficio'] ?? ''}',
              Icons.card_giftcard_outlined,
            ),
            const SizedBox(height: 10),
            if (_job.mine)
              Card(
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Esta vaga foi anunciada por você.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
            else if (expired)
              Card(
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Esta vaga não está mais recebendo candidaturas.',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else if (applied)
              Card(
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: AppColors.success),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Sua candidatura já foi enviada. Acompanhe o andamento na aba Candidaturas.',
                          style: TextStyle(
                            color: AppColors.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: !_job.mine && !expired && !applied
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.hairline)),
                ),
                child: FilledButton.icon(
                  onPressed: _busy ? null : _apply,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _busy ? 'Enviando candidatura...' : alreadyApplied,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
