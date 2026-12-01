import 'package:flutter/material.dart';

import '../theme.dart';

class PublicProfileScreen extends StatelessWidget {
  final Map<String, dynamic> user;

  const PublicProfileScreen({super.key, required this.user});

  Widget _avatar(String photo, String name) {
    return CircleAvatar(
      radius: 50,
      backgroundColor: AppColors.primary,
      child: ClipOval(
        child: photo.isNotEmpty
            ? Image.network(
                photo,
                width: 100,
                height: 100,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(name),
              )
            : _fallback(name),
      ),
    );
  }

  Widget _fallback(String name) {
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

  Widget _info({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            value,
            style: const TextStyle(color: AppColors.muted, height: 1.5),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = '${user['name'] ?? 'Usuário'}';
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
      appBar: AppBar(title: const Text('Perfil do usuário')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                _avatar(photo, name),
                const SizedBox(height: 12),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
                if (cargo.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(cargo, style: const TextStyle(color: AppColors.muted)),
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
                Text(
                  '★ $rating • $reviews avaliações',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Informações do usuário',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 12),
          _info(
            icon: Icons.person_outline,
            title: 'Biografia',
            value: bio.isNotEmpty ? bio : 'Nenhuma biografia informada.',
          ),
          _info(
            icon: Icons.work_outline,
            title: 'Profissão / Cargo',
            value: cargo.isNotEmpty ? cargo : 'Não informado.',
          ),
          _info(
            icon: Icons.location_on_outlined,
            title: 'Localização',
            value: location.isNotEmpty ? location : 'Não informada.',
          ),
        ],
      ),
    );
  }
}
