class Invoice {
  const Invoice({
    required this.id,
    required this.clientName,
    required this.amount,
    required this.status,
    required this.dueDate,
    required this.issuedAt,
  });

  final String id;
  final String clientName;
  final double amount;
  final InvoiceStatus status;
  final DateTime dueDate;
  final DateTime issuedAt;
}

enum InvoiceStatus { draft, sent, paid, overdue }
