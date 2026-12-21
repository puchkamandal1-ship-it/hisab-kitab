import 'package:flutter/material.dart';

import 'screens/billing_screen.dart';
import 'screens/common.dart';
import 'screens/customers_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/items_screen.dart';
import 'screens/report_screen.dart';
import 'storage/shop_store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = ShopStore();
  await store.load();
  runApp(HisabKitabApp(store: store));
}

class HisabKitabApp extends StatelessWidget {
  final ShopStore store;
  const HisabKitabApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hisab Kitab',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeShell(store: store),
    );
  }
}

class HomeShell extends StatefulWidget {
  final ShopStore store;
  const HomeShell({super.key, required this.store});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  ShopStore get store => widget.store;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        const titles = ['Hisab Kitab', 'Bill', 'Stock', 'Udhari', 'Report'];
        return Scaffold(
          appBar: AppBar(
            title: Text(_index == 0 ? store.shopName : titles[_index]),
            actions: [
              IconButton(
                tooltip: 'Dukaan setting',
                onPressed: () => _showSettings(context),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: !store.loaded
              ? const Center(child: CircularProgressIndicator())
              : IndexedStack(
                  index: _index,
                  children: [
                    DashboardScreen(
                      store: store,
                      onNewBill: () => _go(1),
                      onGoStock: () => _go(2),
                      onGoUdhari: () => _go(3),
                    ),
                    BillingScreen(store: store),
                    ItemsScreen(store: store),
                    CustomersScreen(store: store),
                    ReportScreen(store: store),
                  ],
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _go,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                label: 'Bill',
              ),
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                label: 'Stock',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_outline),
                label: 'Udhari',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                label: 'Report',
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSettings(BuildContext context) {
    final nameC = TextEditingController(text: store.shopName);
    final upiC = TextEditingController(text: store.upiId);
    showDialog<void>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Dukaan ki setting'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameC,
                  decoration: const InputDecoration(
                    labelText: 'Dukaan ka naam',
                    hintText: 'Jaise: Sharma General Store',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: upiC,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Apna UPI ID',
                    hintText: 'Jaise: 9876543210@paytm',
                    helperText: 'Isi ID ka QR banega. Grahak scan karke isi par paisa dega.',
                  ),
                ),
                if (upiC.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  upiQrCard(
                    upiId: upiC.text,
                    shopName: nameC.text,
                    amount: 0,
                    size: 170,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ye wala aam QR hai — kisi bhi bill par grahak scan karke rakam bhar dega. '
                    'Udhari wale bill par bill ki rakam wala QR apne-aap aayega.',
                    style: TextStyle(
                      color: kMuted,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(),
              child: const Text('Band karo'),
            ),
            FilledButton(
              onPressed: () async {
                await store.updateSettings(name: nameC.text, upi: upiC.text);
                if (dCtx.mounted) Navigator.of(dCtx).pop();
              },
              child: const Text('Save karo'),
            ),
          ],
        ),
      ),
    );
  }
}
