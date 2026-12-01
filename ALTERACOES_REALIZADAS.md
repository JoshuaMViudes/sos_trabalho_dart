# SOS Trabalho — alterações desta revisão

## Aplicativo Flutter
- Endereço da API configurável por `--dart-define=API_BASE_URL`, mantendo `10.0.2.2` como padrão de desenvolvimento no emulador.
- Integração dos arquivos Android fornecidos ao projeto Flutter; removidos `local.properties` e caches específicos da máquina.
- Nova tela de favoritos, consumindo `GET /api/v1/favoritos` e removendo por `POST /api/v1/favoritos/{id}/toggle`.
- Acesso aos favoritos na tela inicial e ação de favoritar/remover nos detalhes da vaga.
- Confirmação explícita antes de enviar candidatura.
- Confirmação antes de cancelar candidatura, com bloqueio de cliques repetidos e retorno visual.
- Confirmação antes de sair da conta.
- Atualização periódica do chat a cada 8 segundos usando o parâmetro incremental `depois_de` já suportado pela API.

## Limitações ainda existentes
- Não foi implementada no Flutter uma área completa de criação/edição/renovação de vagas e gerenciamento dos candidatos; o backend já possui endpoints correspondentes.
- Recuperação de senha, exclusão de conta, avaliações pelo aplicativo, edição de documentos e pagamentos não foram implementados nesta rodada.
- Notificações push em segundo plano não foram configuradas; a tela continua consultando a API quando aberta.
- Não foram executados testes de integração entre site e app, pois não há ambiente Laravel configurado com banco e servidor disponíveis nesta execução.
- Não foi possível executar `flutter pub get`, `dart format`, `flutter analyze` ou gerar APK porque o SDK Flutter/Dart não está instalado neste ambiente.
