/// Customer-readable reservation states shared by merchant and market screens.
/// The PostgreSQL functions enforce authorization and state transitions.
String reservationStatusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'Awaiting shop confirmation';
    case 'confirmed':
      return 'Ready for pickup';
    case 'fulfilled':
      return 'Picked up';
    case 'rejected':
      return 'Declined by shop';
    case 'cancelled':
      return 'Cancelled';
    default:
      return 'Unknown status';
  }
}

bool reservationCanCancel(String status) =>
    status == 'pending' || status == 'confirmed';

List<String> reservationMerchantActions(String status) {
  switch (status) {
    case 'pending':
      return const ['confirm', 'reject'];
    case 'confirmed':
      return const ['fulfill', 'cancel'];
    default:
      return const [];
  }
}

bool isValidReservationQuantity(int quantity) =>
    quantity >= 1 && quantity <= 20;
