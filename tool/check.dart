import '../lib/format.dart';
import '../lib/models/shop.dart';

int failures = 0;

void expect(bool ok, String label) {
  if (!ok) {
    failures++;
    print('FAIL: $label');
  } else {
    print('ok: $label');
  }
}

void main() {
  // ------------------------------------------------ reel wala hisaab: 367 bill, 500 diye => 133 wapas
  expect(cashReturnFor(367, 500) == 133, '367 bill, 500 diya = 133 wapas');
  expect(cashReturnFor(367, 367) == 0, 'exact paisa = 0 wapas');
  expect(cashReturnFor(367, 300) == 0, 'kam diya to wapas 0');
  expect(
    paidFor(total: 367, tendered: 500, mode: PayMode.cash) == 367,
    'cash: dukaan ke paas 367 hi rahega',
  );
  expect(
    paidFor(total: 367, tendered: 0, mode: PayMode.udhari) == 0,
    'udhari mode me paid 0',
  );
  expect(
    paidFor(total: 367, tendered: 200, mode: PayMode.cash) == 200,
    'aadha cash diya to paid 200',
  );

  // ------------------------------------------------ product / stock
  const aata = Product(
    id: 'p1',
    name: 'Aata 5kg',
    buyPrice: 210,
    sellPrice: 240,
    qty: 20,
    unit: 'Packet',
    lowAt: 5,
  );
  const cheeni = Product(
    id: 'p2',
    name: 'Cheeni 1kg',
    buyPrice: 38,
    sellPrice: 45,
    qty: 3,
    unit: 'Kg',
    lowAt: 10,
  );
  expect(aata.profitPerUnit == 30, 'aata profit 30/packet');
  expect(aata.stockValue == 4200, 'aata stock value 4200');
  expect(!aata.isLow, 'aata stock theek hai');
  expect(cheeni.isLow, 'cheeni kam hai (3 <= 10)');
  expect(
    lowStockItems([aata, cheeni]).single.name == 'Cheeni 1kg',
    'kam stock list me sirf cheeni',
  );
  expect(
    searchProducts([aata, cheeni], 'chee').single.name == 'Cheeni 1kg',
    'naam se search',
  );
  expect(searchProducts([aata, cheeni], '').length == 2, 'khaali search = sab');

  // stock apply / restore
  final afterSale = applyBillToStock(
    [aata, cheeni],
    const [
      BillItem(
        productId: 'p1',
        name: 'Aata 5kg',
        qty: 2,
        sellPrice: 240,
        buyPrice: 210,
      ),
    ],
  );
  expect(
    afterSale.firstWhere((p) => p.id == 'p1').qty == 18,
    'bill se stock 20 -> 18',
  );
  expect(aata.qty == 20, 'purani list nahi badli');
  final restored = restoreBillToStock(afterSale, const [
    BillItem(
      productId: 'p1',
      name: 'Aata 5kg',
      qty: 2,
      sellPrice: 240,
      buyPrice: 210,
    ),
  ]);
  expect(
    restored.firstWhere((p) => p.id == 'p1').qty == 20,
    'bill delete = stock wapas 20',
  );

  // ------------------------------------------------ bill maths
  final today = DateTime(2026, 12, 21, 10, 30);
  final bill1 = Bill(
    id: 'b1',
    billNo: 1,
    customerId: 'c1',
    customerName: 'Ramesh',
    items: const [
      BillItem(
        productId: 'p1',
        name: 'Aata 5kg',
        qty: 2,
        sellPrice: 240,
        buyPrice: 210,
      ),
      BillItem(
        productId: 'p2',
        name: 'Cheeni 1kg',
        qty: 1,
        sellPrice: 45,
        buyPrice: 38,
      ),
    ],
    discount: 25,
    tendered: 500,
    paid: 500, // gross 525 - discount 25 = 500
    date: today,
  );
  expect(bill1.grossTotal == 525, 'gross total 525');
  expect(bill1.total == 500, 'discount ke baad 500');
  expect(bill1.profit == 42, 'profit: (30*2 + 7) - 25 = 42');
  expect(bill1.due == 0 && bill1.isPaidFull, 'poora paid');

  final bill2 = Bill(
    id: 'b2',
    billNo: 2,
    customerId: 'c1',
    customerName: 'Ramesh',
    items: const [
      BillItem(
        productId: 'p1',
        name: 'Aata 5kg',
        qty: 1,
        sellPrice: 240,
        buyPrice: 210,
      ),
    ],
    tendered: 0,
    paid: 0,
    mode: PayMode.udhari,
    date: today,
  );
  expect(
    bill2.total == 240 && bill2.due == 240 && bill2.isDue,
    'udhari bill 240 baki',
  );
  expect(bill2.cashReturn == 0, 'udhari par wapas 0');

  final billYesterday = Bill(
    id: 'b0',
    billNo: 3,
    items: const [
      BillItem(
        productId: 'x',
        name: 'Tel',
        qty: 1,
        sellPrice: 100,
        buyPrice: 80,
      ),
    ],
    tendered: 100,
    paid: 100,
    mode: PayMode.upi,
    date: DateTime(2026, 12, 20, 9),
  );

  // ------------------------------------------------ udhari / customer due
  final pay1 = PaymentRecord(
    id: 'pay1',
    customerId: 'c1',
    amount: 100,
    date: DateTime(2026, 12, 21, 12),
  );
  expect(
    customerDue('c1', [bill1, bill2], [pay1]) == 140,
    'due: Ramesh 240 - 100 diya = 140',
  );
  expect(
    customerDue('koi-nahi', [bill1, bill2], [pay1]) == 0,
    'dusre grahak ka due 0',
  );
  final c1 = Customer(id: 'c1', name: 'Ramesh', createdAt: today);
  expect(
    totalUdhari([c1], [bill1, bill2, billYesterday], [pay1]) == 140,
    'kul udhari 140',
  );

  // ------------------------------------------------ daily report
  final rep = reportForDate(today, [bill1, bill2, billYesterday], [pay1]);
  expect(rep.billCount == 2, 'aaj 2 bill');
  expect(rep.sales == 740, 'aaj sale 500 + 240 = 740');
  expect(rep.profit == 72, 'aaj profit 42 + 30 = 72');
  expect(rep.cashIn == 500, 'aaj cash 500');
  expect(rep.upiIn == 0, 'aaj upi 0 (kal wala alag din)');
  expect(rep.udhariGiven == 240, 'aaj nayi udhari 240');
  expect(rep.udhariCollected == 100, 'aaj udhari wapas 100');
  expect(rep.topItems.first.name == 'Aata 5kg', 'sabse zyada bika Aata');
  expect(rep.topItems.first.qty == 3, 'Aata 3 bika aaj');

  final repKal = reportForDate(DateTime(2026, 12, 20), [
    bill1,
    billYesterday,
  ], const []);
  expect(repKal.upiIn == 100 && repKal.sales == 100, 'kal ka sale alag ginna');

  final week = lastDaysReports(
    7,
    [bill1, bill2, billYesterday],
    [pay1],
    today: today,
  );
  expect(week.length == 7, '7 din ki report');
  expect(week.last.sales == 740, 'week ka aakhri din = aaj 740');
  expect(week[5].sales == 100, 'week me kal 100');

  // khaali din
  final empty = reportForDate(DateTime(2026, 1, 1), const [], const []);
  expect(
    empty.sales == 0 && empty.billCount == 0 && empty.topItems.isEmpty,
    'khaali din 0 sab kuch',
  );

  // ------------------------------------------------ json round-trip
  final billBack = Bill.fromJson(bill1.toJson());
  expect(
    billBack.total == 500 && billBack.billNo == 1 && billBack.items.length == 2,
    'bill json wapas aaya',
  );
  expect(billBack.mode == PayMode.cash, 'bill mode cash wapas');
  final prodBack = Product.fromJson(aata.toJson());
  expect(prodBack.qty == 20 && prodBack.sellPrice == 240, 'product json wapas');
  final payBack = PaymentRecord.fromJson(pay1.toJson());
  expect(payBack.amount == 100, 'payment json wapas');
  expect(
    Bill.fromJson(billYesterday.toJson()).mode == PayMode.upi,
    'upi mode wapas',
  );

  // ------------------------------------------------ UPI / WhatsApp / bill text
  final upi = upiLink('9876543210@paytm', 'Sharma Store', 240);
  expect(upi.startsWith('upi://pay?pa='), 'upi link bana');
  expect(upi.contains('9876543210%40paytm'), 'upi id encode hui');
  expect(upi.contains('am=240.00'), 'upi amount 240');
  final upiOpen = upiLink('9876543210@paytm', 'Sharma Store', 0);
  expect(!upiOpen.contains('am='), 'aam QR (rakam 0) me amount nahi bandha');
  expect(upiOpen.startsWith('upi://pay?pa='), 'aam QR link bhi sahi');

  expect(cleanPhone('98765 43210') == '919876543210', 'phone saaf + 91');
  expect(cleanPhone('+91 98765-43210') == '919876543210', '91 wala phone saaf');
  final wa = whatsappLink('9876543210', 'Bill #1');
  expect(
    wa.startsWith('https://wa.me/919876543210?text='),
    'whatsapp link sahi number par',
  );

  final bt = billText(bill1, 'Sharma General Store');
  expect(bt.contains('Sharma General Store'), 'bill text me dukaan naam');
  expect(bt.contains('Aata 5kg'), 'bill text me item');
  expect(bt.contains('Discount'), 'bill text me discount');
  expect(bt.contains('Ramesh'), 'bill text me grahak naam');

  final bt2 = billText(bill2, 'Sharma Store');
  expect(bt2.contains('Udhari'), 'udhari bill text me Udhari likha');

  final rem = udhariReminderText('Ramesh', 140, 'Sharma Store');
  expect(
    rem.contains('Ramesh') && rem.contains('140'),
    'reminder text me naam + rakam',
  );

  // ------------------------------------------------ format helpers
  expect(money(100000) == '₹1,00,000', 'indian money 1 lakh');
  expect(money(367) == '₹367', 'money 367');
  expect(parseMoney('1,500') == 1500, 'comma wala number parse');
  expect(parseMoney('galat') == 0, 'galat number 0');
  expect(initialsOf('Ramesh Kumar') == 'RK', 'initials RK');
  expect(
    billsNewestFirst([billYesterday, bill1]).first.id == 'b1',
    'bill naye pehle sort',
  );

  print('');
  print(failures == 0 ? 'SAB TEST PASS ✅' : '$failures TEST FAIL ❌');
  if (failures > 0) throw StateError('tests failed');
}
