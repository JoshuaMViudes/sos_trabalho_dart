import '../widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'chatbot_screen.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  static const String supportEmail = 'ajuda@sostrabalho.com';

  Future<void> _copyEmail(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: supportEmail));

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('E-mail copiado com sucesso!')),
    );
  }

  Widget _faq(String question, String answer) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: const Icon(Icons.help_outline, color: AppColors.primary),
        title: Text(
          question,
          style: const TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w600,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              answer,
              style: const TextStyle(color: AppColors.muted, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: const [AppMenuButton()],
        title: const Text('Ajuda e suporte'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.support_agent,
                size: 55,
                color: AppColors.primary,
              ),
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Como podemos ajudar?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Bem-vindo à central de ajuda do SOS Trabalho! '
            'Nosso objetivo é facilitar o encontro entre pessoas '
            'que procuram oportunidades profissionais e empresas '
            'que precisam de trabalhadores.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.6),
          ),

          const SizedBox(height: 20),

          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.smart_toy_outlined, color: AppColors.primary),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Assistente virtual',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Converse com nosso assistente para tirar dúvidas rapidamente.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ChatbotScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const Text('Conversar agora'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Dúvidas frequentes',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
            ),
          ),

          const SizedBox(height: 12),

          _faq(
            'Como encontrar uma vaga?',
            'Acesse a página inicial do aplicativo e explore as '
                'oportunidades disponíveis. Você também pode utilizar '
                'a pesquisa e os filtros para encontrar vagas de acordo '
                'com sua localização e interesses.',
          ),

          _faq(
            'Como me candidatar a uma oportunidade?',
            'Abra os detalhes da vaga desejada e selecione a opção '
                'de candidatura. Confira as informações antes de '
                'confirmar o envio. Depois, acompanhe o andamento '
                'pela área de candidaturas.',
          ),

          _faq(
            'Como anunciar uma vaga?',
            'Entre na sua conta e acesse a área de gerenciamento '
                'de vagas. Preencha as informações da oportunidade '
                'com atenção e publique o anúncio para que outros '
                'usuários possam encontrá-lo.',
          ),

          _faq(
            'Como acompanhar minhas candidaturas?',
            'Acesse a área de candidaturas para consultar as '
                'oportunidades nas quais você demonstrou interesse '
                'e verificar as atualizações de cada processo.',
          ),

          _faq(
            'Esqueci minha senha. O que fazer?',
            'Utilize as opções de acesso disponíveis na plataforma. '
                'Se não conseguir entrar na sua conta, entre em contato '
                'com nossa equipe de suporte.',
          ),

          _faq(
            'Como manter minha conta segura?',
            'Não compartilhe sua senha com outras pessoas. '
                'Mantenha seus dados atualizados e desconfie de '
                'solicitações suspeitas ou propostas que peçam '
                'informações pessoais desnecessárias.',
          ),

          const SizedBox(height: 20),

          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Icon(
                    Icons.email_outlined,
                    size: 38,
                    color: AppColors.primary,
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Ainda precisa de ajuda?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Entre em contato com nossa equipe pelo e-mail '
                    'abaixo. Descreva sua dúvida ou problema para '
                    'que possamos orientar você.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, height: 1.5),
                  ),

                  const SizedBox(height: 14),

                  SelectableText(
                    supportEmail,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _copyEmail(context),
                      icon: const Icon(Icons.copy),
                      label: const Text('Copiar e-mail'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'SOS Trabalho • Conectando pessoas e oportunidades.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
