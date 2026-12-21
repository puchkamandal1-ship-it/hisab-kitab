import 'package:flutter/material.dart';

import '../format.dart';
import '../models/shop.dart';
import '../storage/shop_store.dart';
import '../theme.dart';
import 'common.dart';
import 'items_screen.dart';

class BillingScreen extends StatefulWidget {
  final ShopStore store;
  const BillingScreen({super.key, required this.store});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final Map<String, double> _cart = {}; // productId -> qty
  final _search = TextEditingController();
  final _custName = TextEditingController();
  final _custPhone = TextEditingController();
  final _discount = TextEditingController();
  final _tendered = TextEditingController();
  PayMode _mode = PayMode.cash;

  ShopStore get store => widget.store;

  @override
  void dispose() {
    _search.dispose();
    _custName.dispose();
    _custPhone.dispose();
    _discount.dispose();
    _tendered.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final visible = searchProducts(store.products, _search.text);
        var gross = 0.0;
        var hasStockProblem = false;
        _cart.forEach((pid, q) {
          for (final p in store.products) {
            if (p.id == pid) {
              gross += q * p.sellPrice;
              if (q > p.qty) hasStockProblem = true;
            }
          }
        });
        final discount = parseMoney(_discount.text);
        final total = gross - discount < 0 ? 0.0 : gross - discount;
        final tenderedText = _tendered.text.trim();
        final effectiveTendered = _mode == PayMode.udhari
            ? 0.0
            : (tenderedText.isEmpty ? total : parseMoney(tenderedText));
        final paid = paidFor(
          total: total,
          tendered: effectiveTendered,
          mode: _mode,
        );
        final due = total - paid;
        final returnAmount = _mode == PayMode.udhari
            ? 0.0
            : (effectiveTendered > total ? effectiveTendered - total : 0.0);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Text('NAYA BILL', style: eyebrowStyle),
            const SizedBox(height: 4),
            Text('Bill Banao', style: displayStyle(size: 28)),
            const SizedBox(height: 4),
            const Text(
              'Saaman chuno, matra (+ −) se badhao. Total apne-aap banegi.',
              style: TextStyle(color: kMuted, fontSize: 13),
            ),
            const SizedBox(height: 14),

            // Search + naya item
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: fieldDeco(
                      'Saaman dhoondo',
                      hint: 'Jaise: aata, cheeni…',
                    ).copyWith(prefixIcon: const Icon(Icons.search, size: 20)),
                  ),
                ),
                const SizedBox(width: 9),
                IconButton.filledTonal(
                  tooltip: 'Naya item jodo',
                  onPressed: () => showProductForm(context, store),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (visible.isEmpty)
              paperCard(
                child: const Text(
                  'Koi saaman nahi mila. "+" dabakar pehla item jodo.',
                  style: TextStyle(color: kMuted),
                ),
              )
            else
              ...visible.map((p) => _productRow(p)),

            const SizedBox(height: 18),
            Text(
              'Grahak (naama chahe to likho)',
              style: displayStyle(size: 18),
            ),
            const SizedBox(height: 9),
            TextField(
              controller: _custName,
              onChanged: (_) => setState(() {}),
              decoration: fieldDeco(
                'Grahak ka naam',
                hint: 'Udhari ho to naam zaroor likho',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _custPhone,
              keyboardType: TextInputType.phone,
              decoration: fieldDeco(
                'Phone number',
                hint: 'WhatsApp bill bhejne ke liye',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _discount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: fieldDeco('Discount ₹', hint: '0'),
            ),

            const SizedBox(height: 16),
            Text('Paisa kaise mila?', style: displayStyle(size: 18)),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              children: PayMode.values.map((m) {
                return ChoiceChip(
                  label: Text(m.labelHi),
                  selected: _mode == m,
                  onSelected: (_) => setState(() => _mode = m),
                );
              }).toList(),
            ),
            const SizedBox(height: 11),

            if (_mode != PayMode.udhari)
              TextField(
                controller: _tendered,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: fieldDeco(
                  'Grahak ne kitne diye? ₹',
                  hint: 'Khali chhodo to poora-paid maanega',
                ),
              ),

            const SizedBox(height: 16),
            paperCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _totalLine('Saaman ka total', moneyDec(gross)),
                  if (discount > 0)
                    _totalLine('Discount', '− ${moneyDec(discount)}'),
                  const Divider(height: 18),
                  Row(
                    children: [
                      const Text(
                        'Dena hai',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: kInk,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        moneyDec(total),
                        style: displayStyle(size: 24, color: kBrandDark),
                      ),
                    ],
                  ),
                  if (returnAmount > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: kGreen.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '🎉 Grahak ko wapas dena hai: ${money(returnAmount)}',
                        style: const TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                  if (due > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: kRed.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Udhari hoga: ${money(due)} baki rahega',
                        style: const TextStyle(
                          color: kRed,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                  if (hasStockProblem) ...[
                    const SizedBox(height: 10),
                    const Text(
                      '⚠️ Kuch saaman stock se zyada daal diya hai. Matra kam karo.',
                      style: TextStyle(
                        color: kRed,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () =>
                    _makeBill(gross, discount, total, effectiveTendered),
                icon: const Icon(Icons.receipt_long),
                label: Text(
                  'Bill Banao • ${money(total)}',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),

            const SizedBox(height: 24),
            Text('Pichhle Bill', style: displayStyle(size: 20)),
            const SizedBox(height: 9),
            if (store.bills.isEmpty)
              const Text(
                'Abhi koi bill nahi bana hai.',
                style: TextStyle(color: kMuted),
              )
            else
              ...billsNewestFirst(store.bills)
                  .take(20)
                  .map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: BillTile(bill: b, store: store),
                    ),
                  ),
          ],
        );
      },
    );
  }

  Widget _totalLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: kMuted, fontSize: 13.5)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, color: kInk),
          ),
        ],
      ),
    );
  }

  Widget _productRow(Product p) {
    final q = _cart[p.id] ?? 0;
    final inCart = q > 0;
    final over = q > p.qty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: inCart ? kBrand.withValues(alpha: 0.07) : kPaper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: inCart ? kBrand : kLine,
            width: inCart ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: kInk,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${money(p.sellPrice)} / ${p.unit} • Stock: ${qtyText(p.qty)} ${p.unit}',
                    style: TextStyle(
                      color: over ? kRed : (p.isLow ? kRed : kMuted),
                      fontSize: 12.5,
                      fontWeight: p.isLow || over
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            // matra stepper: -  qty  +
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: q <= 0
                      ? null
                      : () => setState(() {
                          final nq = q - 1;
                          if (nq <= 0) {
                            _cart.remove(p.id);
                          } else {
                            _cart[p.id] = nq;
                          }
                        }),
                  icon: const Icon(Icons.remove_circle_outline),
                  color: kBrandDark,
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    qtyText(q),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: kInk,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _cart[p.id] = q + 1),
                  icon: const Icon(Icons.add_circle),
                  color: kBrand,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _makeBill(
    double gross,
    double discount,
    double total,
    double tendered,
  ) async {
    if (_cart.isEmpty) {
      _toast('Pehle kam se kam ek saaman chuno (+ dabao)');
      return;
    }
    if (discount > gross) {
      _toast('Discount total se zyada nahi ho sakta');
      return;
    }
    // stock check
    for (final e in _cart.entries) {
      for (final p in store.products) {
        if (p.id == e.key && e.value > p.qty) {
          _toast('${p.name} stock me sirf ${qtyText(p.qty)} hai');
          return;
        }
      }
    }
    final paid = paidFor(total: total, tendered: tendered, mode: _mode);
    final due = total - paid;
    if (due > 0 && _custName.text.trim().isEmpty) {
      _toast('Udhari ke liye grahak ka naam likhna zaroori hai');
      return;
    }

    final items = <BillItem>[];
    _cart.forEach((pid, q) {
      for (final p in store.products) {
        if (p.id == pid && q > 0) {
          items.add(
            BillItem(
              productId: p.id,
              name: p.name,
              qty: q,
              sellPrice: p.sellPrice,
              buyPrice: p.buyPrice,
            ),
          );
        }
      }
    });

    final bill = await store.createBill(
      items: items,
      discount: discount,
      tendered: tendered,
      mode: _mode,
      customerName: _custName.text,
      customerPhone: _custPhone.text,
    );

    // form saaf karo
    setState(() {
      _cart.clear();
      _custName.clear();
      _custPhone.clear();
      _discount.clear();
      _tendered.clear();
      _mode = PayMode.cash;
      _search.clear();
    });

    if (!mounted) return;
    final text = billText(bill, store.shopName);
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text('Bill #${bill.billNo} ban gaya ✅'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total dena hai: ${money(bill.total)}'),
            if (bill.cashReturn > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Grahak ko wapas dena hai: ${money(bill.cashReturn)}',
                  style: const TextStyle(
                    color: kGreen,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            if (bill.due > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Udhari baki: ${money(bill.due)} — ${bill.customerName}',
                  style: const TextStyle(
                    color: kRed,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            if (bill.due == 0 && bill.cashReturn == 0)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Paisa poora mil gaya ✅'),
              ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => openLink(whatsappLink(bill.customerPhone, text)),
            icon: const Icon(Icons.chat),
            label: const Text('WhatsApp'),
          ),
          TextButton.icon(
            onPressed: () => copyText(dCtx, text, 'Bill copy ho gaya 📋'),
            icon: const Icon(Icons.copy),
            label: const Text('Copy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
