import 'package:flutter/material.dart';

import '../services/app_navigation.dart';

class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Abrir menu de navegação',
    onPressed: () => AppNavigation.openMenu(context),
    icon: const Icon(Icons.menu_rounded),
  );
}
