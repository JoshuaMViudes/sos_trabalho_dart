import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import 'job_candidates_screen.dart';

class MyJobsScreen extends StatefulWidget {
  const MyJobsScreen({super.key});

  @override
  State<MyJobsScreen> createState() => _MyJobsScreenState();
}

class _MyJobsScreenState extends State<MyJobsScreen> {
  final ApiService _api = ApiService();

  List<Map<String, dynamic>> _jobs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadJobs();
  }

  Future<void> _loadJobs() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      _jobs = await _api.getList('minhas-vagas');
    } on DioException catch (error) {
      _error = _messageFromError(
        error,
        fallback: 'Não foi possível carregar suas vagas.',
      );
    } catch (_) {
      _error = 'Não foi possível carregar suas vagas.';
    }

    if (mounted) setState(() => _loading = false);
  }

  String _messageFromError(DioException error, {required String fallback}) {
    final data = error.response?.data;
    if (data is Map) {
      if (data['errors'] is Map) {
        final errors = data['errors'] as Map;
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
        }
      }
      if (data['message'] != null) return data['message'].toString();
    }
    if (error.response == null) {
      return 'Não foi possível conectar ao servidor. Confira se o Laravel está aberto.';
    }
    return fallback;
  }

  Future<void> _openForm({Map<String, dynamic>? job}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => JobFormScreen(job: job)),
    );

    if (saved == true && mounted) {
      await _loadJobs();
    }
  }

  Future<void> _deleteJob(Map<String, dynamic> job) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir vaga?'),
        content: Text(
          'Tem certeza de que deseja excluir "${job['titulo'] ?? 'esta vaga'}"? '
          'Essa ação não poderá ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _api.delete('minhas-vagas/${job['id']}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vaga excluída com sucesso.')),
      );
      await _loadJobs();
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _messageFromError(
              error,
              fallback: 'Não foi possível excluir a vaga.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _renewJob(Map<String, dynamic> job) async {
    try {
      await _api.post('minhas-vagas/${job['id']}/renovar');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vaga renovada por mais 30 dias.')),
      );
      await _loadJobs();
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _messageFromError(
              error,
              fallback: 'Não foi possível renovar a vaga.',
            ),
          ),
        ),
      );
    }
  }

  String _salary(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'A combinar';
    }
    final parsed = double.tryParse(value.toString().replaceAll(',', '.'));
    if (parsed == null) return value.toString();
    final parts = parsed.toStringAsFixed(2).split('.');
    final integer = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return 'R\$ $integer,${parts[1]}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Minhas vagas'),
        actions: [
          const AppMenuButton(),
          IconButton(
            onPressed: _loading ? null : _loadJobs,
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Anunciar vaga'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ErrorState(message: _error!, onRetry: _loadJobs)
          : _jobs.isEmpty
          ? _EmptyJobsState(onCreate: () => _openForm())
          : RefreshIndicator(
              onRefresh: _loadJobs,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  Text(
                    '${_jobs.length} vaga(s) anunciada(s)',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final job in _jobs) _jobCard(job),
                ],
              ),
            ),
    );
  }

  Widget _jobCard(Map<String, dynamic> job) {
    final category = job['categoria'] is Map
        ? '${job['categoria']['titulo'] ?? 'Sem categoria'}'
        : 'Sem categoria';
    final location = '${job['localizacao'] ?? ''}';
    final candidates = int.tryParse('${job['total_candidatos'] ?? 0}') ?? 0;
    final expired = job['expirada'] == true;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${job['titulo'] ?? 'Vaga sem título'}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Opções da vaga',
                  onSelected: (action) {
                    switch (action) {
                      case 'edit':
                        _openForm(job: job);
                        break;
                      case 'renew':
                        _renewJob(job);
                        break;
                      case 'delete':
                        _deleteJob(job);
                        break;
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Editar'),
                      ),
                    ),
                    if (expired)
                      const PopupMenuItem(
                        value: 'renew',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.autorenew),
                          title: Text('Renovar por 30 dias'),
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.delete_outline, color: Colors.red),
                        title: Text('Excluir'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$category${location.isNotEmpty ? ' • $location' : ''}',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            Text(
              'Salário: ${_salary(job['salario'])}',
              style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.people_outline,
                  size: 19,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  '$candidates candidato(s)',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const Spacer(),
                _StatusChip(expired: expired),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => JobCandidatesScreen(
                        jobId: int.parse('${job['id']}'),
                        jobTitle: '${job['titulo'] ?? 'Candidatos'}',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.people_alt_outlined),
                label: const Text('Ver candidatos'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool expired;

  const _StatusChip({required this.expired});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(
        expired ? Icons.error_outline : Icons.check_circle_outline,
        size: 16,
        color: expired ? Colors.red.shade700 : AppColors.success,
      ),
      label: Text(expired ? 'Expirada' : 'Ativa'),
      backgroundColor: expired
          ? const Color(0xFFFFE5E5)
          : const Color(0xFFE2F5E9),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 52,
              color: AppColors.muted,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyJobsState extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyJobsState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.work_outline, size: 64, color: AppColors.muted),
            const SizedBox(height: 14),
            const Text(
              'Você ainda não anunciou nenhuma vaga.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.navy,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Anunciar primeira vaga'),
            ),
          ],
        ),
      ),
    );
  }
}

class JobFormScreen extends StatefulWidget {
  final Map<String, dynamic>? job;

  const JobFormScreen({super.key, this.job});

  @override
  State<JobFormScreen> createState() => _JobFormScreenState();
}

class _JobFormScreenState extends State<JobFormScreen> {
  final ApiService _api = ApiService();
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _city = TextEditingController();
  final _neighborhood = TextEditingController();
  final _shortDescription = TextEditingController();
  final _description = TextEditingController();
  final _requirements = TextEditingController();
  final _benefits = TextEditingController();
  final _salary = TextEditingController();

  static const Map<String, String> _states = {
    'Acre': 'AC',
    'Alagoas': 'AL',
    'Amapá': 'AP',
    'Amazonas': 'AM',
    'Bahia': 'BA',
    'Ceará': 'CE',
    'Distrito Federal': 'DF',
    'Espírito Santo': 'ES',
    'Goiás': 'GO',
    'Maranhão': 'MA',
    'Mato Grosso': 'MT',
    'Mato Grosso do Sul': 'MS',
    'Minas Gerais': 'MG',
    'Pará': 'PA',
    'Paraíba': 'PB',
    'Paraná': 'PR',
    'Pernambuco': 'PE',
    'Piauí': 'PI',
    'Rio de Janeiro': 'RJ',
    'Rio Grande do Norte': 'RN',
    'Rio Grande do Sul': 'RS',
    'Rondônia': 'RO',
    'Roraima': 'RR',
    'Santa Catarina': 'SC',
    'São Paulo': 'SP',
    'Sergipe': 'SE',
    'Tocantins': 'TO',
  };

  List<Map<String, dynamic>> _categories = [];
  String? _stateName;
  int? _categoryId;
  bool _loadingCategories = true;
  bool _saving = false;
  String? _categoryError;

  bool get _editing => widget.job != null;

  @override
  void initState() {
    super.initState();
    _fillInitialValues();
    _loadCategories();
  }

  void _fillInitialValues() {
    final job = widget.job;
    if (job == null) return;

    _title.text = '${job['titulo'] ?? ''}';
    _city.text = '${job['cidade'] ?? ''}';
    _neighborhood.text = '${job['bairro'] ?? ''}';
    _shortDescription.text = '${job['descricao_resumida'] ?? ''}';
    _description.text = '${job['descricao_completa'] ?? ''}';
    _requirements.text = '${job['requisito'] ?? ''}';
    _benefits.text = '${job['beneficio'] ?? ''}';
    _salary.text = job['salario']?.toString() ?? '';

    final state = '${job['estado'] ?? ''}';
    if (_states.containsKey(state)) {
      _stateName = state;
    } else {
      final matchingStates = _states.entries
          .where((entry) => entry.value == '${job['sigla'] ?? ''}')
          .toList();
      _stateName = matchingStates.isEmpty ? null : matchingStates.first.key;
    }

    final category = job['categoria'];
    if (category is Map) {
      _categoryId = int.tryParse('${category['id']}');
    }
  }

  Future<void> _loadCategories() async {
    try {
      _categories = await _api.getList('categorias');
      if (_categories.isEmpty) {
        _categoryError = 'Nenhuma categoria foi encontrada no servidor.';
      }
    } on DioException {
      _categoryError = 'Não foi possível carregar as categorias.';
    } catch (_) {
      _categoryError = 'Não foi possível carregar as categorias.';
    }

    if (mounted) setState(() => _loadingCategories = false);
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Preencha este campo.';
    }
    return null;
  }

  String? _validateSalary(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null || parsed < 0 || parsed > 999999.99) {
      return 'Informe um salário válido.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_stateName == null || _categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione o estado e a categoria da vaga.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final salaryText = _salary.text.trim().replaceAll(',', '.');
    final payload = <String, dynamic>{
      'titulo': _title.text.trim(),
      'cidade': _city.text.trim(),
      'bairro': _neighborhood.text.trim().isEmpty
          ? null
          : _neighborhood.text.trim(),
      'estado': _stateName,
      'sigla': _states[_stateName],
      'categorias_id': _categoryId,
      'descricao_resumida': _shortDescription.text.trim().isEmpty
          ? null
          : _shortDescription.text.trim(),
      'descricao_completa': _description.text.trim(),
      'requisito': _requirements.text.trim().isEmpty
          ? null
          : _requirements.text.trim(),
      'beneficio': _benefits.text.trim().isEmpty ? null : _benefits.text.trim(),
      'salario': salaryText.isEmpty ? null : double.parse(salaryText),
    };

    try {
      if (_editing) {
        await _api.put('minhas-vagas/${widget.job!['id']}', data: payload);
      } else {
        await _api.post('minhas-vagas', data: payload);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _editing
                ? 'Vaga atualizada com sucesso!'
                : 'Vaga publicada com sucesso!',
          ),
        ),
      );
      Navigator.pop(context, true);
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      String message = 'Não foi possível salvar a vaga.';
      if (data is Map) {
        if (data['errors'] is Map) {
          final errors = data['errors'] as Map;
          for (final value in errors.values) {
            if (value is List && value.isNotEmpty) {
              message = value.first.toString();
              break;
            }
          }
        } else if (data['message'] != null) {
          message = data['message'].toString();
        }
      } else if (error.response == null) {
        message = 'Falha de conexão. Verifique se o Laravel está aberto.';
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ocorreu um erro ao salvar a vaga.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _city.dispose();
    _neighborhood.dispose();
    _shortDescription.dispose();
    _description.dispose();
    _requirements.dispose();
    _benefits.dispose();
    _salary.dispose();
    super.dispose();
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    int? maxLength,
    bool required = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        validator: validator ?? (required ? _required : null),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
          alignLabelWithHint: maxLines > 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar vaga' : 'Anunciar vaga'),
        actions: const [AppMenuButton()],
      ),
      body: _loadingCategories
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_categoryError != null) ...[
                  Material(
                    color: const Color(0xFFFFF3CD),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_categoryError!),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _loadingCategories = true;
                        _categoryError = null;
                      });
                      _loadCategories();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tentar carregar categorias novamente'),
                  ),
                  const SizedBox(height: 14),
                ],
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _field(
                        'Título da vaga',
                        _title,
                        required: true,
                        maxLength: 100,
                      ),
                      _field('Cidade', _city, required: true, maxLength: 100),
                      DropdownButtonFormField<String>(
                        initialValue: _stateName,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Estado',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: _states.entries
                            .map(
                              (entry) => DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.key),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() => _stateName = value);
                        },
                        validator: (value) =>
                            value == null ? 'Selecione o estado.' : null,
                      ),
                      const SizedBox(height: 14),
                      _field(
                        'Bairro (opcional)',
                        _neighborhood,
                        maxLength: 100,
                      ),
                      DropdownButtonFormField<int>(
                        initialValue: _categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Categoria',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: _categories
                            .map(
                              (category) => DropdownMenuItem<int>(
                                value: int.tryParse('${category['id']}'),
                                child: Text('${category['titulo'] ?? ''}'),
                              ),
                            )
                            .where((item) => item.value != null)
                            .toList(),
                        onChanged: _categories.isEmpty
                            ? null
                            : (value) {
                                setState(() => _categoryId = value);
                              },
                        validator: (value) =>
                            value == null ? 'Selecione a categoria.' : null,
                      ),
                      const SizedBox(height: 14),
                      _field(
                        'Descrição resumida',
                        _shortDescription,
                        maxLines: 2,
                        maxLength: 260,
                      ),
                      _field(
                        'Descrição completa',
                        _description,
                        maxLines: 5,
                        maxLength: 5500,
                        required: true,
                      ),
                      _field(
                        'Requisitos',
                        _requirements,
                        maxLines: 3,
                        maxLength: 600,
                      ),
                      _field(
                        'Benefícios',
                        _benefits,
                        maxLines: 3,
                        maxLength: 1000,
                      ),
                      _field(
                        'Salário (R\$)',
                        _salary,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: _validateSalary,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _saving || _categories.isEmpty
                              ? null
                              : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _saving
                                ? 'Salvando...'
                                : _editing
                                ? 'Salvar alterações'
                                : 'Publicar vaga',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
