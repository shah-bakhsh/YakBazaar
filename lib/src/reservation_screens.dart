import 'package:flutter/material.dart';

import 'brand.dart';
import 'data.dart';
import 'reservation_rules.dart';

/// Request-only flow. The shop must still confirm stock and pickup.
class ReservationRequestSheet extends StatefulWidget {
  const ReservationRequestSheet({
    super.key,
    required this.repo,
    required this.listing,
  });

  final BazaarData repo;
  final Map<String, dynamic> listing;

  @override
  State<ReservationRequestSheet> createState() => _ReservationRequestSheetState();
}

class _ReservationRequestSheetState extends State<ReservationRequestSheet> {
  int quantity = 1;
  bool submitting = false;

  Future<void> submit() async {
    if (submitting || !isValidReservationQuantity(quantity)) return;
    setState(() => submitting = true);
    try {
      await widget.repo.requestReservation(widget.listing['id'].toString(), quantity);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      debugPrint('Reservation request failed: $error');
      if (!mounted) return;
      toast(context,
        'Could not send the request. You may already have an active request '
        'or the product may no longer be available.');
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(22, 24, 22,
        MediaQuery.viewInsetsOf(context).bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Request pickup reservation',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900,
                color: Palette.ink)),
            const SizedBox(height: 12),
            Text(widget.listing['name']?.toString() ?? 'Product',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('From ${widget.listing['shop_name'] ?? 'local shop'}',
              style: const TextStyle(color: Palette.muted)),
            const SizedBox(height: 24),
            const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w700)),
            Row(
              children: [
                IconButton(
                  tooltip: 'Decrease quantity',
                  onPressed: quantity > 1 && !submitting
                    ? () => setState(() => quantity--) : null,
                  icon: const Icon(Icons.remove_circle_outline)),
                Text('$quantity', style: const TextStyle(
                  fontWeight: FontWeight.w900, fontSize: 22)),
                IconButton(
                  tooltip: 'Increase quantity',
                  onPressed: quantity < 20 && !submitting
                    ? () => setState(() => quantity++) : null,
                  icon: const Icon(Icons.add_circle_outline)),
                const Spacer(),
                Text(formatMoney(asMoney(widget.listing['price']) * quantity),
                  style: const TextStyle(fontSize: 20,
                    color: Palette.green, fontWeight: FontWeight.w900)),
              ],
            ),
            const SizedBox(height: 16),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'This is a request, not a confirmed purchase. The shop will '
                  'review your request and confirm availability. '
                  'Pay cash at pickup only after the shop confirms.',
                  style: TextStyle(height: 1.5, color: Palette.ink),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity,
              child: FilledButton.icon(
                onPressed: submitting ? null : submit,
                icon: submitting
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2,
                        color: Colors.white))
                  : const Icon(Icons.send_outlined),
                label: Text(submitting ? 'Sending request...' : 'Send request'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity,
              child: TextButton(onPressed: submitting ? null :
                () => Navigator.pop(context, false),
                child: const Text('Not now'))),
          ],
        ),
      ),
    ),
  );
}

/// Merchant inbox and customer order history, each scoped by database RLS.
class ReservationHistoryScreen extends StatefulWidget {
  const ReservationHistoryScreen({
    super.key,
    required this.repo,
    required this.merchant,
    this.businessId,
  });

  final BazaarData repo;
  final bool merchant;
  final String? businessId;

  @override
  State<ReservationHistoryScreen> createState() =>
      _ReservationHistoryScreenState();
}

class _ReservationHistoryScreenState extends State<ReservationHistoryScreen> {
  late Future<List<Map<String, dynamic>>> future;
  String? workingId;
  String filter = 'all';

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = widget.merchant
      ? widget.repo.shopReservations(widget.businessId!)
      : widget.repo.myReservations();
  }

  void refresh() => setState(load);

  Future<void> act(Map<String, dynamic> reservation, String action) async {
    if (workingId != null) return;
    final id = reservation['id'].toString();

    final isFulfill = action == 'fulfill';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isFulfill ? 'Cash received and item handed over?' :
          action == 'confirm' ? 'Confirm this reservation?' :
          action == 'reject' ? 'Decline this request?' : 'Cancel reservation?'),
        content: Text(isFulfill
          ? 'Only continue after handing over the item AND receiving cash. '
            'This creates one recorded cash sale and reduces inventory.'
          : action == 'confirm'
          ? 'The requested quantity will be held for this customer. '
            'Other sales will not be able to use those units.'
          : 'This action will update the request. Any confirmed stock '
            'will be released if the reservation is cancelled.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Go back')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isFulfill ? 'Cash received · Complete' :
              action == 'confirm' ? 'Confirm' :
              action == 'reject' ? 'Decline' : 'Cancel reservation')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => workingId = id);
    try {
      final status = await widget.repo.changeReservation(id, action);
      if (!mounted) return;
      toast(context, 'Reservation updated: ${reservationStatusLabel(status)}');
      refresh();
    } catch (error) {
      debugPrint('Could not update reservation: $error');
      if (mounted) toast(context,
        'Could not update this reservation. It may have changed or stock '
        'may be unavailable. Refresh and try again.');
    } finally {
      if (mounted) setState(() => workingId = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.merchant ? 'Pickup requests' : 'My reservations'),
      actions: [
        IconButton(icon: const Icon(Icons.refresh),
          tooltip: 'Refresh reservations', onPressed: refresh),
      ],
    ),
    body: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 860),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              title: 'Could not load reservations',
              message: 'Check your connection and try again.',
              icon: Icons.cloud_off_outlined,
              action: FilledButton(onPressed: refresh,
                child: const Text('Try again')),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data!.where(
            (r) => filter == 'all' || r['status'] == filter,
          ).toList();
          return RefreshIndicator(
            onRefresh: () async {
              refresh();
              await future;
            },
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const SizedBox(height: 6),
                Text(widget.merchant
                  ? 'Review customer requests before reserving stock.'
                  : 'Shop owners must confirm each request. '
                    'No online payment is collected.',
                  style: const TextStyle(color: Palette.muted)),
                const SizedBox(height: 15),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final status in const ['all', 'pending', 'confirmed', 'fulfilled'])
                    ChoiceChip(
                      label: Text(status == 'all' ? 'All' :
                        status == 'pending' ? 'Pending' :
                        status == 'confirmed' ? 'Ready' : 'Picked up'),
                      selected: filter == status,
                      onSelected: (_) => setState(() => filter = status),
                    ),
                ]),
                const SizedBox(height: 15),
                if (orders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: EmptyState(
                      title: 'No reservations here',
                      message: 'Requests from published products will appear here.',
                      icon: Icons.event_available_outlined,
                    ),
                  ),
                for (final order in orders) _orderCard(order),
              ],
            ),
          );
        },
      ),
    )),
  );

  Widget _orderCard(Map<String, dynamic> r) {
    final status = r['status']?.toString() ?? '';
    final quantity = asCount(r['quantity']);
    final total = asMoney(r['quoted_price']) * quantity;
    final options = widget.merchant
      ? reservationMerchantActions(status)
      : reservationCanCancel(status) ? const ['cancel'] : <String>[];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(r['product_name']?.toString() ?? 'Product',
                style: const TextStyle(fontSize: 17,
                  fontWeight: FontWeight.w900, color: Palette.ink))),
              const SizedBox(width: 10),
              Text(formatMoney(total), style: const TextStyle(
                fontWeight: FontWeight.w900, color: Palette.green)),
            ]),
            const SizedBox(height: 8),
            Text(widget.merchant
              ? 'Quantity $quantity · Request ${r['id'].toString().substring(0, 8)}'
              : '${r['shop_name']} · Quantity $quantity',
              style: const TextStyle(color: Palette.muted)),
            const SizedBox(height: 12),
            Chip(
              avatar: Icon(
                status == 'confirmed' || status == 'fulfilled'
                  ? Icons.check_circle_outline : Icons.schedule_outlined,
                size: 17, color: Palette.green),
              label: Text(reservationStatusLabel(status)),
            ),
            if (options.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final action in options)
                  OutlinedButton(
                    onPressed: workingId == null ? () => act(r, action) : null,
                    child: Text(action == 'confirm' ? 'Confirm' :
                      action == 'reject' ? 'Decline' :
                      action == 'fulfill' ? 'Complete cash pickup' : 'Cancel'),
                  ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}
