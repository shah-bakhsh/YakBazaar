import 'package:intl/intl.dart';

/// Deterministic merchant metrics assistant; this is NOT a generative AI model.
/// All values are supplied by the owner-authorized assistant_shop_metrics RPC.
class AssistantReply {
  const AssistantReply({
    required this.title,
    required this.body,
    required this.source,
  });

  final String title;
  final String body;
  final String source;
}

String _amount(Object? value) {
  final number = value is num ? value.toDouble() :
    double.tryParse(value?.toString() ?? '') ?? 0;
  return 'Rs ${NumberFormat('#,##0.00', 'en_US').format(number)}';
}

int _count(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

List<Map<String, dynamic>> _rows(Object? value) {
  if (value is! List) return const [];
  return value.whereType<Map>().map((row) =>
    row.map((key, entry) => MapEntry(key.toString(), entry))).toList();
}

/// Deliberately answers only supported, read-only questions. Unsupported
/// questions must never receive invented answers or proposed database changes.
AssistantReply answerShopQuestion(String question, Map<String, dynamic> metrics) {
  final prompt = question.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  const verified = 'Read-only owner-authorized Supabase shop metrics. '
    'Numbers reflect records stored in your business account.';

  if (prompt.contains('today') &&
      (prompt.contains('sell') || prompt.contains('sale') ||
       prompt.contains('revenue') || prompt.contains('earn'))) {
    final count = _count(metrics['today_sales_count']);
    return AssistantReply(
      title: 'Today’s sales',
      body: 'Today (Pakistan time), your shop recorded '
        '${_amount(metrics['today_revenue'])} from $count '
        '${count == 1 ? 'sale' : 'sales'}.',
      source: '$verified Today begins at midnight Asia/Karachi.',
    );
  }

  if (prompt.contains('week') || prompt.contains('7 day') ||
      prompt.contains('seven day')) {
    final count = _count(metrics['last7_sales_count']);
    return AssistantReply(
      title: 'Sales in the last seven days',
      body: 'Over the rolling last seven days, your shop recorded '
        '${_amount(metrics['last7_revenue'])} from $count '
        '${count == 1 ? 'sale' : 'sales'}.',
      source: '$verified Window: rolling past seven days.',
    );
  }

  if (prompt.contains('restock') || prompt.contains('low stock') ||
      prompt.contains('out of stock') || prompt.contains('reorder') ||
      prompt.contains('inventory') || prompt.contains('running low')) {
    final low = _rows(metrics['low_stock_products']);
    final total = _count(metrics['low_stock_count']);
    if (total == 0 || low.isEmpty) {
      return const AssistantReply(
        title: 'Low-stock check',
        body: 'No active products are at or below their minimum '
          'available-stock level right now.',
        source: verified,
      );
    }
    final lines = low.map((p) =>
      '• ${p['name'] ?? 'Product'}: ${_count(p['available'])} available; '
      'suggested reorder ${_count(p['suggested_order'])} units.').join('\n');
    final extra = total > low.length
        ? '\nAnd ${total - low.length} more low-stock products.'
        : '';
    return AssistantReply(
      title: 'Products to restock',
      body: '$total active ${total == 1 ? 'product needs' : 'products need'} '
        'attention:\n$lines$extra\n\nThese are rule-based suggestions '
        '(target stock = twice your minimum), not an AI demand forecast.',
      source: '$verified Available = physical stock minus confirmed pickup holds.',
    );
  }

  if (prompt.contains('best') || prompt.contains('top sell') ||
      prompt.contains('most sold') || prompt.contains('sold the most') ||
      prompt.contains('popular')) {
    final rows = _rows(metrics['top_sellers']);
    if (rows.isEmpty) {
      return const AssistantReply(
        title: 'Top-selling products',
        body: 'No sales were recorded in the last seven days yet. '
          'Complete a sale to see top-selling products here.',
        source: '$verified Ranking window: last seven days.',
      );
    }
    final lines = rows.map((r) =>
      '• ${r['name'] ?? 'Product'}: ${_count(r['quantity'])} sold').join('\n');
    return AssistantReply(
      title: 'Best sellers',
      body: 'Your top products in the last seven days, ranked by units sold:\n$lines',
      source: '$verified Computed from recorded sale items.',
    );
  }

  if (prompt.contains('credit') || prompt.contains('owed') ||
      prompt.contains('outstanding') || prompt.contains('debt') ||
      prompt.contains('receivable')) {
    return AssistantReply(
      title: 'Customer credit balance',
      body: 'Net outstanding customer credit is '
        '${_amount(metrics['outstanding_credit'])}.\n'
        'This equals recorded credit charges minus recorded repayments. '
        'Review the ledger before making collection decisions.',
      source: '$verified Includes the full shop credit ledger; '
        'no customer identity is shared here.',
    );
  }

  if (prompt.contains('reservation') || prompt.contains('pickup') ||
      prompt.contains('pending request') || prompt.contains('order request')) {
    final count = _count(metrics['pending_reservations']);
    return AssistantReply(
      title: 'Pickup requests',
      body: 'You have $count pending pickup '
        '${count == 1 ? 'request' : 'requests'} waiting for shop approval. '
        'Open More → Pickup requests to review them.',
      source: '$verified Only requests awaiting merchant approval are counted.',
    );
  }

  if (prompt.contains('overview') || prompt.contains('summary') ||
      prompt.contains('how is my shop') || prompt.contains('business today')) {
    return AssistantReply(
      title: 'Your shop at a glance',
      body: 'Today’s sales: ${_amount(metrics['today_revenue'])}.\n'
        'Active products: ${_count(metrics['product_count'])}.\n'
        'Low-stock products: ${_count(metrics['low_stock_count'])}.\n'
        'Pending pickup requests: ${_count(metrics['pending_reservations'])}.',
      source: verified,
    );
  }

  return const AssistantReply(
    title: 'What I can help with',
    body: 'I can answer questions about today’s sales, the last seven '
      'days of sales, best-selling products, low stock, outstanding '
      'customer credit, pending reservations, and your shop overview.\n\n'
      'I cannot forecast market prices, change stock, or make sales for you.',
    source: 'This preview uses rule-based question matching and verified shop '
      'metrics; no generative AI model is connected.',
  );
}
