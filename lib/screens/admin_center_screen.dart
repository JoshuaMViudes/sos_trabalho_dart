import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme.dart';

class AdminCenterScreen extends StatefulWidget {
  const AdminCenterScreen({super.key});

  @override
  State<AdminCenterScreen> createState() => _AdminCenterScreenState();
}

class _AdminCenterScreenState extends State<AdminCenterScreen> {
  final _api = ApiService();
  bool _loading = true;
  Map<String, dynamic> _stats = {};
  bool _superAdmin = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final user = await SessionService().getUser();
      _superAdmin =
          user?['role'] == 'superadmin' || user?['is_superadmin'] == true;
      final data = await _api.get('admin/dashboard');
      _stats = data;
    } on DioException catch (e) {
      _showError(_message(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _message(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    if (e.response?.statusCode == 403) {
      return 'Sua conta não tem permissão administrativa.';
    }
    return e.response == null
        ? 'Não foi possível conectar ao servidor.'
        : 'Falha ao carregar a administração.';
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Tab>[
      const Tab(icon: Icon(Icons.dashboard_outlined), text: 'Painel'),
      const Tab(icon: Icon(Icons.people_outline), text: 'Usuários'),
      const Tab(icon: Icon(Icons.work_outline), text: 'Vagas'),
      const Tab(icon: Icon(Icons.flag_outlined), text: 'Denúncias'),
      if (_superAdmin)
        const Tab(
          icon: Icon(Icons.admin_panel_settings_outlined),
          text: 'Admins',
        ),
      const Tab(icon: Icon(Icons.history), text: 'Auditoria'),
    ];
    final pages = <Widget>[
      _DashboardPage(stats: _stats, loading: _loading, onRefresh: _load),
      const _AdminListPage(kind: _AdminKind.users),
      const _AdminListPage(kind: _AdminKind.vacancies),
      const _AdminListPage(kind: _AdminKind.reports),
      if (_superAdmin) const _AdminListPage(kind: _AdminKind.admins),
      const _AdminListPage(kind: _AdminKind.audit),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          actions: const [AppMenuButton()],
          title: const Text('Administração'),
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          bottom: TabBar(
            isScrollable: true,
            tabs: tabs,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
          ),
        ),
        body: TabBarView(children: pages),
      ),
    );
  }
}

class _DashboardPage extends StatelessWidget {
  const _DashboardPage({
    required this.stats,
    required this.loading,
    required this.onRefresh,
  });
  final Map<String, dynamic> stats;
  final bool loading;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, IconData)>[
      ('Usuários', '${stats['usuarios'] ?? '—'}', Icons.people_outline),
      (
        'Suspensos',
        '${stats['usuarios_suspensos'] ?? '—'}',
        Icons.person_off_outlined,
      ),
      ('Vagas', '${stats['vagas'] ?? '—'}', Icons.work_outline),
      (
        'Candidaturas',
        '${stats['candidaturas'] ?? '—'}',
        Icons.assignment_outlined,
      ),
      (
        'Denúncias pendentes',
        '${stats['denuncias_pendentes'] ?? '—'}',
        Icons.flag_outlined,
      ),
      (
        'Administradores',
        '${stats['administradores'] ?? '—'}',
        Icons.admin_panel_settings_outlined,
      ),
    ];
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Visão geral',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Indicadores atualizados diretamente pelo Laravel.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          if (loading) const LinearProgressIndicator(),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
            ),
            itemBuilder: (context, i) {
              final item = items[i];
              return Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(item.$3, color: AppColors.primary),
                      Text(
                        item.$2,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      Text(
                        item.$1,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

enum _AdminKind { users, vacancies, reports, admins, audit }

class _AdminListPage extends StatefulWidget {
  const _AdminListPage({required this.kind});
  final _AdminKind kind;

  @override
  State<_AdminListPage> createState() => _AdminListPageState();
}

class _AdminListPageState extends State<_AdminListPage> {
  final _api = ApiService();
  final _search = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _busy = false;

  String get _endpoint => switch (widget.kind) {
    _AdminKind.users => 'admin/usuarios',
    _AdminKind.vacancies => 'admin/vagas',
    _AdminKind.reports => 'admin/denuncias',
    _AdminKind.admins => 'admin/administradores',
    _AdminKind.audit => 'admin/auditoria',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final response = await _api.get(
        _endpoint,
        queryParameters: _search.text.trim().isEmpty
            ? null
            : {'q': _search.text.trim()},
      );
      final raw = response['data'];
      if (raw is List) {
        _items = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        _items = [];
      }
    } on DioException catch (e) {
      _toast(_error(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _error(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return e.response == null
        ? 'Falha de conexão com o servidor.'
        : 'Não foi possível concluir a operação.';
  }

  void _toast(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<bool> _confirm(
    String title,
    String message, {
    String action = 'Confirmar',
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } on DioException catch (e) {
      _toast(_error(e));
    } catch (_) {
      _toast('Ocorreu um erro inesperado.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleUser(Map<String, dynamic> item) async {
    final suspended = item['is_suspended'] == true || item['is_suspended'] == 1;
    final name = '${item['name'] ?? 'este usuário'}';
    if (!await _confirm(
      suspended ? 'Reativar usuário?' : 'Suspender usuário?',
      suspended
          ? 'A conta de $name voltará a acessar o SOS Trabalho.'
          : 'A conta de $name perderá o acesso e os tokens ativos serão revogados.',
      action: suspended ? 'Reativar' : 'Suspender',
    )) {
      return;
    }
    await _run(() async {
      final r = await _api.patch('admin/usuarios/${item['id']}/suspensao');
      _toast(r['message']?.toString() ?? 'Status atualizado.');
    });
  }

  Future<void> _deleteVacancy(Map<String, dynamic> item) async {
    if (!await _confirm(
      'Remover vaga?',
      'A vaga “${item['titulo'] ?? ''}” será removida. Essa ação não pode ser desfeita.',
      action: 'Remover vaga',
    )) {
      return;
    }
    await _run(() async {
      final r = await _api.delete('admin/vagas/${item['id']}');
      _toast(r['message']?.toString() ?? 'Vaga removida.');
    });
  }

  Future<void> _updateReport(Map<String, dynamic> item, String status) async {
    await _run(() async {
      final r = await _api.patch(
        'admin/denuncias/${item['id']}',
        data: {'status': status},
      );
      _toast(r['message']?.toString() ?? 'Denúncia atualizada.');
    });
  }

  Future<void> _revokeAdmin(Map<String, dynamic> item) async {
    if (!await _confirm(
      'Revogar administrador?',
      'A conta de ${item['name']} perderá as permissões administrativas e as sessões serão encerradas.',
      action: 'Revogar acesso',
    )) {
      return;
    }
    await _run(() async {
      final r = await _api.delete('admin/administradores/${item['id']}');
      _toast(r['message']?.toString() ?? 'Permissão removida.');
    });
  }

  Future<void> _createAdmin() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    final confirm = TextEditingController();
    var role = 'admin';
    final ok =
        await showDialog<bool>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialog) => AlertDialog(
              title: const Text('Novo administrador'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Nome'),
                    ),
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'E-mail'),
                    ),
                    TextField(
                      controller: password,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Senha (mínimo 12 caracteres)',
                      ),
                    ),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirmar senha',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration: const InputDecoration(labelText: 'Permissão'),
                      items: const [
                        DropdownMenuItem(
                          value: 'admin',
                          child: Text('Administrador'),
                        ),
                        DropdownMenuItem(
                          value: 'superadmin',
                          child: Text('Superadministrador'),
                        ),
                      ],
                      onChanged: (v) => setDialog(() => role = v ?? 'admin'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Criar'),
                ),
              ],
            ),
          ),
        ) ??
        false;
    if (!ok) return;
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 12 ||
        password.text != confirm.text) {
      _toast('Confira os campos e use uma senha de pelo menos 12 caracteres.');
      return;
    }
    await _run(() async {
      final result = await _api.post(
        'admin/administradores',
        data: {
          'name': name.text.trim(),
          'email': email.text.trim(),
          'password': password.text,
          'password_confirmation': confirm.text,
          'role': role,
        },
      );
      final totp = result['totp'];
      if (totp is Map && mounted) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Administrador criado'),
            content: SelectableText(
              'Cadastre imediatamente no aplicativo autenticador. Esta chave só é exibida agora.\n\n${totp['secret'] ?? ''}\n\n${totp['uri'] ?? ''}',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Já cadastrei'),
              ),
            ],
          ),
        );
      } else {
        _toast(result['message']?.toString() ?? 'Administrador criado.');
      }
    });
  }

  String _date(dynamic value) {
    if (value == null) return '—';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    final searchable =
        widget.kind == _AdminKind.users || widget.kind == _AdminKind.vacancies;
    final title = switch (widget.kind) {
      _AdminKind.users => 'Usuários',
      _AdminKind.vacancies => 'Vagas',
      _AdminKind.reports => 'Denúncias',
      _AdminKind.admins => 'Administradores',
      _AdminKind.audit => 'Auditoria',
    };
    return Column(
      children: [
        if (searchable)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                labelText: 'Buscar $title',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.search),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        if (widget.kind == _AdminKind.admins)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _busy ? null : _createAdmin,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Novo administrador'),
              ),
            ),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _items.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 120),
                            Center(child: Text('Nenhum registro encontrado.')),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(12),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) =>
                              _buildItem(_items[index]),
                        ),
                ),
        ),
        if (_busy) const LinearProgressIndicator(),
      ],
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    switch (widget.kind) {
      case _AdminKind.users:
        final isAdmin = ['admin', 'superadmin'].contains(item['role']);
        final suspended =
            item['is_suspended'] == true || item['is_suspended'] == 1;
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Icon(isAdmin ? Icons.admin_panel_settings : Icons.person),
            ),
            title: Text('${item['name'] ?? 'Sem nome'}'),
            subtitle: Text(
              '${item['email'] ?? ''}\n${item['tipo'] ?? ''} • ${item['role'] ?? 'user'} • ${suspended ? 'Suspenso' : 'Ativo'}',
            ),
            isThreeLine: true,
            trailing: isAdmin
                ? const Chip(label: Text('Protegido'))
                : IconButton(
                    tooltip: suspended ? 'Reativar' : 'Suspender',
                    onPressed: _busy ? null : () => _toggleUser(item),
                    icon: Icon(
                      suspended ? Icons.lock_open : Icons.block,
                      color: suspended ? Colors.green : Colors.red,
                    ),
                  ),
          ),
        );
      case _AdminKind.vacancies:
        return Card(
          child: ListTile(
            leading: const Icon(Icons.work_outline, color: AppColors.primary),
            title: Text('${item['titulo'] ?? 'Vaga'}'),
            subtitle: Text(
              '${item['anunciante'] ?? 'Anunciante'} • ${item['email_anunciante'] ?? ''}\n${item['cidade'] ?? ''}/${item['sigla'] ?? ''}',
            ),
            isThreeLine: true,
            trailing: IconButton(
              tooltip: 'Remover vaga',
              onPressed: _busy ? null : () => _deleteVacancy(item),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
            ),
          ),
        );
      case _AdminKind.reports:
        final status = '${item['status'] ?? 'pendente'}';
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Denúncia #${item['id']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text('Motivo: ${item['motivo'] ?? '—'}'),
                Text('Denunciante: ${item['denunciante'] ?? '—'}'),
                Text('Denunciado: ${item['denunciado'] ?? '—'}'),
                if ((item['descricao'] ?? '').toString().isNotEmpty)
                  Text('${item['descricao']}'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(
                      value: 'pendente',
                      child: Text('Pendente'),
                    ),
                    DropdownMenuItem(
                      value: 'em_analise',
                      child: Text('Em análise'),
                    ),
                    DropdownMenuItem(
                      value: 'resolvida',
                      child: Text('Resolvida'),
                    ),
                    DropdownMenuItem(
                      value: 'improcedente',
                      child: Text('Improcedente'),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) {
                          if (v != null && v != status) _updateReport(item, v);
                        },
                ),
              ],
            ),
          ),
        );
      case _AdminKind.admins:
        return Card(
          child: ListTile(
            leading: const Icon(
              Icons.admin_panel_settings,
              color: AppColors.primary,
            ),
            title: Text('${item['name'] ?? ''}'),
            subtitle: Text('${item['email'] ?? ''}\n${item['role'] ?? ''}'),
            isThreeLine: true,
            trailing: IconButton(
              tooltip: 'Revogar permissão',
              onPressed: _busy ? null : () => _revokeAdmin(item),
              icon: const Icon(Icons.person_remove_alt_1, color: Colors.red),
            ),
          ),
        );
      case _AdminKind.audit:
        return Card(
          child: ListTile(
            leading: const Icon(Icons.history),
            title: Text('${item['action'] ?? 'Ação administrativa'}'),
            subtitle: Text(
              '${item['admin_name'] ?? 'Administrador removido'} • ${item['target_type'] ?? ''} #${item['target_id'] ?? ''}\n${_date(item['created_at'])}\nIP: ${item['ip_address'] ?? 'não registrado'}',
            ),
            isThreeLine: true,
          ),
        );
    }
  }
}
