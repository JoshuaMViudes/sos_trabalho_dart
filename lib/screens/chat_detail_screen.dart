import '../widgets/app_menu_button.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme.dart';

class ChatDetailScreen extends StatefulWidget {
  final int userId;
  final String name;

  const ChatDetailScreen({super.key, required this.userId, required this.name});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _api = ApiService();
  final _c = TextEditingController();

  List<Map<String, dynamic>> _messages = [];
  int? _myId;

  bool _loading = true;
  bool _sending = false;

  String? _error;
  Timer? _pollTimer;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    _init();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _load(incremental: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _c.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final u = await SessionService().getUser();

    _myId = int.tryParse('${u?['id']}');

    await _load();
  }

  Future<void> _load({bool incremental = false}) async {
    if (_polling || !mounted) return;
    _polling = true;
    try {
      final lastId = _messages.isEmpty
          ? 0
          : (_messages
                .map((m) => int.tryParse('${m['id']}') ?? 0)
                .reduce((a, b) => a > b ? a : b));
      final r = await _api.get(
        'mensagens/${widget.userId}',
        queryParameters: incremental && lastId > 0
            ? {'depois_de': lastId}
            : null,
      );
      final list = r['mensagens'];

      if (mounted) {
        setState(() {
          final received = list is List
              ? list
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList()
              : <Map<String, dynamic>>[];
          if (incremental) {
            final known = _messages.map((m) => '${m['id']}').toSet();
            _messages = [
              ..._messages,
              ...received.where((m) => !known.contains('${m['id']}')),
            ];
          } else {
            _messages = received;
          }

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
    } finally {
      _polling = false;
    }
  }

  Future<void> _send() async {
    final text = _c.text.trim();

    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      await _api.post(
        'mensagens',
        data: {'destinatario_id': widget.userId, 'mensagem': text},
      );

      _c.clear();
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        final d = e.response?.data;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              d is Map
                  ? d['message']?.toString() ?? 'Erro ao enviar'
                  : 'Falha de conexão',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: const [AppMenuButton()],
        title: Text(widget.name),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      reverse: false,
                      padding: const EdgeInsets.all(14),
                      itemCount: _messages.length,
                      itemBuilder: (context, i) {
                        final m = _messages[i];

                        final mine =
                            int.tryParse('${m['remetente_id']}') == _myId;

                        return Align(
                          alignment: mine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(maxWidth: 300),
                            decoration: BoxDecoration(
                              color: mine ? AppColors.primary : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '${m['texto'] ?? ''}',
                              style: TextStyle(
                                color: mine ? Colors.white : AppColors.navy,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _c,
                    decoration: const InputDecoration(
                      hintText: 'Digite uma mensagem...',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
