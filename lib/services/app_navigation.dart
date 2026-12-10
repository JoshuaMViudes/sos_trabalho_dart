import 'package:flutter/material.dart';

import '../screens/companies_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/institutional_pages_screen.dart';
import '../screens/my_jobs_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/support_screen.dart';
import '../theme.dart';

class AppNavigation {
  AppNavigation._();

  static ValueChanged<int>? onSelectTab;

  static Future<void> openMenu(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: Colors.white,
        builder: (_) => const _AppNavigationMenu(),
      );
}

class _AppNavigationMenu extends StatelessWidget {
  const _AppNavigationMenu();

  void _selectTab(BuildContext context, int index) {
    Navigator.pop(context);
    AppNavigation.onSelectTab?.call(index);
  }

  void _openPage(BuildContext context, Widget page) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(builder: (_) => page));
  }

  Widget _tabItem(
    BuildContext context,
    IconData icon,
    String label,
    int index,
  ) => ListTile(
    leading: Icon(icon, color: AppColors.brand),
    title: Text(label),
    onTap: () => _selectTab(context, index),
  );

  Widget _pageItem(
    BuildContext context,
    IconData icon,
    String label,
    Widget page,
  ) => ListTile(
    leading: Icon(icon, color: AppColors.brand),
    title: Text(label),
    onTap: () => _openPage(context, page),
  );

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .82,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.brand, AppColors.navy],
            ),
          ),
          child: const Row(
            children: [
              Icon(Icons.work_outline_rounded, color: Colors.white, size: 28),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SOS Trabalho',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Acesse todas as áreas',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              ExpansionTile(
                leading: const Icon(Icons.grid_view_rounded),
                title: const Text('Navegação principal'),
                initiallyExpanded: true,
                children: [
                  _tabItem(context, Icons.home_outlined, 'Início', 0),
                  _tabItem(context, Icons.search_rounded, 'Buscar vagas', 1),
                  _tabItem(
                    context,
                    Icons.assignment_outlined,
                    'Candidaturas',
                    2,
                  ),
                  _tabItem(
                    context,
                    Icons.chat_bubble_outline_rounded,
                    'Mensagens',
                    3,
                  ),
                  _tabItem(
                    context,
                    Icons.smart_toy_outlined,
                    'Assistente SOS',
                    4,
                  ),
                  _tabItem(
                    context,
                    Icons.person_outline_rounded,
                    'Meu perfil',
                    5,
                  ),
                ],
              ),
              ExpansionTile(
                leading: const Icon(Icons.manage_accounts_outlined),
                title: const Text('Oportunidades e conta'),
                children: [
                  _pageItem(
                    context,
                    Icons.favorite_border_rounded,
                    'Vagas favoritas',
                    const FavoritesScreen(),
                  ),
                  _pageItem(
                    context,
                    Icons.business_outlined,
                    'Empresas',
                    const CompaniesScreen(),
                  ),
                  _pageItem(
                    context,
                    Icons.post_add_rounded,
                    'Minhas vagas',
                    const MyJobsScreen(),
                  ),
                  _pageItem(
                    context,
                    Icons.notifications_none_rounded,
                    'Notificações',
                    const NotificationsScreen(),
                  ),
                ],
              ),
              ExpansionTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('Ajuda e informações'),
                children: [
                  _pageItem(
                    context,
                    Icons.menu_book_outlined,
                    'Sobre, termos e privacidade',
                    const InstitutionalPagesScreen(),
                  ),
                  _pageItem(
                    context,
                    Icons.support_agent_rounded,
                    'Ajuda e suporte',
                    const SupportScreen(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
