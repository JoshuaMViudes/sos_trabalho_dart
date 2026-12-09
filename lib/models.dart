class Job {
  final int id;
  final String title, company, location, payment, schedule, rating, description;
  final bool urgent, mine, favorited;
  final Map<String, dynamic> raw;
  const Job({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.payment,
    required this.schedule,
    required this.urgent,
    required this.rating,
    required this.description,
    this.mine = false,
    this.favorited = false,
    this.raw = const {},
  });
  factory Job.fromJson(Map<String, dynamic> j) {
    final salary = j['salario'];
    final amount = salary == null ? 'A combinar' : 'R\$ ${salary.toString()}';
    final advertiser = j['anunciante'];
    return Job(
      id: int.tryParse('${j['id']}') ?? 0,
      title: '${j['titulo'] ?? 'Vaga'}',
      company:
          '${j['empresa'] ?? (advertiser is Map ? advertiser['nome'] : null) ?? 'Anunciante'}',
      location:
          '${j['localizacao'] ?? [j['bairro'], j['cidade'], j['sigla']].where((x) => x != null && '$x'.isNotEmpty).join(' - ')}',
      payment: amount,
      schedule: '${j['horario'] ?? 'A combinar'}',
      urgent: j['urgente'] == true,
      rating: '${j['avaliacao'] ?? '—'}',
      description:
          '${j['descricao_completa'] ?? j['descricao_resumida'] ?? 'Sem descrição.'}',
      mine: j['minha'] == true,
      favorited: j['favoritada'] == true,
      raw: Map<String, dynamic>.from(j),
    );
  }
}

class ChatConversation {
  final int id;
  final String name, lastMessage, time;
  final int unread;
  const ChatConversation({
    required this.id,
    required this.name,
    required this.lastMessage,
    required this.time,
    required this.unread,
  });
}
