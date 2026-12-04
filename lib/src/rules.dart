class SaleLine {
  const SaleLine(this.quantity, this.unitPrice);
  final int quantity;
  final double unitPrice;
}

class CreditEvent {
  const CreditEvent(this.amount, this.kind);
  final double amount;
  final String kind;
}

int remainingStock(int current, int sold) {
  if (sold < 1 || sold > current) throw ArgumentError('Insufficient stock');
  return current - sold;
}

bool isLowStock(int quantity, int minimum) => quantity <= minimum;

double saleTotal(List<SaleLine> items, double discount) {
  final subtotal = items.fold<double>(0,
      (sum, item) => sum + item.quantity * item.unitPrice);
  return (subtotal - discount).clamp(0.0, double.infinity).toDouble();
}

double creditBalance(List<CreditEvent> entries) => entries.fold<double>(
    0, (sum, event) => sum + (event.kind == 'payment' ? -event.amount : event.amount));
