import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import 'applications_screen.dart';
import 'chat_detail_screen.dart';
import 'job_candidates_screen.dart';
import 'public_profile_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _working = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await _api.getList('notificacoes');
      if (mounted) {
        setState(() {
          _items = data;
          _loading = false;
        });
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.response?.data is Map
              ? e.response!.data['message']?.toString()
              : 'Não foi possível carregar as notificações.';
        });
      }
    }
  }

  Future<void> _openNotification(Map<String, dynamic> notification) async {
    if (_working) return;
    final id = int.tryParse('${notification['id']}') ?? 0;
    final destination = notification['destino'];
    setState(() => _working = true);
    try {
      if (id > 0 && notification['lida'] != true) {
        await _api.post('notificacoes/$id/lida');
      }
      if (!mounted) return;
      if (destination is! Map) {
        await _load();
        if (mounted) _show('Esta notificação não possui uma tela de destino.');
        return;
      }
      final targetId = int.tryParse('${destination['id']}') ?? 0;
      switch ('${destination['tela']}') {
        case 'candidatos':
          if (targetId > 0) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => JobCandidatesScreen(
                  jobId: targetId,
                  jobTitle: 'Candidatos da vaga',
                ),
              ),
            );
          }
          break;
        case 'chat':
          if (targetId > 0) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ChatDetailScreen(userId: targetId, name: 'Conversa'),
              ),
            );
          }
          break;
        case 'perfil_publico':
          if (targetId > 0) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PublicProfileScreen(user: {'id': targetId}),
              ),
            );
          }
          break;
        case 'candidaturas':
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ApplicationsScreen()),
          );
          break;
        default:
          _show('Não foi possível identificar o destino desta notificação.');
      }
    } on DioException catch (e) {
      _showError(e);
    } finally {
      if (mounted) {
        setState(() => _working = false);
        await _load();
      }
    }
  }

  Future<void> _readAll() async {
    try {
      await _api.post('notificacoes/marcar-todas-lidas');
      await _load();
      if (mounted) _show('Todas as notificações foram marcadas como lidas.');
    } on DioException catch (e) {
      _showError(e);
    }
  }

  Future<void> _delete(int id) async {
    try {
      await _api.delete('notificacoes/$id');
      if (mounted) _show('Notificação excluída.');
      await _load();
    } on DioException catch (e) {
      _showError(e);
    }
  }

  Future<void> _clearAll() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpar notificações?'),
        content: const Text(
          'Todas as notificações serão excluídas permanentemente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir todas'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await _api.delete('notificacoes');
      await _load();
      if (mounted) _show('Notificações excluídas.');
    } on DioException catch (e) {
      _showError(e);
    }
  }

  void _showError(DioException e) {
    final d = e.response?.data;
    _show(
      d is Map
          ? '${d['message'] ?? 'Falha na operação.'}'
          : 'Falha de conexão com o servidor.',
    );
  }

  void _show(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  String _dateLabel(dynamic raw) {
    if (raw == null || '$raw'.isEmpty) return 'Data não informada';
    final date = DateTime.tryParse('$raw')?.toLocal();
    if (date == null) return '$raw';
    final now = DateTime.now();
    final sameDay =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final yesterday =
        DateTime(
          now.year,
          now.month,
          now.day,
        ).difference(DateTime(date.year, date.month, date.day)).inDays ==
        1;
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    if (sameDay) return 'Hoje, $hh:$mm';
    if (yesterday) return 'Ontem, $hh:$mm';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} • $hh:$mm';
  }

  IconData _icon(Map<String, dynamic> n) {
    final type = '${n['tipo'] ?? ''}';
    if (type.contains('mensagem')) return Icons.chat_bubble_outline;
    if (type.contains('candidatura')) {
      return Icons.assignment_turned_in_outlined;
    }
    if (type.contains('avaliacao')) return Icons.star_outline_rounded;
    return Icons.notifications_active_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final unread = _items.where((n) => n['lida'] != true).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          const AppMenuButton(),
          if (_items.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: 'Mais opções',
              onSelected: (v) {
                if (v == 'read') _readAll();
                if (v == 'clear') _clearAll();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'read',
                  child: Text('Marcar todas como lidas'),
                ),
                PopupMenuItem(value: 'clear', child: Text('Excluir todas')),
              ],
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _emptyState(
              Icons.cloud_off_outlined,
              _error!,
              action: 'Tentar novamente',
              onPressed: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? _emptyState(
                      Icons.notifications_none_rounded,
                      'Tudo em dia!',
                      subtitle:
                          'Quando houver novidades sobre suas vagas e candidaturas, elas aparecerão aqui.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Sua atividade',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            if (unread > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE4ECFC),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$unread não lida${unread == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    color: AppColors.brand,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (final n in _items) _notificationCard(n),
                      ],
                    ),
            ),
    );
  }

  Widget _notificationCard(Map<String, dynamic> n) {
    final read = n['lida'] == true;
    final id = int.tryParse('${n['id']}') ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        color: read ? Colors.white : const Color(0xFFF8FAFF),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: id > 0 ? () => _openNotification(n) : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: read
                        ? const Color(0xFFF0F4FA)
                        : const Color(0xFFE3ECFC),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_icon(n), color: AppColors.brand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${n['mensagem'] ?? 'Notificação'}',
                        style: TextStyle(
                          color: AppColors.navy,
                          fontSize: 14,
                          height: 1.35,
                          fontWeight: read ? FontWeight.w500 : FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _dateLabel(n['criada_em']),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (!read)
                            const Icon(
                              Icons.circle,
                              size: 8,
                              color: AppColors.brand,
                            ),
                          if (!read) const SizedBox(width: 5),
                          Text(
                            read ? 'Lida' : 'Toque para abrir',
                            style: TextStyle(
                              color: read ? AppColors.muted : AppColors.brand,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Excluir notificação',
                  visualDensity: VisualDensity.compact,
                  onPressed: id > 0 ? () => _delete(id) : null,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.muted,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState(
    IconData icon,
    String title, {
    String? subtitle,
    String? action,
    VoidCallback? onPressed,
  }) => ListView(
    children: [
      const SizedBox(height: 120),
      Center(
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFE4ECFC),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 34, color: AppColors.brand),
              ),
              const SizedBox(height: 15),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 7),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: 15),
                OutlinedButton(onPressed: onPressed, child: Text(action)),
              ],
            ],
          ),
        ),
      ),
    ],
  );
}
