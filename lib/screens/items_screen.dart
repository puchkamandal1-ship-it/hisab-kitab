import 'package:flutter/material.dart';

import '../format.dart';
import '../models/shop.dart';
import '../storage/shop_store.dart';
import '../theme.dart';
import 'common.dart';

const List<String> kUnits = ['Piece', 'Packet', 'Kg', 'Litre', 'Dozen'];

class ItemsScreen extends StatefulWidget {
  final ShopStore store;
  const ItemsScreen({super.key, required this.store});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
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
        final items = searchProducts(widget.store.products, _search.text);
        final low = lowStockItems(widget.store.products);

        return Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                Text('STOCK', style: eyebrowStyle),
                const SizedBox(height: 4),
                Text('Saaman / Stock', style: displayStyle(size: 28)),
                const SizedBox(height: 4),
                Text(
                  'Kul stock keemat: ${money(totalStockValue(widget.store.products))}'
                  '${low.isEmpty ? '' : ' • ${low.length} item kam hai ⚠️'}',
                  style: const TextStyle(color: kMuted, fontSize: 13),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: fieldDeco(
                    'Saaman dhoondo',
                    hint: 'Naam likho…',
                  ).copyWith(prefixIcon: const Icon(Icons.search, size: 20)),
                ),
                const SizedBox(height: 14),
                if (items.isEmpty)
                  emptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Koi saaman nahi hai',
                    sub: 'Neeche "+" dabakar pehla saaman jodo.\nNaam, kharid daam aur bechne ka daam likho.',
                  )
                else
                  ...items.map((p) => _itemCard(p)),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: FilledButton.icon(
                onPressed: () => showProductForm(context, widget.store),
                icon: const Icon(Icons.add),
                label: const Text(
                  'Naya Saaman Jodo',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _itemCard(Product p) {
    final low = p.isLow;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: kPaper,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => showProductForm(context, widget.store, existing: p),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: low ? kRed.withValues(alpha: 0.5) : kLine,
                width: low ? 1.3 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: kInk,
                        ),
                      ),
                    ),
                    if (low)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: kRed.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          p.isOut ? 'Khatam!' : 'Kam hai!',
                          style: const TextStyle(
                            color: kRed,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Kharid ${money(p.buyPrice)} • Bechna ${money(p.sellPrice)} • '
                  'Profit ${money(p.profitPerUnit)}/${p.unit}',
                  style: TextStyle(
                    color: p.profitPerUnit < 0 ? kRed : kMuted,
                    fontSize: 12.5,
                    fontWeight: p.profitPerUnit < 0
                        ? FontWeight.w700
                        : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Text(
                      'Stock: ',
                      style: const TextStyle(color: kMuted, fontSize: 13),
                    ),
                    Text(
                      '${qtyText(p.qty)} ${p.unit}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: low ? kRed : kBrandDark,
                      ),
                    ),
                    const Spacer(),
                    IconButton.outlined(
                      tooltip: '1 kam karo',
                      onPressed: p.qty <= 0
                          ? null
                          : () => widget.store.adjustStock(p.id, -1),
                      icon: const Icon(Icons.remove, size: 19),
                    ),
                    const SizedBox(width: 7),
                    IconButton.outlined(
                      tooltip: '1 badhao',
                      onPressed: () => widget.store.adjustStock(p.id, 1),
                      icon: const Icon(Icons.add, size: 19),
                    ),
                    const SizedBox(width: 7),
                    IconButton.outlined(
                      tooltip: 'Badlo / Delete',
                      onPressed: () =>
                          showProductForm(context, widget.store, existing: p),
                      icon: const Icon(Icons.edit_outlined, size: 19),
                      color: kBrandDark,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Naya item jodne / purana badalne wala form. Billing screen se bhi khulta hai.
Future<void> showProductForm(
  BuildContext context,
  ShopStore store, {
  Product? existing,
}) async {
  final isEdit = existing != null;
  final nameC = TextEditingController(text: existing?.name ?? '');
  final buyC = TextEditingController(
    text: existing == null ? '' : '${existing.buyPrice}',
  );
  final sellC = TextEditingController(
    text: existing == null ? '' : '${existing.sellPrice}',
  );
  final qtyC = TextEditingController(
    text: existing == null ? '' : '${qtyText(existing.qty)}',
  );
  final lowC = TextEditingController(
    text: existing == null ? '5' : '${qtyText(existing.lowAt)}',
  );
  var unit = existing?.unit ?? 'Piece';
  if (!kUnits.contains(unit)) unit = 'Piece';

  await showDialog<void>(
    context: context,
    builder: (dCtx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          final buy = parseMoney(buyC.text);
          final sell = parseMoney(sellC.text);
          final profit = sell - buy;
          return AlertDialog(
            title: Text(isEdit ? 'Saaman badlo' : 'Naya saaman jodo'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameC,
                    decoration: fieldDeco(
                      'Saaman ka naam *',
                      hint: 'Jaise: Aata 5kg',
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: buyC,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setDialogState(() {}),
                          decoration: fieldDeco('Kharid daam ₹'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: sellC,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setDialogState(() {}),
                          decoration: fieldDeco('Bechne ka daam ₹'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    buy > 0 || sell > 0 ? 'Ek par profit: ${money(profit)}' : 'Kharid aur bechne ka daam likho to profit apne-aap dikhega.',
                    style: TextStyle(
                      color: profit < 0 ? kRed : kGreen,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyC,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: fieldDeco('Abhi kitna stock hai?'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InputDecorator(
                          decoration: fieldDeco('Ikai (unit)'),
                          child: DropdownButton<String>(
                            value: unit,
                            isExpanded: true,
                            underline: const SizedBox.shrink(),
                            items: kUnits
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setDialogState(() => unit = v);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  TextField(
                    controller: lowC,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: fieldDeco('Itna bache to alert do', hint: '5'),
                  ),
                  if (isEdit) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Stock theek karna ho to yahan upar wala stock number badal do.',
                      style: TextStyle(color: kMuted, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              if (isEdit)
                TextButton.icon(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: dCtx,
                      builder: (c2) => AlertDialog(
                        title: const Text('Saaman delete karein?'),
                        content: Text('"${existing.name}" delete ho jayega.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(c2).pop(false),
                            child: const Text('Nahi'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.of(c2).pop(true),
                            child: const Text('Haan, delete'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await store.deleteProduct(existing.id);
                      if (dCtx.mounted) Navigator.of(dCtx).pop();
                    }
                  },
                  icon: const Icon(Icons.delete_outline, color: kRed),
                  label: const Text('Delete', style: TextStyle(color: kRed)),
                ),
              TextButton(
                onPressed: () => Navigator.of(dCtx).pop(),
                child: const Text('Band karo'),
              ),
              FilledButton(
                onPressed: () async {
                  final name = nameC.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(dCtx).showSnackBar(
                      const SnackBar(
                        content: Text('Saaman ka naam likhna zaroori hai'),
                      ),
                    );
                    return;
                  }
                  final p = Product(
                    id: existing?.id ?? newId(),
                    name: name,
                    buyPrice: parseMoney(buyC.text),
                    sellPrice: parseMoney(sellC.text),
                    qty: parseQty(qtyC.text),
                    unit: unit,
                    lowAt: parseQty(lowC.text),
                  );
                  if (isEdit) {
                    await store.updateProduct(p);
                  } else {
                    await store.addProduct(p);
                  }
                  if (dCtx.mounted) Navigator.of(dCtx).pop();
                },
                child: Text(isEdit ? 'Save karo' : 'Jodo'),
              ),
            ],
          );
        },
      );
    },
  );
}
