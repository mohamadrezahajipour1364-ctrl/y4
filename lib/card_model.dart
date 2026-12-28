class BankCard {
  final String id;
  final String bankId;
  final String owner;
  final String number;
  final String? iban;
  final String? title;

  const BankCard({
    required this.id,
    required this.bankId,
    required this.owner,
    required this.number,
    this.iban,
    this.title,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'bankId': bankId,
    'owner': owner,
    'number': number,
    'iban': iban,
    'title': title,
  };

  factory BankCard.fromJson(Map<String, dynamic> json) => BankCard(
    id: json['id'] as String,
    bankId: json['bankId'] as String,
    owner: json['owner'] as String,
    number: json['number'] as String,
    // Backward-compatible with backups created before the Sheba field existed.
    iban: json['iban'] as String?,
    title: json['title'] as String?,
  );
}
