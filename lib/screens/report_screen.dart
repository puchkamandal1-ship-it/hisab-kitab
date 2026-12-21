import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../format.dart';
import '../models/shop.dart';
import '../storage/shop_store.dart';
import '../theme.dart';
import 'common.dart';

class ReportScreen extends StatefulWidget {
  final ShopStore store;
  const ReportScreen({super.key, required this.store});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  DateTime _day = DateTime.now();

  bool get _isToday => _sameDay(_day, DateTime.now());

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _day = picked);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final report = reportForDate(
          _day,
          widget.store.bills,
          widget.store.payments,
        );
        final week = lastDaysReports(
          7,
          widget.store.bills,
          widget.store.payments,
        );
        final maxSale = week.fold<double>(0, (m, r) => math.max(m, r.sales));

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Text('REPORT', style: eyebrowStyle),
            const SizedBox(height: 4),
            Text('Daily Report', style: displayStyle(size: 28)),
            const SizedBox(height: 13),

            Row(
              children: [
                ChoiceChip(
                  label: const Text('Aaj'),
                  selected: _isToday,
                  onSelected: (_) => setState(() => _day = DateTime.now()),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Kal'),
                  selected: _sameDay(
                    _day,
                    DateTime.now().subtract(const Duration(days: 1)),
                  ),
                  onSelected: (_) => setState(
                    () =>
                        _day = DateTime.now().subtract(const Duration(days: 1)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month, size: 18),
                  label: Text(formatDateShort(_day)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Din ka bada summary
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: kBrandDark,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_isToday ? 'AAJ' : formatDate(_day).toUpperCase()} KI SALE',
                    style: const TextStyle(
                      color: Color(0xFFBFE3D2),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    money(report.sales),
                    style: displayStyle(size: 34, color: Colors.white),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${report.billCount} bill • Profit ${money(report.profit)}',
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
                  child: statCard(
                    label: 'Cash mila',
                    value: money(report.cashIn),
                    icon: Icons.money,
                    valueColor: kGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: statCard(
                    label: 'UPI mila',
                    value: money(report.upiIn),
                    icon: Icons.phone_android,
                    valueColor: kBrandDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: statCard(
                    label: 'Nayi Udhari',
                    value: money(report.udhariGiven),
                    sub: 'Aaj baki diya',
                    icon: Icons.trending_up,
                    valueColor: report.udhariGiven > 0 ? kRed : kInk,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: statCard(
                    label: 'Udhari Wapas Mili',
                    value: money(report.udhariCollected),
                    sub: 'Purana baki aaya',
                    icon: Icons.trending_down,
                    valueColor: kGreen,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),
            Text('Pichhle 7 Din ki Sale', style: displayStyle(size: 19)),
            const SizedBox(height: 11),
            paperCard(
              child: Column(
                children: week.map((r) {
                  final isSel = _sameDay(r.day, _day);
                  final fraction = maxSale <= 0 ? 0.0 : (r.sales / maxSale);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () => setState(() => _day = r.day),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 58,
                            child: Text(
                              isSel ? dayShort(r.day) : dayShort(r.day),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isSel
                                    ? FontWeight.w800
                                    : FontWeight.normal,
                                color: isSel ? kBrandDark : kMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: fraction <= 0 ? 0.001 : fraction,
                                minHeight: 16,
                                backgroundColor: kSoft,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isSel ? kAccent : kBrand,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 74,
                            child: Text(
                              money(r.sales),
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: isSel ? kBrandDark : kInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 22),
            Text('Aaj sabse zyada kya bika?', style: displayStyle(size: 19)),
            const SizedBox(height: 9),
            if (report.topItems.isEmpty)
              paperCard(
                child: Text(
                  '${_isToday ? 'Aaj' : 'Us din'} koi sale nahi hui.\nBill banao, yahan apne-aap dikhega.',
                  style: const TextStyle(color: kMuted, height: 1.4),
                ),
              )
            else
              ...report.topItems.take(5).toList().asMap().entries.map((e) {
                final idx = e.key;
                final it = e.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: paperCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${idx + 1}',
                          style: displayStyle(size: 18, color: kAccent),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                it.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: kInk,
                                ),
                              ),
                              Text(
                                '${qtyText(it.qty)} bika • Profit ${money(it.profit)}',
                                style: const TextStyle(
                                  color: kMuted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          money(it.saleAmount),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: kBrandDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}
