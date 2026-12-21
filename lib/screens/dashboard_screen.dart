import 'package:flutter/material.dart';

import '../format.dart';
import '../models/shop.dart';
import '../storage/shop_store.dart';
import '../theme.dart';
import 'common.dart';

class DashboardScreen extends StatelessWidget {
  final ShopStore store;
  final VoidCallback onNewBill;
  final VoidCallback onGoStock;
  final VoidCallback onGoUdhari;

  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNewBill,
    required this.onGoStock,
    required this.onGoUdhari,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final today = store.todayReport();
        final low = lowStockItems(store.products);
        final recent = billsNewestFirst(store.bills).take(5).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            Text('NAMASTE 🙏', style: eyebrowStyle),
            const SizedBox(height: 4),
            Text(
              store.shopName,
              style: displayStyle(size: 28),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              formatDate(DateTime.now()),
              style: const TextStyle(color: kMuted, fontSize: 13),
            ),
            const SizedBox(height: 16),

            // Aaj ka bada card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: kBrandDark,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AAJ KI SALE',
                    style: TextStyle(
                      color: Color(0xFFBFE3D2),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    money(today.sales),
                    style: displayStyle(size: 36, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Aaj ${today.billCount} bill bane • Profit ${money(today.profit)}',
                    style: const TextStyle(
                      color: Color(0xFFE8F3EE),
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onGoUdhari,
                    child: statCard(
                      label: 'Udhari lena hai',
                      value: money(store.totalUdhariAll),
                      sub: 'Grahakon se baki',
                      valueColor: store.totalUdhariAll > 0 ? kRed : kGreen,
                      icon: Icons.people,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onGoStock,
                    child: statCard(
                      label: 'Stock ki keemat',
                      value: money(totalStockValue(store.products)),
                      sub: '${store.products.length} item dukaan me',
                      icon: Icons.inventory_2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onNewBill,
                icon: const Icon(Icons.receipt_long, size: 20),
                label: const Text(
                  'Naya Bill Banao',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onGoStock,
                icon: const Icon(Icons.add_box_outlined, size: 19),
                label: const Text('Saaman / Stock dekho'),
              ),
            ),

            if (low.isNotEmpty) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(Icons.warning_amber, color: kAccent, size: 19),
                  const SizedBox(width: 7),
                  Text('Stock kam ho raha hai', style: displayStyle(size: 18)),
                ],
              ),
              const SizedBox(height: 9),
              ...low
                  .take(4)
                  .map(
                    (p) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: paperCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                p.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: kInk,
                                ),
                              ),
                            ),
                            Text(
                              '${qtyText(p.qty)} ${p.unit} bacha hai',
                              style: const TextStyle(
                                color: kRed,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],

            const SizedBox(height: 20),
            Row(
              children: [
                Text('Aakhri Bill', style: displayStyle(size: 18)),
                const Spacer(),
                if (recent.isNotEmpty)
                  TextButton(
                    onPressed: onNewBill,
                    child: const Text('Naya bill +'),
                  ),
              ],
            ),
            const SizedBox(height: 9),
            if (recent.isEmpty)
              paperCard(
                child: const Text(
                  'Abhi tak ek bhi bill nahi bana.\n"Bill" tab me jaakar pehla bill banao!',
                  style: TextStyle(color: kMuted, height: 1.4),
                ),
              )
            else
              ...recent.map(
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
}
