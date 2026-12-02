import 'package:flutter/material.dart';

import '../services/order_service.dart';

const Color warmetOrange = Color(0xFFFF7625);
const Color warmetBackground = Color(0xFFFFF9F1);

String formatOrderPrice(dynamic value) {
  final amount = double.tryParse(value?.toString() ?? '') ?? 0;
  return 'Rp ${amount.toStringAsFixed(0)}';
}

String formatOrderDate(dynamic value) {
  if (value == null) return '-';

  final date = DateTime.tryParse(value.toString());
  if (date == null) return value.toString();

  final localDate = date.toLocal();
  final day = localDate.day.toString().padLeft(2, '0');
  final month = localDate.month.toString().padLeft(2, '0');

  return '$day-$month-${localDate.year} '
      '${localDate.hour.toString().padLeft(2, '0')}:'
      '${localDate.minute.toString().padLeft(2, '0')}';
}

String translateOrderStatus(String status, bool isEnglish) {
  if (!isEnglish) return status;

  switch (status) {
    case 'Pending':
      return 'Pending';
    case 'Diproses':
      return 'Processing';
    case 'Selesai':
      return 'Completed';
    case 'Dibatalkan':
      return 'Cancelled';
    case 'Lunas':
      return 'Paid';
    case 'Belum Dibayar':
      return 'Unpaid';
    case 'Transfer Bank':
      return 'Bank Transfer';
    case 'Cash':
      return 'Cash';
    default:
      return status;
  }
}

class OrderHistoryPage extends StatefulWidget {
  final String token;
  final bool isEnglish;

  const OrderHistoryPage({
    super.key,
    required this.token,
    required this.isEnglish,
  });

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  final orderService = OrderService();

  List<dynamic> orders = [];
  bool loading = true;
  String error = '';

  bool get isEnglish => widget.isEnglish;

  String tr(String indonesia, String english) {
    return isEnglish ? english : indonesia;
  }

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<void> loadOrders() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final data = await orderService.getMyOrders(widget.token);

      if (!mounted) return;

      setState(() {
        orders = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        loading = false;
      });
    }
  }

  Widget buildOrderCard(dynamic order) {
    final items = order['items'] is List ? order['items'] as List : [];
    final orderId = order['id']?.toString() ?? '-';
    final status = order['status']?.toString() ?? 'Pending';
    final paymentStatus =
        order['status_pembayaran']?.toString() ?? 'Belum Dibayar';
    final method = order['metode_pembayaran']?.toString() ?? '-';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${tr('Pesanan', 'Order')} #$orderId',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  formatOrderDate(order['tanggal_pesanan']),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...items.map((item) {
              final name = item['nama_menu']?.toString() ?? 'Menu';
              final qty = item['jumlah']?.toString() ?? '0';
              final subtotal = formatOrderPrice(item['subtotal']);

              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  children: [
                    Expanded(child: Text('$name x$qty')),
                    Text(subtotal),
                  ],
                ),
              );
            }),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Metode pembayaran', 'Payment method')),
                Text(translateOrderStatus(method, isEnglish)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Pembayaran', 'Payment')),
                Text(
                  translateOrderStatus(paymentStatus, isEnglish),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: paymentStatus == 'Lunas'
                        ? Colors.green
                        : Colors.orange.shade800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Status pesanan', 'Order status')),
                Text(translateOrderStatus(status, isEnglish)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('Total', 'Total'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  formatOrderPrice(order['total_harga']),
                  style: const TextStyle(
                    color: warmetOrange,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warmetBackground,
      appBar: AppBar(
        title: Text(tr('Riwayat Pembelian', 'Purchase History')),
        backgroundColor: warmetOrange,
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(error, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadOrders,
                          child: Text(tr('Coba Lagi', 'Try Again')),
                        ),
                      ],
                    ),
                  ),
                )
              : orders.isEmpty
                  ? Center(
                      child: Text(
                        tr(
                          'Belum ada riwayat pembelian.',
                          'You have no purchase history yet.',
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadOrders,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: orders.length,
                        itemBuilder: (context, index) =>
                            buildOrderCard(orders[index]),
                      ),
                    ),
    );
  }
}

class AdminRevenuePage extends StatefulWidget {
  final String token;
  final bool isEnglish;

  const AdminRevenuePage({
    super.key,
    required this.token,
    required this.isEnglish,
  });

  @override
  State<AdminRevenuePage> createState() => _AdminRevenuePageState();
}

class _AdminRevenuePageState extends State<AdminRevenuePage> {
  final orderService = OrderService();

  Map<String, dynamic> revenue = {};
  List<dynamic> orders = [];
  bool loading = true;
  String error = '';

  bool get isEnglish => widget.isEnglish;

  String tr(String indonesia, String english) {
    return isEnglish ? english : indonesia;
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final revenueData = await orderService.getRevenue(widget.token);
      final orderData = await orderService.getAllOrders(widget.token);

      if (!mounted) return;

      setState(() {
        revenue = revenueData;
        orders = orderData;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        loading = false;
      });
    }
  }

  Future<void> confirmCashPayment(int orderId) async {
    try {
      await orderService.confirmPayment(
        token: widget.token,
        orderId: orderId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Pembayaran berhasil dikonfirmasi.',
              'Payment confirmed successfully.',
            ),
          ),
        ),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  Widget buildAdminOrderCard(dynamic order) {
    final items = order['items'] is List ? order['items'] as List : [];
    final orderId = int.tryParse(order['id']?.toString() ?? '') ?? 0;
    final status = order['status']?.toString() ?? 'Pending';
    final paymentStatus =
        order['status_pembayaran']?.toString() ?? 'Belum Dibayar';
    final method = order['metode_pembayaran']?.toString() ?? '-';
    final isCashWaiting = method == 'Cash' &&
        paymentStatus == 'Belum Dibayar' &&
        status != 'Dibatalkan';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${tr('Pesanan', 'Order')} #$orderId',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  formatOrderDate(order['tanggal_pesanan']),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${order['nama_member'] ?? '-'} (${order['email_member'] ?? '-'})',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const Divider(height: 20),
            ...items.map((item) {
              final name = item['nama_menu']?.toString() ?? 'Menu';
              final qty = item['jumlah']?.toString() ?? '0';

              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(child: Text('$name x$qty')),
                    Text(formatOrderPrice(item['subtotal'])),
                  ],
                ),
              );
            }),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Metode pembayaran', 'Payment method')),
                Text(translateOrderStatus(method, isEnglish)),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Status pembayaran', 'Payment status')),
                Text(
                  translateOrderStatus(paymentStatus, isEnglish),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: paymentStatus == 'Lunas'
                        ? Colors.green
                        : Colors.orange.shade800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Status pesanan', 'Order status')),
                Text(translateOrderStatus(status, isEnglish)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('Total', 'Total'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  formatOrderPrice(order['total_harga']),
                  style: const TextStyle(
                    color: warmetOrange,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            if (isCashWaiting) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => confirmCashPayment(orderId),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(
                    tr('Konfirmasi Pembayaran Cash', 'Confirm Cash Payment'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: warmetOrange,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalRevenue = revenue['total_pendapatan'] ?? 0;
    final transactionCount = revenue['jumlah_transaksi'] ?? 0;

    return Scaffold(
      backgroundColor: warmetBackground,
      appBar: AppBar(
        title: Text(tr('Pendapatan WARMET', 'WARMET Revenue')),
        backgroundColor: warmetOrange,
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(error, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadData,
                          child: Text(tr('Coba Lagi', 'Try Again')),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadData,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD18A), warmetOrange],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Total Pendapatan', 'Total Revenue'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              formatOrderPrice(totalRevenue),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$transactionCount ${tr('transaksi lunas', 'paid transactions')}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        tr('Daftar Pesanan', 'Order List'),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (orders.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              tr('Belum ada pesanan.', 'No orders yet.'),
                            ),
                          ),
                        )
                      else
                        ...orders.map(buildAdminOrderCard),
                    ],
                  ),
                ),
    );
  }
}
