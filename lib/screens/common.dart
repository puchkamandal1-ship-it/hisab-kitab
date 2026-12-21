import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../format.dart';
import '../models/shop.dart';
import '../storage/shop_store.dart';
import '../theme.dart';

/// Number wala text field (rupaye / matra ke liye).
InputDecoration fieldDeco(String label, {String? hint, String? prefix}) {
  return InputDecoration(labelText: label, hintText: hint, prefixText: prefix);
}

Future<void> openLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // kuch na ho to bhi app band nahi hona chahiye
  }
}

Future<void> copyText(BuildContext context, String text, String msg) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

/// UPI QR card — grahak isko scan karke paisa dega.
/// QR phone me hi banta hai (bina internet). amount 0 ho to grahak
/// khud rakam bhar sakta hai (dukaan wala aam QR).
Widget upiQrCard({
  required String upiId,
  required String shopName,
  required double amount,
  double size = 190,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: kLine),
    ),
    child: Column(
      children: [
        Text(
          amount > 0
              ? '📲 Grahak ko scan karne ko do • ${money(amount)}'
              : '📲 Grahak ko scan karne ko do',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: kInk,
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: QrImageView(
            data: upiLink(upiId, shopName, amount),
            version: QrVersions.auto,
            size: size,
            backgroundColor: Colors.white,
            padding: const EdgeInsets.all(8),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          upiId.trim(),
          style: const TextStyle(color: kMuted, fontSize: 12.5),
        ),
        const SizedBox(height: 2),
        Text(
          amount > 0
              ? 'Scan karte hi ${money(amount)} bharne ko aayega'
              : 'Scan karke grahak khud rakaam bhar dega',
          style: const TextStyle(color: kMuted, fontSize: 12),
        ),
      ],
    ),
  );
}

/// Khaali screen par dikhne wala bada saaf sandesh.
Widget emptyState({
  required IconData icon,
  required String title,
  String? sub,
}) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: kMuted.withValues(alpha: 0.55)),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: displayStyle(size: 20),
          ),
          if (sub != null) ...[
            const SizedBox(height: 6),
            Text(
              sub,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kMuted,
                fontSize: 13.5,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Safed mota card.
Widget paperCard({required Widget child, EdgeInsets? padding}) {
  return Container(
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: kPaper,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: kLine),
    ),
    child: child,
  );
}

/// Chhota aankda card (Dashboard / Report me).
Widget statCard({
  required String label,
  required String value,
  String? sub,
  Color? valueColor,
  IconData? icon,
}) {
  return paperCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: kBrand),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: eyebrowStyle.copyWith(fontSize: 9.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(value, style: displayStyle(size: 21, color: valueColor ?? kInk)),
        if (sub != null) ...[
          const SizedBox(height: 3),
          Text(sub, style: const TextStyle(color: kMuted, fontSize: 12)),
        ],
      ],
    ),
  );
}

/// Bill list wali ek line. Tap par poora bill dikhata hai.
class BillTile extends StatelessWidget {
  final Bill bill;
  final ShopStore store;

  const BillTile({super.key, required this.bill, required this.store});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kPaper,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => showBillDetail(context, bill, store),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kLine),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kBrand.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    '#${bill.billNo}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: kBrandDark,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.customerName.trim().isEmpty
                          ? '${bill.items.length} item${bill.items.length == 1 ? '' : 's'}'
                          : bill.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: kInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDateShort(bill.date)} • ${bill.mode.labelHi}',
                      style: const TextStyle(color: kMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(bill.total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: kInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (bill.isDue)
                    Text(
                      'Udhari ${money(bill.due)}',
                      style: const TextStyle(
                        color: kRed,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  else
                    const Text(
                      'Paid ✅',
                      style: TextStyle(
                        color: kGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bill ka poora scene — WhatsApp bhejna, copy karna, delete karna.
void showBillDetail(BuildContext context, Bill bill, ShopStore store) {
  final text = billText(bill, store.shopName);
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: kCream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Bill #${bill.billNo}', style: displayStyle(size: 22)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kPaper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kLine),
                ),
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: kInk,
                  ),
                ),
              ),
              if (bill.cashReturn > 0) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Grahak ko wapas dena hai: ${money(bill.cashReturn)}',
                    style: const TextStyle(
                      color: kGreen,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
              if (bill.due > 0 && store.upiId.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                upiQrCard(
                  upiId: store.upiId,
                  shopName: store.shopName,
                  amount: bill.due,
                ),
                const SizedBox(height: 9),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => openLink(
                      upiLink(store.upiId, store.shopName, bill.due),
                    ),
                    icon: const Icon(Icons.phone_android, size: 18),
                    label: Text('Ye phone UPI app khole • ${money(bill.due)}'),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        openLink(whatsappLink(bill.customerPhone, text));
                      },
                      icon: const Icon(Icons.chat, size: 18),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          copyText(sheetCtx, text, 'Bill copy ho gaya 📋'),
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: sheetCtx,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Bill delete karein?'),
                      content: Text(
                        'Bill #${bill.billNo} delete ho jayega aur saaman stock me wapas jud jayega.',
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
                    // store.notifyListeners() se saari screenen apne-aap refresh hongi
                    await store.deleteBill(bill.id);
                    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                  }
                },
                icon: const Icon(Icons.delete_outline, color: kRed),
                label: const Text(
                  'Bill delete karo',
                  style: TextStyle(color: kRed),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
