import 'package:material_ui/material_ui.dart';

import '../services/api_service.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final _api = ApiService();
  late Future<List<dynamic>> _orders;

  Future<List<dynamic>> _fetchOrders() async => await _api.getOrders() as List;

  @override
  void initState() {
    super.initState();
    _orders = _fetchOrders();
  }

  void _refresh() {
    setState(() => _orders = _fetchOrders());
  }

  String _price(Object? paise) =>
      '₹${((paise as num? ?? 0) / 100).toStringAsFixed(2)}';

  String _date(Object? value) {
    final time = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    return time == null ? '' : '${time.day}/${time.month}/${time.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          IconButton(
            tooltip: 'Refresh orders',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<dynamic>>(
          future: _orders,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return Center(
                child: TextButton(
                  onPressed: _refresh,
                  child: const Text('Unable to load orders. Retry'),
                ),
              );
            }
            final orders = snapshot.data!;
            if (orders.isEmpty) {
              return const Center(child: Text('No orders yet'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index] as Map<String, dynamic>;
                final items = order['order_items'] as List? ?? [];
                return Card(
                  child: ExpansionTile(
                    title: Text(_price(order['total_paise'])),
                    subtitle: Text(
                      '${_date(order['created_at'])} · ${order['status'] ?? 'placed'}',
                    ),
                    children: [
                      for (final item in items)
                        ListTile(
                          title: Text(
                            item['drink_name']?.toString() ?? 'Drink',
                          ),
                          subtitle: Text('x${item['quantity']}'),
                          trailing: Text(
                            _price(
                              (item['unit_price_paise'] as num) *
                                  (item['quantity'] as num),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
