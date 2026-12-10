import '../widgets/app_menu_button.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key, this.onExit});

  final VoidCallback? onExit;

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  String _storageKey = 'sos_trabalho_chatbot_history_v1_device';
  static const _welcome =
      'Olá! Sou o assistente virtual do SOS Trabalho. Como posso ajudar?';

  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _api = ApiService();
  final _random = Random.secure();
  final List<Map<String, dynamic>> _conversations = [];

  String? _currentId;
  bool _sending = false;
  bool _loadingHistory = true;

  String _makeId() =>
      List.generate(32, (_) => _random.nextInt(16).toRadixString(16)).join();

  Map<String, dynamic>? get _currentConversation {
    for (final conversation in _conversations) {
      if (conversation['id'] == _currentId) return conversation;
    }
    return null;
  }

  List<Map<String, dynamic>> get _messages {
    final raw = _currentConversation?['messages'];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final user = await SessionService().getUser();
      final userId = user?['id']?.toString() ?? 'device';
      _storageKey = 'sos_trabalho_chatbot_history_v1_user_$userId';
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded.whereType<Map>()) {
            final conversation = Map<String, dynamic>.from(item);
            if (conversation['id'] is String &&
                conversation['messages'] is List) {
              _conversations.add(conversation);
            }
          }
        }
      }
    } catch (_) {
      // Um histórico local corrompido não deve impedir o uso do assistente.
      _conversations.clear();
    }

    if (_conversations.isEmpty) {
      _createConversation(notify: false);
    } else {
      _conversations.sort(
        (a, b) => (b['updatedAt'] as int? ?? 0).compareTo(
          a['updatedAt'] as int? ?? 0,
        ),
      );
      _currentId = _conversations.first['id'] as String;
    }

    if (mounted) setState(() => _loadingHistory = false);
    _jumpToBottom();
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _conversations.sort(
        (a, b) => (b['updatedAt'] as int? ?? 0).compareTo(
          a['updatedAt'] as int? ?? 0,
        ),
      );
      // Mantém as 30 conversas mais recentes neste aparelho.
      if (_conversations.length > 30) {
        _conversations.removeRange(30, _conversations.length);
      }
      await prefs.setString(_storageKey, jsonEncode(_conversations));
    } catch (_) {
      // O chatbot continua funcionando mesmo se o aparelho bloquear o armazenamento.
    }
  }

  void _createConversation({bool notify = true}) {
    final conversation = <String, dynamic>{
      'id': _makeId(),
      'title': 'Nova conversa',
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'messages': [
        {'text': _welcome, 'user': false},
      ],
    };
    _conversations.insert(0, conversation);
    _currentId = conversation['id'] as String;
    _saveHistory();
    if (notify && mounted) setState(() {});
    _jumpToBottom();
  }

  void _selectConversation(String id) {
    setState(() => _currentId = id);
    Navigator.of(context).maybePop();
    _jumpToBottom();
  }

  Future<void> _exitAssistant() async {
    final navigator = Navigator.of(context);
    _scaffoldKey.currentState?.closeDrawer();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    if (widget.onExit != null) {
      widget.onExit!();
    } else if (navigator.canPop()) {
      navigator.pop();
    }
  }

  Future<void> _deleteConversation(String id) async {
    setState(() {
      _conversations.removeWhere((item) => item['id'] == id);
      if (_currentId == id) {
        _currentId = _conversations.isNotEmpty
            ? _conversations.first['id'] as String
            : null;
      }
      if (_currentId == null) _createConversation(notify: false);
    });
    await _saveHistory();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending || _loadingHistory) return;

    final conversation = _currentConversation;
    if (conversation == null) return;
    final conversationId = conversation['id'] as String;
    _controller.clear();

    final messages = conversation['messages'] as List;
    messages.add({'text': text, 'user': true});
    if (conversation['title'] == 'Nova conversa') {
      conversation['title'] = text.length > 34
          ? '${text.substring(0, 34)}…'
          : text;
    }
    conversation['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

    setState(() => _sending = true);
    await _saveHistory();
    _jumpToBottom();

    try {
      final result = await _api.sendChatbotMessage(
        message: text,
        sessionId: conversationId,
      );
      conversation['messages'].add({
        'text': (result['reply'] ?? 'Não consegui entender. Pode reformular?')
            .toString(),
        'user': false,
      });
    } catch (_) {
      conversation['messages'].add({
        'text':
            'Não consegui conectar ao assistente agora. Confira sua conexão ou fale com ajuda@sostrabalho.com.',
        'user': false,
      });
    } finally {
      conversation['updatedAt'] = DateTime.now().millisecondsSinceEpoch;
      await _saveHistory();
      if (mounted) {
        setState(() => _sending = false);
        _jumpToBottom();
      }
    }
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _historyDrawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Histórico de conversas',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Nova conversa',
                    onPressed: () {
                      _createConversation();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.brand,
              ),
              title: const Text('Voltar ao aplicativo'),
              subtitle: const Text(
                'Fechar o assistente e continuar de onde parou',
              ),
              onTap: _exitAssistant,
            ),
            const Divider(height: 1),
            Expanded(
              child: _conversations.isEmpty
                  ? const Center(child: Text('Nenhuma conversa ainda.'))
                  : ListView.builder(
                      itemCount: _conversations.length,
                      itemBuilder: (context, index) {
                        final item = _conversations[index];
                        final id = item['id'] as String;
                        final title = (item['title'] ?? 'Nova conversa')
                            .toString();
                        return ListTile(
                          selected: id == _currentId,
                          leading: const Icon(Icons.chat_bubble_outline),
                          title: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _selectConversation(id),
                          trailing: IconButton(
                            tooltip: 'Excluir conversa',
                            icon: const Icon(Icons.delete_outline, size: 19),
                            onPressed: () => _deleteConversation(id),
                          ),
                        );
                      },
                    ),
            ),
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Seu histórico fica salvo somente neste aparelho.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messages = _messages;
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        leading: const AppMenuButton(),
        automaticallyImplyLeading: false,
        title: const Text('Assistente SOS Trabalho'),
        actions: [
          IconButton(
            tooltip: 'Histórico de conversas',
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            tooltip: 'Nova conversa',
            onPressed: _loadingHistory ? null : _createConversation,
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      drawer: _historyDrawer(),
      backgroundColor: const Color(0xFFF4F6FB),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: const Row(
              children: [
                Icon(Icons.support_agent, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tire dúvidas sobre vagas, candidaturas e sua conta.',
                    style: TextStyle(color: AppColors.navy),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loadingHistory
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length + (_sending ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      final item = messages[index];
                      final isUser = item['user'] == true;
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * .8,
                          ),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: isUser ? AppColors.primary : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .04),
                                blurRadius: 5,
                              ),
                            ],
                          ),
                          child: Text(
                            (item['text'] ?? '').toString(),
                            style: TextStyle(
                              color: isUser ? Colors.white : AppColors.navy,
                              height: 1.4,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Digite sua dúvida...',
                        filled: true,
                        fillColor: const Color(0xFFF4F6FB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      onPressed: _sending || _loadingHistory ? null : _send,
                      icon: const Icon(Icons.send, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
