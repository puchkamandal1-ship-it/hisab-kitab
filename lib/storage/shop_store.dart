import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/shop.dart';

/// Saara data phone me hi save hota hai (bina login, bina internet).
/// Ek hi jagah (key: hisab_kitab_v1) me pura JSON save hota hai.
class ShopStore extends ChangeNotifier {
  static const _key = 'hisab_kitab_v1';

  String shopName = 'Meri Dukaan';
  String upiId = '';
  int nextBillNo = 1;

  List<Product> products = [];
  List<Customer> customers = [];
  List<Bill> bills = [];
  List<PaymentRecord> payments = [];

  bool loaded = false;
  bool _seeded = false;

  // ------------------------------------------------------------ load/save
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final m = decoded;
          shopName = '${m['shopName'] ?? 'Meri Dukaan'}';
          if (shopName.trim().isEmpty) shopName = 'Meri Dukaan';
          upiId = '${m['upiId'] ?? ''}';
          nextBillNo = ((m['nextBillNo'] as num?)?.toInt() ?? 1);
          _seeded = m['seeded'] == true;
          products = _list(m['products'], Product.fromJson);
          customers = _list(m['customers'], Customer.fromJson);
          bills = _list(m['bills'], Bill.fromJson);
          payments = _list(m['payments'], PaymentRecord.fromJson);
        }
      }
    } catch (_) {
      // purana/galat data ho to khaali shuru karo (app rukna nahi chahiye)
    }
    if (!_seeded && products.isEmpty && bills.isEmpty) {
      _seedDemoProducts();
      _seeded = true;
      await save();
    }
    loaded = true;
    notifyListeners();
  }

  List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) from) {
    final out = <T>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) out.add(from(item.cast<String, dynamic>()));
      }
    }
    return out;
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'shopName': shopName,
        'upiId': upiId,
        'nextBillNo': nextBillNo,
        'seeded': _seeded,
        'products': products.map((p) => p.toJson()).toList(),
        'customers': customers.map((c) => c.toJson()).toList(),
        'bills': bills.map((b) => b.toJson()).toList(),
        'payments': payments.map((p) => p.toJson()).toList(),
      };
      await prefs.setString(_key, jsonEncode(data));
    } catch (_) {}
    notifyListeners();
  }

  /// Pehli baar app khule to kuch namuna saaman (demo) — inhe delete/modify
  /// aaram se kar sakte ho. Bilkul khaali app dekhne se behtar hai.
  void _seedDemoProducts() {
    void add(
      String name,
      double buy,
      double sell,
      double qty,
      String unit,
      double low,
    ) {
      products.add(
        Product(
          id: newId(),
          name: name,
          buyPrice: buy,
          sellPrice: sell,
          qty: qty,
          unit: unit,
          lowAt: low,
        ),
      );
    }

    add('Aata 5kg', 210, 240, 20, 'Packet', 5);
    add('Cheeni 1kg', 38, 45, 50, 'Kg', 10);
    add('Tel 1 Litre', 125, 145, 30, 'Litre', 8);
    add('Namak 1kg', 18, 25, 60, 'Packet', 15);
    add('Sabun', 22, 30, 40, 'Piece', 10);
  }

  // ------------------------------------------------------------ settings
  Future<void> updateSettings({
    required String name,
    required String upi,
  }) async {
    shopName = name.trim().isEmpty ? 'Meri Dukaan' : name.trim();
    upiId = upi.trim();
    await save();
  }

  // ------------------------------------------------------------ products
  Future<void> addProduct(Product p) async {
    products = [p, ...products];
    await save();
  }

  Future<void> updateProduct(Product p) async {
    products = [
      for (final x in products)
        if (x.id == p.id) p else x,
    ];
    await save();
  }

  Future<void> deleteProduct(String id) async {
    products = products.where((p) => p.id != id).toList();
    await save();
  }

  Future<void> adjustStock(String id, double delta) async {
    products = [
      for (final p in products)
        if (p.id == id)
          p.copyWith(qty: (p.qty + delta) < 0 ? 0 : p.qty + delta)
        else
          p,
    ];
    await save();
  }

  // ------------------------------------------------------------ customers
  Customer? customerById(String? id) {
    if (id == null) return null;
    for (final c in customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  Customer? customerByPhone(String phone) {
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) return null;
    for (final c in customers) {
      final cp = c.phone.replaceAll(RegExp(r'[^0-9]'), '');
      if (cp.isNotEmpty &&
          (cp == clean || cp.endsWith(clean) || clean.endsWith(cp))) {
        return c;
      }
    }
    return null;
  }

  /// Naam+phone se grahak dhoondo (phone match prioritiy), warna naya banao.
  Customer findOrCreateCustomer(String name, String phone) {
    final byPhone = customerByPhone(phone);
    if (byPhone != null) return byPhone;
    for (final c in customers) {
      if (c.name.trim().toLowerCase() == name.trim().toLowerCase()) return c;
    }
    final c = Customer(
      id: newId(),
      name: name.trim(),
      phone: phone.trim(),
      createdAt: DateTime.now(),
    );
    customers = [...customers, c];
    return c;
  }

  Future<void> addCustomer(String name, String phone) async {
    findOrCreateCustomer(name, phone);
    await save();
  }

  Future<void> deleteCustomer(String id) async {
    customers = customers.where((c) => c.id != id).toList();
    await save();
  }

  // ------------------------------------------------------------ bills
  /// Naya bill banao: stock ghatao, bill number do, udhari jodo.
  Future<Bill> createBill({
    required List<BillItem> items,
    required double discount,
    required double tendered,
    required PayMode mode,
    String customerName = '',
    String customerPhone = '',
  }) async {
    final gross = items.fold(0.0, (s, it) => s + it.lineTotal);
    final total = (gross - discount) < 0 ? 0.0 : gross - discount;
    final paid = paidFor(total: total, tendered: tendered, mode: mode);

    String? cid;
    var cName = customerName.trim();
    var cPhone = customerPhone.trim();
    if (total - paid > 0 || cName.isNotEmpty) {
      if (cName.isNotEmpty) {
        final cust = findOrCreateCustomer(cName, cPhone);
        cid = cust.id;
        cName = cust.name;
        if (cPhone.isEmpty) cPhone = cust.phone;
      }
    }

    final bill = Bill(
      id: newId(),
      billNo: nextBillNo,
      customerId: cid,
      customerName: cName,
      customerPhone: cPhone,
      items: items,
      discount: discount,
      tendered: mode == PayMode.udhari ? 0 : tendered,
      paid: paid,
      mode: mode,
      date: DateTime.now(),
    );
    nextBillNo++;
    bills = [bill, ...bills];
    products = applyBillToStock(products, items);
    await save();
    return bill;
  }

  /// Bill delete karo: stock wapas aayega, udhari bhi apne-aap ghat jayegi.
  Future<void> deleteBill(String billId) async {
    Bill? found;
    for (final b in bills) {
      if (b.id == billId) found = b;
    }
    if (found == null) return;
    products = restoreBillToStock(products, found.items);
    bills = bills.where((b) => b.id != billId).toList();
    await save();
  }

  // ------------------------------------------------------------ payments
  Future<void> addPayment({
    required String customerId,
    required double amount,
    required PayMode mode,
    String note = '',
  }) async {
    if (amount <= 0) return;
    payments = [
      PaymentRecord(
        id: newId(),
        customerId: customerId,
        amount: amount,
        mode: mode,
        note: note.trim(),
        date: DateTime.now(),
      ),
      ...payments,
    ];
    await save();
  }

  Future<void> deletePayment(String id) async {
    payments = payments.where((p) => p.id != id).toList();
    await save();
  }

  // ------------------------------------------------------------ helpers
  double dueOf(String customerId) => customerDue(customerId, bills, payments);
  double get totalUdhariAll => totalUdhari(customers, bills, payments);
  DailyReport todayReport() => reportForDate(DateTime.now(), bills, payments);
}
