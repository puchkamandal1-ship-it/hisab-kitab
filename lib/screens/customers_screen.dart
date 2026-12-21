import 'package:flutter/material.dart';

import '../format.dart';
import '../models/shop.dart';
import '../storage/shop_store.dart';
import '../theme.dart';
import 'common.dart';

class CustomersScreen extends StatefulWidget {
  final ShopStore store;
  const CustomersScreen({super.key, required this.store});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final q = _search.text.trim().toLowerCase();
        var customers = widget.store.customers;
        if (q.isNotEmpty) {
          customers = customers
              .where(
                (c) =>
                    c.name.toLowerCase().contains(q) ||
                    c.phone.replaceAll(' ', '').contains(q.replaceAll(' ', '')),
              )
              .toList();
        }
        // sabse zyada udhari wala sabse upar
        customers = [...customers]
          ..sort(
            (Customer a, Customer b) =>
                widget.store.dueOf(b.id).compareTo(widget.store.dueOf(a.id)),
          );
        final owing = widget.store.customers
            .where((c) => widget.store.dueOf(c.id) > 0)
            .length;

        return Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                Text('UDHARI', style: eyebrowStyle),
                const SizedBox(height: 4),
                Text('Udhari Khata', style: displayStyle(size: 28)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kBrandDark,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TOTAL LENA HAI',
                              style: TextStyle(
                                color: Color(0xFFBFE3D2),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              money(widget.store.totalUdhariAll),
                              style: displayStyle(
                                size: 28,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '$owing log\nbaki hai',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: Color(0xFFE8F3EE),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: fieldDeco(
                    'Grahak dhoondo',
                    hint: 'Naam ya phone…',
                  ).copyWith(prefixIcon: const Icon(Icons.search, size: 20)),
                ),
                const SizedBox(height: 14),
                if (customers.isEmpty)
                  emptyState(
                    icon: Icons.people_outline,
                    title: widget.store.customers.isEmpty
                        ? 'Abhi koi grahak nahi hai'
                        : 'Kuch nahi mila',
                    sub:
                        'Jab koi bill udhari par banege to grahak yahan apne-aap aa jayega.\n'
                        'Ya neeche dabakar haath se jod do.',
                  )
                else
                  ...customers.map((c) => _customerCard(c)),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: FilledButton.icon(
                onPressed: () => _addCustomerDialog(context),
                icon: const Icon(Icons.person_add),
                label: const Text(
                  'Naya Grahak Jodo',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _customerCard(Customer c) {
    final due = widget.store.dueOf(c.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: kPaper,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    CustomerDetailScreen(store: widget.store, customerId: c.id),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kLine),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: kBrand.withValues(alpha: 0.14),
                  child: Text(
                    initialsOf(c.name),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: kBrandDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: kInk,
                        ),
                      ),
                      if (c.phone.trim().isNotEmpty)
                        Text(
                          c.phone,
                          style: const TextStyle(color: kMuted, fontSize: 12.5),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (due > 0)
                      Text(
                        money(due),
                        style: const TextStyle(
                          color: kRed,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      )
                    else
                      const Text(
                        'Barabar ✅',
                        style: TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    if (due > 0)
                      const Text(
                        'lena hai',
                        style: TextStyle(color: kMuted, fontSize: 11.5),
                      ),
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: kMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addCustomerDialog(BuildContext context) async {
    final nameC = TextEditingController();
    final phoneC = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Naya grahak'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameC, decoration: fieldDeco('Naam *')),
            const SizedBox(height: 11),
            TextField(
              controller: phoneC,
              keyboardType: TextInputType.phone,
              decoration: fieldDeco('Phone number'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Band karo'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameC.text.trim().isEmpty) {
                ScaffoldMessenger.of(dCtx).showSnackBar(
                  const SnackBar(content: Text('Naam likhna zaroori hai')),
                );
                return;
              }
              await widget.store.addCustomer(nameC.text, phoneC.text);
              if (dCtx.mounted) Navigator.of(dCtx).pop();
            },
            child: const Text('Jodo'),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// Ek grahak ka poora hisaab
// =====================================================================
class CustomerDetailScreen extends StatelessWidget {
  final ShopStore store;
  final String customerId;

  const CustomerDetailScreen({
    super.key,
    required this.store,
    required this.customerId,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final cust = store.customerById(customerId);
        if (cust == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Grahak')),
            body: emptyState(icon: Icons.person_off, title: 'Grahak nahi mila'),
          );
        }
        final due = store.dueOf(cust.id);
        final bills = billsNewestFirst(
          store.bills.where((b) => b.customerId == cust.id).toList(),
        );
        final pays =
            store.payments.where((p) => p.customerId == cust.id).toList()
              ..sort((a, b) => b.date.compareTo(a.date));

        return Scaffold(
          appBar: AppBar(title: Text(cust.name)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            children: [
              paperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: kBrand.withValues(alpha: 0.14),
                          child: Text(
                            initialsOf(cust.name),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: kBrandDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cust.name,
                                style: displayStyle(size: 21),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (cust.phone.trim().isNotEmpty)
                                Text(
                                  cust.phone,
                                  style: const TextStyle(color: kMuted),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (due > 0)
                      Text(
                        '${cust.name} ko ${money(due)} dena baki hai',
                        style: const TextStyle(
                          color: kRed,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      )
                    else
                      const Text(
                        'Hisab barabar hai ✅',
                        style: TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    if (due > 0 && store.upiId.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      upiQrCard(
                        upiId: store.upiId,
                        shopName: store.shopName,
                        amount: due,
                        size: 170,
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                _addPaymentDialog(context, cust, due),
                            icon: const Icon(Icons.payments_outlined, size: 18),
                            label: const Text('Paisa Liya'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: due <= 0
                                ? null
                                : () => openLink(
                                    whatsappLink(
                                      cust.phone,
                                      udhariReminderText(
                                        cust.name,
                                        due,
                                        store.shopName,
                                      ),
                                    ),
                                  ),
                            icon: const Icon(Icons.chat, size: 18),
                            label: const Text('Yaad Dilao'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Udhari wale Bill', style: displayStyle(size: 19)),
              const SizedBox(height: 9),
              if (bills.isEmpty)
                const Text(
                  'Is grahak ka koi bill nahi hai.',
                  style: TextStyle(color: kMuted),
                )
              else
                ...bills.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: BillTile(bill: b, store: store),
                  ),
                ),

              const SizedBox(height: 20),
              Text('Paisa Mila (Payments)', style: displayStyle(size: 19)),
              const SizedBox(height: 9),
              if (pays.isEmpty)
                const Text(
                  'Abhi is grahak se koi paisa udhari me nahi mila.',
                  style: TextStyle(color: kMuted),
                )
              else
                ...pays.map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: paperCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.arrow_downward,
                            color: kGreen,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  money(p.amount),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: kInk,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  '${formatDateShort(p.date)} • ${p.mode.labelHi}'
                                  '${p.note.trim().isEmpty ? '' : ' • ${p.note}'}',
                                  style: const TextStyle(
                                    color: kMuted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: () => store.deletePayment(p.id),
                            icon: const Icon(Icons.delete_outline, color: kRed),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: due > 0
                    ? null
                    : () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            title: const Text('Grahak delete karein?'),
                            content: Text(
                              '"${cust.name}" ko list se hata dein? '
                              'Purane billon par naam phir bhi rahega.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(dCtx).pop(false),
                                child: const Text('Nahi'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(dCtx).pop(true),
                                child: const Text('Haan, delete'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await store.deleteCustomer(cust.id);
                          if (context.mounted) Navigator.of(context).pop();
                        }
                      },
                icon: const Icon(Icons.delete_outline, color: kRed),
                label: Text(
                  due > 0
                      ? 'Baki udhari hai — delete nahi hoga'
                      : 'Grahak delete karo',
                  style: const TextStyle(color: kRed),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addPaymentDialog(
    BuildContext context,
    Customer cust,
    double due,
  ) async {
    final amtC = TextEditingController();
    final noteC = TextEditingController();
    var mode = PayMode.cash;
    await showDialog<void>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Paisa liya'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${cust.name} ka baki: ${money(due)}',
                style: const TextStyle(
                  color: kRed,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amtC,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: fieldDeco('Kitne diye? ₹ *'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [PayMode.cash, PayMode.upi].map((m) {
                  return ChoiceChip(
                    label: Text(m.labelHi),
                    selected: mode == m,
                    onSelected: (_) => setD(() => mode = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteC,
                decoration: fieldDeco(
                  'Note (chahe to)',
                  hint: 'Jaise: aadha paisa diya',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(),
              child: const Text('Band karo'),
            ),
            FilledButton(
              onPressed: () async {
                final amt = parseMoney(amtC.text);
                if (amt <= 0) {
                  ScaffoldMessenger.of(dCtx).showSnackBar(
                    const SnackBar(content: Text('Sahi rakam likho')),
                  );
                  return;
                }
                await store.addPayment(
                  customerId: cust.id,
                  amount: amt,
                  mode: mode,
                  note: noteC.text,
                );
                if (dCtx.mounted) Navigator.of(dCtx).pop();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${money(amt)} mil gaya ✅')),
                  );
                }
              },
              child: const Text('Mil gaya'),
            ),
          ],
        ),
      ),
    );
  }
}
