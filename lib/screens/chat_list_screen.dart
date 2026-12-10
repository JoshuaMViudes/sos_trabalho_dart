import '../widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../services/api_service.dart';
import '../theme.dart';
import 'chat_detail_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _api = ApiService();

  List<Map<String, dynamic>> _items = [];

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading == false && mounted) {
      setState(() => _loading = true);
    }

    try {
      final data = await _api.getList('mensagens');

      if (!mounted) return;

      setState(() {
        _items = data;
        _loading = false;
        _error = null;
      });
    } on DioException catch (e) {
      if (!mounted) return;

      final response = e.response?.data;

      setState(() {
        _loading = false;
        _error = response is Map
            ? response['message']?.toString() ??
                  'Não foi possível carregar as conversas.'
            : 'Falha de conexão. Verifique sua internet.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Ocorreu um erro ao carregar as conversas.';
      });
    }
  }

  Widget _emptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        const Icon(
          Icons.chat_bubble_outline,
          size: 75,
          color: AppColors.primary,
        ),
        const SizedBox(height: 20),
        const Text(
          'Nenhuma conversa ainda',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            'Quando uma candidatura for aprovada, '
            'a conversa com o anunciante ficará disponível aqui.\n\n'
            'Enquanto isso, continue acompanhando suas candidaturas '
            'e novas oportunidades!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.6, color: AppColors.muted),
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Atualizar conversas'),
          ),
        ),
      ],
    );
  }

  Widget _conversation(Map<String, dynamic> conversation) {
    final u = conversation['usuario'] is Map
        ? conversation['usuario'] as Map
        : {};

    final id = int.tryParse('${u['id']}') ?? 0;
    final name = '${u['name'] ?? 'Usuário'}';

    final unread = int.tryParse('${conversation['nao_lidas']}') ?? 0;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      leading: CircleAvatar(
        radius: 25,
        backgroundColor: AppColors.primary,
        child: Text(
          name.isEmpty ? '?' : name[0].toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(
        name,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
      subtitle: Text(
        '${conversation['ultima_mensagem'] ?? 'Conversa liberada'}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: unread > 0
          ? const Icon(Icons.mark_chat_unread, color: AppColors.primary)
          : const Icon(Icons.chevron_right),
      onTap: id <= 0
          ? null
          : () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatDetailScreen(userId: id, name: name),
                ),
              );

              if (mounted) {
                _load();
              }
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mensagens'),
        actions: [
          const AppMenuButton(),
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar conversas',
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
                      size: 55,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 14),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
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
                  ? _emptyState()
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        return _conversation(_items[index]);
                      },
                    ),
            ),
    );
  }
}
