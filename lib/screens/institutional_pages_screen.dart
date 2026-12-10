import '../widgets/app_menu_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';

class InstitutionalPagesScreen extends StatefulWidget {
  const InstitutionalPagesScreen({super.key});

  @override
  State<InstitutionalPagesScreen> createState() =>
      _InstitutionalPagesScreenState();
}

class _InstitutionalPagesScreenState extends State<InstitutionalPagesScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _pages = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!_loading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final pages = await _api.getList('paginas');
      if (!mounted) return;
      setState(() {
        _pages = pages;
        _error = null;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.response?.data is Map
            ? error.response!.data['message']?.toString()
            : 'Não foi possível conectar ao servidor.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível carregar estas informações.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  IconData _icon(String value) => switch (value) {
    'info' => Icons.info_outline_rounded,
    'route' => Icons.route_outlined,
    'help' => Icons.help_outline_rounded,
    'gavel' => Icons.gavel_rounded,
    'lock' => Icons.lock_outline_rounded,
    _ => Icons.article_outlined,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      actions: const [AppMenuButton()],
      title: const Text('Sobre e informações'),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? _InformationState(
            icon: Icons.wifi_off_rounded,
            title: 'Não foi possível carregar',
            message: _error!,
            action: 'Tentar novamente',
            onAction: _load,
          )
        : _pages.isEmpty
        ? const _InformationState(
            icon: Icons.article_outlined,
            title: 'Nenhuma página disponível',
            message: 'As informações institucionais aparecerão aqui.',
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.brand, AppColors.navy],
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_outlined, color: Colors.white, size: 28),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Transparência e confiança',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Consulte como o SOS Trabalho funciona e como cuidamos dos seus dados.',
                            style: TextStyle(color: Colors.white, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Explore',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Termos, privacidade e informações da plataforma.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              for (final page in _pages) ...[
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InstitutionalPageDetailScreen(
                          slug: '${page['slug'] ?? ''}',
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF0FC),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(
                              _icon('${page['icone'] ?? ''}'),
                              color: AppColors.brand,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${page['titulo'] ?? 'Informações'}',
                                  style: const TextStyle(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                if ('${page['resumo'] ?? ''}'.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '${page['resumo']}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
  );
}

class InstitutionalPageDetailScreen extends StatefulWidget {
  const InstitutionalPageDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  State<InstitutionalPageDetailScreen> createState() =>
      _InstitutionalPageDetailScreenState();
}

class _InstitutionalPageDetailScreenState
    extends State<InstitutionalPageDetailScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _page;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await _api.get('paginas/${widget.slug}');
      final rawPage = result['pagina'];
      if (!mounted) return;
      setState(() {
        _page = rawPage is Map ? Map<String, dynamic>.from(rawPage) : null;
        _error = null;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.response?.data is Map
            ? error.response!.data['message']?.toString()
            : 'Não foi possível conectar ao servidor.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível carregar esta página.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  IconData _sectionIcon(String title) {
    final normalized = title.toLowerCase();
    if (normalized.contains('dado') || normalized.contains('privacidade')) {
      return Icons.privacy_tip_outlined;
    }
    if (normalized.contains('local')) return Icons.location_on_outlined;
    if (normalized.contains('direito') || normalized.contains('termo')) {
      return Icons.gavel_rounded;
    }
    if (normalized.contains('contato') || normalized.contains('suporte')) {
      return Icons.support_agent_rounded;
    }
    return Icons.check_circle_outline_rounded;
  }

  IconData _pageIcon(String slug, String title) {
    final value = '$slug $title'.toLowerCase();
    if (value.contains('privacidade')) return Icons.shield_outlined;
    if (value.contains('termo')) return Icons.gavel_rounded;
    if (value.contains('funciona')) return Icons.route_rounded;
    if (value.contains('sobre')) return Icons.work_outline_rounded;
    return Icons.article_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final page = _page;
    final title = '${page?['titulo'] ?? 'Informações'}';
    final sections = page?['secoes'];

    return Scaffold(
      appBar: AppBar(title: Text(title), actions: const [AppMenuButton()]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || page == null
          ? _InformationState(
              icon: Icons.article_outlined,
              title: 'Página indisponível',
              message: _error ?? 'Não encontramos este conteúdo.',
              action: 'Tentar novamente',
              onAction: _load,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.brand, AppColors.navy],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.navy.withValues(alpha: .18),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .16),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              _pageIcon(widget.slug, title),
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'SOS TRABALHO  •  INFORMAÇÕES',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if ('${page['resumo'] ?? ''}'.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${page['resumo']}',
                          style: const TextStyle(
                            color: Colors.white,
                            height: 1.5,
                            fontSize: 14,
                          ),
                        ),
                      ],
                      if (page['atualizado_em'] != null) ...[
                        const SizedBox(height: 17),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .13),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.update_rounded,
                                size: 15,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Atualizado em ${page['atualizado_em']}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (sections is List)
                  for (final section in sections.whereType<Map>())
                    _InstitutionalSection(
                      title: '${section['titulo'] ?? ''}',
                      text: section['texto']?.toString(),
                      items: section['itens'] is List
                          ? section['itens'] as List
                          : const [],
                      icon: _sectionIcon('${section['titulo'] ?? ''}'),
                      numbered:
                          '${section['titulo'] ?? ''}'.toLowerCase().contains(
                            'quero',
                          ) ||
                          '${section['titulo'] ?? ''}'.toLowerCase().contains(
                            'passo',
                          ),
                    ),
              ],
            ),
    );
  }
}

class _InstitutionalSection extends StatelessWidget {
  const _InstitutionalSection({
    required this.title,
    required this.text,
    required this.items,
    required this.icon,
    required this.numbered,
  });

  final String title;
  final String? text;
  final List items;
  final IconData icon;
  final bool numbered;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.hairline),
      boxShadow: const [
        BoxShadow(
          color: Color(0x080E2D62),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF0FC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.brand),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 16,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        if (text != null && text!.trim().isNotEmpty) ...[
          const SizedBox(height: 13),
          Text(
            text!,
            style: const TextStyle(color: Color(0xFF293448), height: 1.6),
          ),
        ],
        for (var index = 0; index < items.length; index++) ...[
          SizedBox(height: index == 0 ? 13 : 10),
          _buildItem(items[index], index),
        ],
      ],
    ),
  );

  Widget _buildItem(dynamic item, int index) {
    if (item is Map) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FD),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ('${item['p'] ?? ''}'.isNotEmpty)
              Text(
                '${item['p']}',
                style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            if ('${item['r'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${item['r']}',
                style: const TextStyle(color: AppColors.muted, height: 1.45),
              ),
            ],
          ],
        ),
      );
    }

    final raw = '$item'.replaceFirst(RegExp(r'^\s*\d+[.)]\s*'), '');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (numbered)
          Container(
            width: 25,
            height: 25,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF0FC),
              shape: BoxShape.circle,
            ),
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                color: AppColors.brand,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 6, color: AppColors.accent),
          ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            raw,
            style: const TextStyle(color: Color(0xFF293448), height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _InformationState extends StatelessWidget {
  const _InformationState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: AppColors.brand),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, height: 1.4),
          ),
          if (action != null && onAction != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}
