import '../widgets/app_menu_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme.dart';
import 'notifications_screen.dart';
import 'support_screen.dart';
import 'my_jobs_screen.dart';
import 'companies_screen.dart';
import 'institutional_pages_screen.dart';
import 'admin_center_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _session = SessionService();
  final _api = ApiService();
  final _picker = ImagePicker();

  Map<String, dynamic>? _user;

  bool _loading = true;
  bool _loggingOut = false;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final r = await _api.me();
      final u = r['user'];

      if (u is Map) {
        _user = Map<String, dynamic>.from(u);
        await _session.updateUser(_user!);
      }
    } catch (_) {
      try {
        _user = await _session.getUser();
      } catch (_) {
        _user = null;
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _changePhoto() async {
    if (_uploadingPhoto || _loading) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'Alterar foto de perfil',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Tirar uma foto'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancelar'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );

    if (source == null || !mounted) return;

    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1000,
        maxHeight: 1000,
      );

      if (picked == null || !mounted) return;

      await _uploadPhoto(picked);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível selecionar a imagem.')),
      );
    }
  }

  Future<void> _uploadPhoto(XFile image) async {
    if (_uploadingPhoto) return;

    setState(() => _uploadingPhoto = true);

    try {
      final currentUser = _user ?? {};

      final formData = FormData.fromMap({
        '_method': 'PUT',
        'name': '${currentUser['name'] ?? 'Usuário'}',
        'cargo': '${currentUser['cargo'] ?? ''}',
        'biografia': '${currentUser['biografia'] ?? ''}',
        'cidade': '${currentUser['cidade'] ?? ''}',
        'estado': '${currentUser['estado'] ?? ''}',
        'sigla': '${currentUser['sigla'] ?? ''}',
        'foto': await MultipartFile.fromFile(image.path, filename: image.name),
      });

      final response = await _api.dio.post(
        'me',
        data: formData,
        options: Options(contentType: Headers.multipartFormDataContentType),
      );

      final data = response.data;
      final updatedUser = data is Map ? data['user'] : null;

      if (updatedUser is! Map) {
        throw Exception('Resposta inválida do servidor.');
      }

      _user = Map<String, dynamic>.from(updatedUser);

      await _session.updateUser(_user!);

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto de perfil atualizada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;

      final data = e.response?.data;
      String message = 'Não foi possível enviar a foto.';

      if (data is Map) {
        if (data['errors'] is Map && (data['errors'] as Map).isNotEmpty) {
          final errors = data['errors'] as Map;
          final firstError = errors.values.first;

          if (firstError is List && firstError.isNotEmpty) {
            message = firstError.first.toString();
          }
        } else if (data['message'] != null) {
          message = data['message'].toString();
        }
      } else if (e.response == null) {
        message = 'Falha de conexão com o servidor.';
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao atualizar a foto de perfil.')),
      );
    } finally {
      if (mounted) {
        setState(() => _uploadingPhoto = false);
      }
    }
  }

  Future<void> _edit() async {
    final u = _user ?? {};
    final values = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ProfileEditDialog(user: u),
    );
    if (values == null || !mounted) return;

    try {
      final result = await _api.put('me', data: values);
      final updatedUser = result['user'];

      if (updatedUser is Map) {
        _user = Map<String, dynamic>.from(updatedUser);
        await _session.updateUser(_user!);
      } else {
        await _loadUser();
      }

      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado com sucesso!')),
      );
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      final message = data is Map ? data['message']?.toString() : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message ??
                (error.response != null
                    ? 'Erro ao atualizar o perfil.'
                    : 'Falha de conexão. Verifique sua internet.'),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível atualizar o perfil.')),
      );
    }
  }

  Future<void> _logout() async {
    if (_loggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Deseja realmente encerrar sua sessão neste dispositivo?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _loggingOut = true);

    try {
      try {
        await _api.logout();
      } catch (_) {
        // A sessão local também será encerrada.
      }

      await _session.clear();
      if (Firebase.apps.isNotEmpty) {
        try {
          await FirebaseAuth.instance.signOut();
        } catch (_) {}
      }

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
    } finally {
      if (mounted) {
        setState(() => _loggingOut = false);
      }
    }
  }

  Widget _avatar(String photo, String name) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundColor: AppColors.primary,
          child: ClipOval(
            child: photo.isNotEmpty
                ? Image.network(
                    photo,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _avatarFallback(name),
                  )
                : _avatarFallback(name),
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback(String name) {
    return Container(
      width: 100,
      height: 100,
      alignment: Alignment.center,
      color: AppColors.primary,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 36,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: const TextStyle(color: AppColors.muted, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool danger = false,
  }) {
    return Card(
      color: Colors.white,
      child: ListTile(
        leading: Icon(icon, color: danger ? Colors.red : AppColors.primary),
        title: Text(
          title,
          style: TextStyle(
            color: danger ? Colors.red : AppColors.navy,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _user ?? {};

    final name = '${user['name'] ?? 'Usuário'}';
    final email = '${user['email'] ?? ''}';
    final cargo = '${user['cargo'] ?? ''}';
    final bio = '${user['biografia'] ?? ''}';
    final city = '${user['cidade'] ?? ''}';
    final state = '${user['estado'] ?? ''}';
    final sigla = '${user['sigla'] ?? ''}';
    final photo = '${user['foto_url'] ?? ''}';
    final type = '${user['tipo'] ?? ''}';

    final rating = '${user['media_avaliacoes'] ?? '0.0'}';
    final reviews = '${user['total_avaliacoes'] ?? '0'}';

    final location = [
      city,
      state,
      sigla,
    ].where((v) => v.trim().isNotEmpty).toSet().join(' - ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Perfil'),
        actions: [
          const AppMenuButton(),
          IconButton(
            onPressed: _loading ? null : _loadUser,
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar perfil',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _uploadingPhoto ? null : _changePhoto,
                        child: _avatar(photo, name),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _uploadingPhoto
                            ? 'Enviando foto...'
                            : 'Toque na foto para alterar',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                      if (_uploadingPhoto) ...[
                        const SizedBox(height: 8),
                        const SizedBox(
                          width: 120,
                          child: LinearProgressIndicator(),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      if (cargo.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          cargo,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                      if (type.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          type,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 20),
                          const SizedBox(width: 5),
                          Text(
                            '$rating ($reviews avaliações)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Sobre mim',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                _infoCard(
                  icon: Icons.person_outline,
                  title: 'Biografia',
                  value: bio.isNotEmpty
                      ? bio
                      : 'Você ainda não adicionou uma biografia.',
                ),
                _infoCard(
                  icon: Icons.work_outline,
                  title: 'Profissão / Cargo',
                  value: cargo.isNotEmpty ? cargo : 'Não informado.',
                ),
                _infoCard(
                  icon: Icons.location_on_outlined,
                  title: 'Localização',
                  value: location.isNotEmpty
                      ? location
                      : 'Localização não informada.',
                ),
                _infoCard(
                  icon: Icons.email_outlined,
                  title: 'E-mail',
                  value: email.isNotEmpty ? email : 'Não informado.',
                ),
                const SizedBox(height: 18),
                const Text(
                  'Minha conta',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                _tile(Icons.person_outline, 'Editar perfil', _edit),
                if (user['is_admin'] == true ||
                    ['admin', 'superadmin'].contains(user['role']))
                  _tile(
                    Icons.admin_panel_settings_outlined,
                    'Painel administrativo',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminCenterScreen(),
                      ),
                    ),
                  ),
                _tile(
                  Icons.work_outline,
                  'Minhas vagas',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyJobsScreen()),
                  ),
                ),
                _tile(
                  Icons.notifications_outlined,
                  'Notificações',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
                _tile(
                  Icons.business_outlined,
                  'Empresas',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CompaniesScreen()),
                  ),
                ),
                _tile(
                  Icons.info_outline,
                  'Sobre, termos e privacidade',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const InstitutionalPagesScreen(),
                    ),
                  ),
                ),
                _tile(
                  Icons.help_outline,
                  'Ajuda e suporte',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SupportScreen()),
                  ),
                ),
                _tile(
                  Icons.logout,
                  _loggingOut ? 'Saindo...' : 'Sair',
                  _logout,
                  danger: true,
                ),
              ],
            ),
    );
  }
}

class _ProfileEditDialog extends StatefulWidget {
  const _ProfileEditDialog({required this.user});

  final Map<String, dynamic> user;

  @override
  State<_ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<_ProfileEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _cargo;
  late final TextEditingController _bio;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _sigla;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: '${widget.user['name'] ?? ''}');
    _cargo = TextEditingController(text: '${widget.user['cargo'] ?? ''}');
    _bio = TextEditingController(text: '${widget.user['biografia'] ?? ''}');
    _city = TextEditingController(text: '${widget.user['cidade'] ?? ''}');
    _state = TextEditingController(text: '${widget.user['estado'] ?? ''}');
    _sigla = TextEditingController(text: '${widget.user['sigla'] ?? ''}');
  }

  @override
  void dispose() {
    _name.dispose();
    _cargo.dispose();
    _bio.dispose();
    _city.dispose();
    _state.dispose();
    _sigla.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(<String, String>{
      'name': _name.text.trim(),
      'cargo': _cargo.text.trim(),
      'biografia': _bio.text.trim(),
      'cidade': _city.text.trim(),
      'estado': _state.text.trim(),
      'sigla': _sigla.text.trim().toUpperCase(),
    });
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        validator: validator,
        textCapitalization: label == 'UF'
            ? TextCapitalization.characters
            : TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: maxLines > 1,
          counterText: '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * .62;
    return AlertDialog(
      title: const Text('Editar perfil'),
      content: SizedBox(
        width: 420,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Form(
            key: _formKey,
            child: ListView(
              shrinkWrap: true,
              children: [
                const Text(
                  'Mantenha seus dados profissionais atualizados.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                _field(
                  'Nome',
                  _name,
                  maxLength: 255,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Informe seu nome.'
                      : null,
                ),
                _field('Cargo / Profissão', _cargo, maxLength: 100),
                _field('Biografia', _bio, maxLines: 4, maxLength: 1000),
                _field('Cidade', _city, maxLength: 100),
                _field('Estado', _state, maxLength: 60),
                _field('UF', _sigla, maxLength: 2),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.check_rounded),
          label: const Text('Salvar alterações'),
        ),
      ],
    );
  }
}
