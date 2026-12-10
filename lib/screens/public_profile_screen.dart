import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'chat_detail_screen.dart';
import 'job_detail_screen.dart';
import '../models.dart';

class PublicProfileScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const PublicProfileScreen({super.key, required this.user});
  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  final _api = ApiService();
  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _jobs = [], _reviews = [], _eligibleJobs = [];
  bool _loading = true, _sendingReview = false;
  String? _error;
  int _rating = 5;
  int? _selectedJob;
  final _comment = TextEditingController();
  int get _userId => int.tryParse('${widget.user['id']}') ?? 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _error = null;
    try {
      final data = await _api.get('usuarios/$_userId');
      _profile = data['usuario'] is Map
          ? Map<String, dynamic>.from(data['usuario'])
          : widget.user;
      _jobs = (data['vagas'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _reviews = (data['avaliacoes'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _eligibleJobs = (data['vagas_avaliaveis'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!_eligibleJobs.any(
        (j) => int.tryParse('${j['id']}') == _selectedJob,
      )) {
        _selectedJob = null;
      }
      _profile['_pode_conversar'] = data['pode_conversar'] == true;
    } on DioException catch (e) {
      _error = e.response?.data is Map
          ? e.response!.data['message']?.toString()
          : 'Não foi possível carregar o perfil.';
    } catch (_) {
      _error = 'Não foi possível carregar o perfil.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _rate() async {
    if (_eligibleJobs.isEmpty || _sendingReview) return;
    _selectedJob ??= int.tryParse('${_eligibleJobs.first['id']}');
    final type = _profile['tipo'] == 'empresa' ? 'empresa' : 'trabalhador';
    setState(() => _sendingReview = true);
    try {
      await _api.post(
        'avaliacoes/$_userId',
        data: {
          'nota': _rating,
          'comentario': _comment.text.trim(),
          'vaga_id': _selectedJob,
          'tipo': type,
        },
      );
      _comment.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Avaliação enviada!')));
      await _load();
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map
          ? '${data['message'] ?? 'Não foi possível enviar a avaliação.'}'
          : 'Falha de conexão.';
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _sendingReview = false);
    }
  }

  Future<void> _deleteReview(int id) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir avaliação?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await _api.delete('avaliacoes/$id');
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.response?.data is Map
                  ? '${e.response!.data['message']}'
                  : 'Falha ao excluir.',
            ),
          ),
        );
      }
    }
  }

  Widget _section(String title, {String? subtitle}) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.navy,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Future<void> _securityAction(String action) async {
    final id = _userId;
    if (id <= 0) return;
    if (action == 'block') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Bloquear usuário?'),
          content: const Text(
            'Essa pessoa não poderá conversar com você pelo SOS Trabalho enquanto o bloqueio estiver ativo.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Bloquear'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      try {
        await _api.post('bloqueados/$id');
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Usuário bloqueado.')));
        Navigator.pop(context);
      } on DioException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                e.response?.data is Map
                    ? '${e.response!.data['message']}'
                    : 'Não foi possível bloquear.',
              ),
            ),
          );
        }
      }
      return;
    }
    final motivo = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Denunciar perfil',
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
      await _api.post('denuncias', data: {'usuario_id': id, 'motivo': motivo});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Denúncia enviada para análise.')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.response?.data is Map
                  ? '${e.response!.data['message']}'
                  : 'Não foi possível enviar a denúncia.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = '${_profile['name'] ?? widget.user['name'] ?? 'Usuário'}';
    final photo = '${_profile['foto_url'] ?? widget.user['foto_url'] ?? ''}';
    final location = [
      _profile['cidade'],
      _profile['estado'],
      _profile['sigla'],
    ].where((v) => v != null && '$v'.trim().isNotEmpty).join(' • ');
    final type = '${_profile['tipo'] ?? 'Usuário'}';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil público'),
        actions: [
          const AppMenuButton(),
          PopupMenuButton<String>(
            tooltip: 'Opções de segurança',
            onSelected: _securityAction,
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'report',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.flag_outlined),
                  title: Text('Denunciar perfil'),
                ),
              ),
              PopupMenuItem(
                value: 'block',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.block_outlined),
                  title: Text('Bloquear usuário'),
                ),
              ),
            ],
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
                      Icons.person_off_outlined,
                      color: AppColors.muted,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Card(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Colors.white, Color(0xFFEAF0FC)],
                        ),
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: const Color(0xFFDCE7FA),
                            backgroundImage: photo.isNotEmpty
                                ? NetworkImage(photo)
                                : null,
                            child: photo.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    size: 48,
                                    color: AppColors.primary,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.navy,
                            ),
                          ),
                          if ('${_profile['cargo'] ?? ''}'
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${_profile['cargo']}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ],
                          const SizedBox(height: 7),
                          Text(
                            type.toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.brand,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              letterSpacing: .7,
                            ),
                          ),
                          if (location.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 15,
                                  color: AppColors.muted,
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    location,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: Color(0xFFF4B400),
                                  size: 20,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${_profile['media_avaliacoes'] ?? '0.0'}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '• ${_profile['total_avaliacoes'] ?? 0} avaliações',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_profile['_pode_conversar'] == true) ...[
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ChatDetailScreen(
                                      userId: _userId,
                                      name: name,
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.chat_bubble_outline),
                                label: const Text('Enviar mensagem'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  _section('Sobre', subtitle: 'Conheça um pouco mais'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '${_profile['biografia'] ?? 'Nenhuma biografia informada.'}'
                                .trim()
                                .isEmpty
                            ? 'Nenhuma biografia informada.'
                            : '${_profile['biografia']}',
                        style: const TextStyle(
                          height: 1.55,
                          color: Color(0xFF344054),
                        ),
                      ),
                    ),
                  ),
                  _section(
                    'Vagas anunciadas',
                    subtitle: '${_jobs.length} oportunidade(s)',
                  ),
                  if (_jobs.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Nenhuma vaga ativa no momento.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    ..._jobs.map((j) {
                      final job = Job.fromJson(j);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 7,
                            ),
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FC),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.work_outline,
                                color: AppColors.brand,
                              ),
                            ),
                            title: Text(
                              job.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            subtitle: Text('${job.location} • ${job.payment}'),
                            trailing: const Icon(
                              Icons.chevron_right,
                              color: AppColors.brand,
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => JobDetailScreen(job: job),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  _section(
                    'Avaliações',
                    subtitle: '${_reviews.length} comentário(s)',
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                    child: Text(
                      'Para proteger a comunidade contra avaliações falsas, só é possível avaliar quando existe uma candidatura aprovada vinculada a uma vaga entre os dois usuários.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                  if (_reviews.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Este perfil ainda não recebeu avaliações.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    ..._reviews.map((r) {
                      final author = r['avaliador'] is Map
                          ? r['avaliador']['nome']
                          : 'Usuário';
                      final score = (int.tryParse('${r['nota']}') ?? 0).clamp(
                        0,
                        5,
                      );
                      final id = int.tryParse('${r['id']}') ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '$author',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (i) => Icon(
                                          i < score
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          color: const Color(0xFFF4B400),
                                          size: 17,
                                        ),
                                      ),
                                    ),
                                    if (r['minha'] == true)
                                      IconButton(
                                        tooltip: 'Excluir avaliação',
                                        onPressed: () => _deleteReview(id),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${r['comentario'] ?? 'Sem comentário.'}',
                                  style: const TextStyle(
                                    height: 1.4,
                                    color: Color(0xFF344054),
                                  ),
                                ),
                                if (r['criada_em'] != null) ...[
                                  const SizedBox(height: 7),
                                  Text(
                                    '${r['criada_em']}',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  if (_eligibleJobs.isNotEmpty) ...[
                    _section(
                      'Avaliar este perfil',
                      subtitle: 'Disponível após candidatura aprovada',
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DropdownButtonFormField<int>(
                              initialValue:
                                  _selectedJob ??
                                  int.tryParse('${_eligibleJobs.first['id']}'),
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Vaga relacionada',
                              ),
                              items: _eligibleJobs
                                  .map(
                                    (j) => DropdownMenuItem<int>(
                                      value: int.tryParse('${j['id']}'),
                                      child: Text(
                                        '${j['titulo'] ?? 'Vaga'}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedJob = v),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Sua nota',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                            Wrap(
                              spacing: 3,
                              children: List.generate(
                                5,
                                (i) => IconButton(
                                  tooltip: '${i + 1} estrela(s)',
                                  onPressed: () =>
                                      setState(() => _rating = i + 1),
                                  icon: Icon(
                                    i < _rating
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: const Color(0xFFF4B400),
                                    size: 31,
                                  ),
                                ),
                              ),
                            ),
                            TextField(
                              controller: _comment,
                              maxLines: 3,
                              maxLength: 1000,
                              decoration: const InputDecoration(
                                labelText: 'Comentário (opcional)',
                                alignLabelWithHint: true,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _sendingReview ? null : _rate,
                                child: Text(
                                  _sendingReview
                                      ? 'Enviando avaliação...'
                                      : 'Enviar avaliação',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
