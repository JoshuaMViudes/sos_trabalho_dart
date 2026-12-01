# SOS Trabalho — relatório da revisão e alterações

## Entregáveis
- `sostrabalhoapp-corrigido.zip`: Flutter atualizado e pasta `android/` fornecida integrada ao projeto.
- `sostrabalhosite-corrigido.zip`: Laravel com proteção adicional contra candidaturas duplicadas.

## O que foi alterado

### Aplicativo Flutter
1. A URL da API agora pode ser configurada com `--dart-define=API_BASE_URL=...`; o endereço do emulador continua como padrão.
2. Os arquivos Android do ZIP enviado foram colocados em `sostrabalhoapp/android/`. Arquivos locais de máquina (`local.properties`) e cache Gradle foram excluídos do pacote.
3. Criada a tela de favoritos consumindo os endpoints Laravel existentes.
4. Incluído acesso aos favoritos na tela inicial.
5. Incluído botão para favoritar/remover vaga nos detalhes, persistindo no Laravel.
6. Incluída confirmação antes de enviar candidatura.
7. Incluída confirmação antes de cancelar candidatura, com trava contra cliques repetidos.
8. Incluída confirmação antes de sair da conta.
9. Chat consulta novas mensagens periodicamente (8 segundos), usando `depois_de` para buscar mensagens incrementais.

### Laravel
1. Criada migration para eliminar duplicatas antigas de candidatura por usuário/vaga, preservando a mais antiga.
2. Criado índice único no banco para impedir que o mesmo usuário se candidate duas vezes à mesma vaga, inclusive em requisições simultâneas.
3. Tratamento de colisão no endpoint de candidatura para retornar HTTP 422 com mensagem compreensível, em vez de erro interno.

## Arquitetura e integração
O código revisado do site e os endpoints `/api/v1` usam os mesmos modelos/tabelas do Laravel. O aplicativo usa `ApiService` para consultar essa API. Portanto, a base técnica para dados compartilhados existe; a URL do servidor no Flutter precisa apontar para a instalação Laravel correta. Não foi criado banco separado para o app.

## Verificações feitas
- `php -l` executado em todos os arquivos PHP de `app/`, `routes/` e `database/migrations/`: sem erros de sintaxe.
- Inspeção estática dos endpoints de autenticação, vagas, candidaturas, favoritos, mensagens, notificações e avaliações.
- ZIPs verificados com `unzip -t`.

## Verificações não executadas
- `flutter pub get`, `dart format .`, `flutter analyze` e build APK: Flutter/Dart não estão instalados neste ambiente.
- `php artisan route:list`, `php artisan migrate:status` e testes Laravel: pasta `vendor/`/dependências Composer não estão instaladas neste ambiente.
- Testes reais de integração entre navegador e aplicativo: não havia servidor Laravel e banco de execução disponíveis nesta sessão.

## Pendências conhecidas — não declarar como prontas
- Flutter ainda não tem painel completo para criar/editar/renovar vagas e gerenciar candidatos, embora o Laravel já exponha endpoints de `minhas-vagas`.
- Recuperação de senha por API no Flutter não foi concluída.
- Exclusão de conta não foi concluída.
- Avaliações pelo Flutter não foram concluídas.
- Push notifications em segundo plano não foram configuradas.
- Documentos, verificação e pagamentos continuam sem integração indicada no próprio perfil do app.
- É necessário configurar a URL pública HTTPS para produção e configurar assinatura de release Android antes de publicar.

## Como configurar a API
No emulador Android, o padrão `http://10.0.2.2:8000/api/v1/` funciona apenas se o Laravel estiver rodando na máquina host na porta 8000.
Para celular físico, configure o IP/host acessível:

```bash
flutter run --dart-define=API_BASE_URL=http://IP_DO_COMPUTADOR:8000/api/v1/
```

Em produção, use HTTPS:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://SEU-DOMINIO/api/v1/
```

## Aplicação da migration
Faça backup do banco antes de aplicar em produção e execute no diretório Laravel:

```bash
php artisan migrate
```
