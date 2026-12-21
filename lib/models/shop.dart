import 'dart:math' as math;

/// ===================================================================
/// Hisab Kitab — core hisaab logic (sirf Dart, Flutter nahi).
/// Isi liye ye file `dart tool/check.dart` se test ho sakti hai.
/// ===================================================================

String newId() =>
    DateTime.now().microsecondsSinceEpoch.toString() +
    math.Random().nextInt(100000).toString();

double _d(dynamic v) =>
    (v is num) ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
int _i(dynamic v) => (v is num) ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

// ------------------------------------------------------------------
// ITEM / STOCK
// ------------------------------------------------------------------

/// Dukaan ka ek saaman. qty = abhi godam/dukaan me kitna pada hai.
class Product {
  final String id;
  final String name;
  final double buyPrice; // kharid daam (jis rate pe dukaan-daar kharidta hai)
  final double sellPrice; // bechne ka daam
  final double qty; // abhi stock me kitna hai
  final String unit; // Piece, Packet, Kg, Litre, Dozen
  final double lowAt; // isse kam hua to "kam stock" wala alert

  const Product({
    required this.id,
    required this.name,
    this.buyPrice = 0,
    this.sellPrice = 0,
    this.qty = 0,
    this.unit = 'Piece',
    this.lowAt = 5,
  });

  double get profitPerUnit => sellPrice - buyPrice;
  double get stockValue => qty * buyPrice;
  bool get isLow => qty <= lowAt;
  bool get isOut => qty <= 0;

  Product copyWith({
    String? name,
    double? buyPrice,
    double? sellPrice,
    double? qty,
    String? unit,
    double? lowAt,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      buyPrice: buyPrice ?? this.buyPrice,
      sellPrice: sellPrice ?? this.sellPrice,
      qty: qty ?? this.qty,
      unit: unit ?? this.unit,
      lowAt: lowAt ?? this.lowAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'buyPrice': buyPrice,
    'sellPrice': sellPrice,
    'qty': qty,
    'unit': unit,
    'lowAt': lowAt,
  };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: '${j['id'] ?? ''}',
    name: '${j['name'] ?? ''}',
    buyPrice: _d(j['buyPrice']),
    sellPrice: _d(j['sellPrice']),
    qty: _d(j['qty']),
    unit: '${j['unit'] ?? 'Piece'}',
    lowAt: _d(j['lowAt']) == 0 ? 5 : _d(j['lowAt']),
  );
}

/// Bill banne par stock ghatata hai. Ye wala function naya list deta hai
/// (purani list nahi badalta) — test me aasan padta hai.
List<Product> applyBillToStock(List<Product> products, List<BillItem> items) {
  final sold = <String, double>{};
  for (final it in items) {
    sold[it.productId] = (sold[it.productId] ?? 0) + it.qty;
  }
  return [
    for (final p in products)
      if (sold.containsKey(p.id))
        p.copyWith(qty: math.max(0, p.qty - sold[p.id]!))
      else
        p,
  ];
}

/// Bill delete karne par stock wapas badha do.
List<Product> restoreBillToStock(List<Product> products, List<BillItem> items) {
  final back = <String, double>{};
  for (final it in items) {
    back[it.productId] = (back[it.productId] ?? 0) + it.qty;
  }
  return [
    for (final p in products)
      if (back.containsKey(p.id)) p.copyWith(qty: p.qty + back[p.id]!) else p,
  ];
}

List<Product> lowStockItems(List<Product> products) =>
    products.where((p) => p.isLow).toList()
      ..sort((a, b) => a.qty.compareTo(b.qty));

List<Product> searchProducts(List<Product> products, String q) {
  final needle = q.trim().toLowerCase();
  if (needle.isEmpty) return products;
  return products.where((p) => p.name.toLowerCase().contains(needle)).toList();
}

double totalStockValue(List<Product> products) =>
    products.fold(0.0, (s, p) => s + p.stockValue);

// ------------------------------------------------------------------
// GRAHAK (CUSTOMER)
// ------------------------------------------------------------------

class Customer {
  final String id;
  final String name;
  final String phone;
  final DateTime createdAt;

  const Customer({
    required this.id,
    required this.name,
    this.phone = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
    id: '${j['id'] ?? ''}',
    name: '${j['name'] ?? ''}',
    phone: '${j['phone'] ?? ''}',
    createdAt: DateTime.tryParse('${j['createdAt'] ?? ''}') ?? DateTime.now(),
  );
}

// ------------------------------------------------------------------
// BILL
// ------------------------------------------------------------------

/// Payment ka tareeka: cash, upi, ya udhari (paisa baad me).
enum PayMode { cash, upi, udhari }

extension PayModeX on PayMode {
  String get code {
    switch (this) {
      case PayMode.cash:
        return 'cash';
      case PayMode.upi:
        return 'upi';
      case PayMode.udhari:
        return 'udhari';
    }
  }

  String get labelHi {
    switch (this) {
      case PayMode.cash:
        return 'Cash';
      case PayMode.upi:
        return 'UPI';
      case PayMode.udhari:
        return 'Udhari';
    }
  }

  static PayMode fromCode(String? c) {
    switch ((c ?? '').toLowerCase()) {
      case 'upi':
        return PayMode.upi;
      case 'udhari':
      case 'credit':
        return PayMode.udhari;
      default:
        return PayMode.cash;
    }
  }
}

/// Bill ki ek line: kaunsa saaman, kitna, kis daam par.
class BillItem {
  final String productId;
  final String name;
  final double qty;
  final double sellPrice; // bill banne waqt ka daam (snapshot)
  final double buyPrice; // profit ginne ke liye snapshot

  const BillItem({
    required this.productId,
    required this.name,
    required this.qty,
    required this.sellPrice,
    this.buyPrice = 0,
  });

  double get lineTotal => qty * sellPrice;
  double get lineProfit => qty * (sellPrice - buyPrice);

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'qty': qty,
    'sellPrice': sellPrice,
    'buyPrice': buyPrice,
  };

  factory BillItem.fromJson(Map<String, dynamic> j) => BillItem(
    productId: '${j['productId'] ?? ''}',
    name: '${j['name'] ?? ''}',
    qty: _d(j['qty']),
    sellPrice: _d(j['sellPrice']),
    buyPrice: _d(j['buyPrice']),
  );
}

/// Ek poora bill.
class Bill {
  final String id;
  final int billNo;
  final String? customerId;
  final String
  customerName; // snapshot — grahak delete ho jaye tab bhi naam rahe
  final String customerPhone;
  final List<BillItem> items;
  final double discount;
  final double tendered; // grahak ne haath me kitne diye (jaise ₹500)
  final double paid; // dukaan ke paas asal me raha paisa (bill total tak)
  final PayMode mode;
  final DateTime date;

  const Bill({
    required this.id,
    required this.billNo,
    this.customerId,
    this.customerName = '',
    this.customerPhone = '',
    required this.items,
    this.discount = 0,
    this.tendered = 0,
    this.paid = 0,
    this.mode = PayMode.cash,
    required this.date,
  });

  double get grossTotal => items.fold(0.0, (s, it) => s + it.lineTotal);
  double get total => math.max(0, grossTotal - discount);
  double get due => math.max(0, total - paid); // udhari bakaaya
  double get cashReturn => math.max(0, tendered - paid); // kitna wapas dena hai
  double get profit => items.fold(0.0, (s, it) => s + it.lineProfit) - discount;
  bool get isDue => due > 0;
  bool get isPaidFull => due == 0 && total > 0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'billNo': billNo,
    'customerId': customerId,
    'customerName': customerName,
    'customerPhone': customerPhone,
    'items': items.map((e) => e.toJson()).toList(),
    'discount': discount,
    'tendered': tendered,
    'paid': paid,
    'mode': mode.code,
    'date': date.toIso8601String(),
  };

  factory Bill.fromJson(Map<String, dynamic> j) {
    final raw = j['items'];
    final items = <BillItem>[];
    if (raw is List) {
      for (final it in raw) {
        if (it is Map) items.add(BillItem.fromJson(it.cast<String, dynamic>()));
      }
    }
    return Bill(
      id: '${j['id'] ?? ''}',
      billNo: _i(j['billNo']),
      customerId: j['customerId'] as String?,
      customerName: '${j['customerName'] ?? ''}',
      customerPhone: '${j['customerPhone'] ?? ''}',
      items: items,
      discount: _d(j['discount']),
      tendered: _d(j['tendered']),
      paid: _d(j['paid']),
      mode: PayModeX.fromCode('${j['mode'] ?? 'cash'}'),
      date: DateTime.tryParse('${j['date'] ?? ''}') ?? DateTime.now(),
    );
  }
}

/// Reel wala hisaab: bill ₹367, grahak ne ₹500 diye → wapas ₹133.
double cashReturnFor(double total, double tendered) =>
    math.max(0, tendered - total);

/// Bill banate waqt: dukaan ke paas kitna paisa rahega.
/// Udhari mode me 0, warna bill total tak (zyada diya to zyada wapas jayega).
double paidFor({
  required double total,
  required double tendered,
  required PayMode mode,
}) {
  if (mode == PayMode.udhari) return 0;
  return math.min(total, math.max(0, tendered));
}

// ------------------------------------------------------------------
// UDHARI PAYMENT (grahak ne baad me paisa diya)
// ------------------------------------------------------------------

class PaymentRecord {
  final String id;
  final String customerId;
  final double amount;
  final PayMode mode; // cash ya upi
  final String note;
  final DateTime date;

  const PaymentRecord({
    required this.id,
    required this.customerId,
    required this.amount,
    this.mode = PayMode.cash,
    this.note = '',
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'customerId': customerId,
    'amount': amount,
    'mode': mode.code,
    'note': note,
    'date': date.toIso8601String(),
  };

  factory PaymentRecord.fromJson(Map<String, dynamic> j) => PaymentRecord(
    id: '${j['id'] ?? ''}',
    customerId: '${j['customerId'] ?? ''}',
    amount: _d(j['amount']),
    mode: PayModeX.fromCode('${j['mode'] ?? 'cash'}'),
    note: '${j['note'] ?? ''}',
    date: DateTime.tryParse('${j['date'] ?? ''}') ?? DateTime.now(),
  );
}

/// Ek grahak ka total bakaaya udhari:
/// (uske saare billon ki baki rakam) − (usne baad me jo paisa diya).
double customerDue(
  String customerId,
  List<Bill> bills,
  List<PaymentRecord> payments,
) {
  var due = 0.0;
  for (final b in bills) {
    if (b.customerId == customerId) due += b.due;
  }
  for (final p in payments) {
    if (p.customerId == customerId) due -= p.amount;
  }
  return math.max(0, due);
}

/// Saari dukaan ki kul udhari (sab grahakon ka lena).
double totalUdhari(
  List<Customer> customers,
  List<Bill> bills,
  List<PaymentRecord> payments,
) => customers.fold(0.0, (s, c) => s + customerDue(c.id, bills, payments));

// ------------------------------------------------------------------
// DAILY REPORT
// ------------------------------------------------------------------

class ItemSold {
  final String name;
  final double qty;
  final double saleAmount;
  final double profit;
  const ItemSold(this.name, this.qty, this.saleAmount, this.profit);
}

class DailyReport {
  final DateTime day;
  final double sales; // billon ka total (discount ke baad)
  final double profit;
  final int billCount;
  final double cashIn; // cash se mila asal paisa (wapas diya gaya hissa nahi)
  final double upiIn;
  final double udhariGiven; // aaj bane billon ka bakaaya hissa
  final double udhariCollected; // aaj mile purane udhari ke paise
  final List<ItemSold> topItems; // sabse zyada bikne wala saaman

  const DailyReport({
    required this.day,
    this.sales = 0,
    this.profit = 0,
    this.billCount = 0,
    this.cashIn = 0,
    this.upiIn = 0,
    this.udhariGiven = 0,
    this.udhariCollected = 0,
    this.topItems = const [],
  });
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DailyReport reportForDate(
  DateTime day,
  List<Bill> bills,
  List<PaymentRecord> payments,
) {
  var sales = 0.0, profit = 0.0, cashIn = 0.0, upiIn = 0.0, udhariGiven = 0.0;
  var count = 0;
  final soldMap = <String, ItemSold>{};

  for (final b in bills) {
    if (!_sameDay(b.date, day)) continue;
    count++;
    sales += b.total;
    profit += b.profit;
    udhariGiven += b.due;
    if (b.mode == PayMode.cash) cashIn += b.paid;
    if (b.mode == PayMode.upi) upiIn += b.paid;
    for (final it in b.items) {
      final old = soldMap[it.name];
      soldMap[it.name] = ItemSold(
        it.name,
        (old?.qty ?? 0) + it.qty,
        (old?.saleAmount ?? 0) + it.lineTotal,
        (old?.profit ?? 0) + it.lineProfit,
      );
    }
  }

  var collected = 0.0;
  for (final p in payments) {
    if (_sameDay(p.date, day)) collected += p.amount;
  }

  final top = soldMap.values.toList()
    ..sort((a, b) => b.saleAmount.compareTo(a.saleAmount));

  return DailyReport(
    day: DateTime(day.year, day.month, day.day),
    sales: sales,
    profit: profit,
    billCount: count,
    cashIn: cashIn,
    upiIn: upiIn,
    udhariGiven: udhariGiven,
    udhariCollected: collected,
    topItems: top,
  );
}

/// Pichhle [days] dinon ki roz ki sale (Report screen ke bar chart ke liye).
List<DailyReport> lastDaysReports(
  int days,
  List<Bill> bills,
  List<PaymentRecord> payments, {
  DateTime? today,
}) {
  final now = today ?? DateTime.now();
  final start = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: days - 1));
  return [
    for (var i = 0; i < days; i++)
      reportForDate(start.add(Duration(days: i)), bills, payments),
  ];
}

/// Billon ko naye se purane ki taraf.
List<Bill> billsNewestFirst(List<Bill> bills) {
  final copy = List<Bill>.from(bills);
  copy.sort((a, b) => b.date.compareTo(a.date));
  return copy;
}

// ------------------------------------------------------------------
// WHATSAPP / UPI / BILL TEXT
// ------------------------------------------------------------------

String _moneyText(double v) {
  final r = v.round();
  return (r == v) ? '₹$r' : '₹${v.toStringAsFixed(2)}';
}

/// WhatsApp number saaf karo: sirf digit, 10 wala ho to aage 91.
String cleanPhone(String phone) {
  var digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 10) digits = '91$digits';
  return digits;
}

String whatsappLink(String phone, String text) {
  final num = cleanPhone(phone);
  final encoded = Uri.encodeComponent(text);
  return num.isEmpty
      ? 'https://wa.me/?text=$encoded'
      : 'https://wa.me/$num?text=$encoded';
}

/// UPI payment link (PhonePe / GPay / Paytm khulega).
String upiLink(String upiId, String payeeName, double amount) {
  final pa = Uri.encodeComponent(upiId.trim());
  final pn = Uri.encodeComponent(
    payeeName.trim().isEmpty ? 'Dukaan' : payeeName.trim(),
  );
  final am = amount > 0 ? '&am=${amount.toStringAsFixed(2)}' : '';
  return 'upi://pay?pa=$pa&pn=$pn$am&cu=INR';
}

/// Bill ka saaf text — WhatsApp par bhejne / copy karne ke liye.
String billText(Bill bill, String shopName) {
  final lines = <String>[
    '🧾 ${shopName.trim().isEmpty ? 'Hisab Kitab' : shopName.trim()}',
    'Bill No: ${bill.billNo}',
    'Date: ${bill.date.day}/${bill.date.month}/${bill.date.year}',
    '----------------------------',
  ];
  if (bill.customerName.trim().isNotEmpty) {
    lines.add('Grahak: ${bill.customerName}');
    lines.add('----------------------------');
  }
  for (final it in bill.items) {
    lines.add(
      '${it.name}  x${_qtyText(it.qty)}  = ${_moneyText(it.lineTotal)}',
    );
  }
  lines.add('----------------------------');
  lines.add('Total: ${_moneyText(bill.grossTotal)}');
  if (bill.discount > 0) lines.add('Discount: -${_moneyText(bill.discount)}');
  lines.add('Dena hai: ${_moneyText(bill.total)}');
  if (bill.mode == PayMode.udhari) {
    lines.add('Udhari: ${_moneyText(bill.due)} baki hai');
  } else {
    lines.add('${bill.mode.labelHi} mila: ${_moneyText(bill.paid)}');
    if (bill.cashReturn > 0)
      lines.add('Wapas diya: ${_moneyText(bill.cashReturn)}');
    if (bill.due > 0) lines.add('Baki udhari: ${_moneyText(bill.due)}');
  }
  lines.add('');
  lines.add('Dhanyavaad! 🙏');
  lines.add('Hisab Kitab app se bana');
  return lines.join('\n');
}

/// Udhari yaad dilane wala WhatsApp text.
String udhariReminderText(String customerName, double due, String shopName) {
  return 'Namaste ${customerName} ji 🙏\n'
      '$shopName par aapka ${_moneyText(due)} baki hai.\n'
      'Jab time mile to lete aaiyega. Dhanyavaad!';
}

String _qtyText(double q) {
  if (q == q.roundToDouble()) return q.toInt().toString();
  return q.toStringAsFixed(1);
}
