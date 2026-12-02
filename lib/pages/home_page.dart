import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';
import '../services/auth_service.dart';
import '../services/category_service.dart';
import '../services/menu_service.dart';
import '../services/order_service.dart';
import 'login_page.dart';
import 'add_menu_page.dart';
import 'order_pages.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final auth = AuthService();
  final categoryService = CategoryService();
  final menuService = MenuService();
  final orderService = OrderService();

  List<dynamic> categories = [];
  List<dynamic> menus = [];
  List<Map<String, dynamic>> cart = [];

  String nama = 'Pengguna';
  String role = 'Member';
  String token = '';
  String selectedCategory = 'Semua';

  bool loading = true;
  bool isEnglish = false;
  int selectedTab = 0;

  bool get isAdmin => role.toLowerCase() == 'admin';

  String tr(String indonesia, String english) {
    return isEnglish ? english : indonesia;
  }

  double get total {
    double result = 0;

    for (final item in cart) {
      final harga =
          double.tryParse(item['menu']['harga'].toString()) ?? 0;
      result += harga * (item['qty'] as int);
    }

    return result;
  }

  int get cartCount {
    return cart.fold(
      0,
      (sum, item) => sum + (item['qty'] as int),
    );
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  // MENGAMBIL DATA API DAN BAHASA
  Future<void> loadData() async {
    if (mounted) {
      setState(() => loading = true);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = await auth.getToken();

      if (savedToken == null || savedToken.isEmpty) {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
        return;
      }

      final categoryData =
          await categoryService.getCategories(savedToken);
      final menuData = await menuService.getMenus(savedToken);
      final savedLanguage = prefs.getString('bahasa') ?? 'Indonesia';

      if (!mounted) return;

      setState(() {
        token = savedToken;
        nama = prefs.getString('nama') ?? 'Pengguna';
        role = prefs.getString('role') ?? 'Member';
        categories = categoryData;
        menus = menuData;
        isEnglish = savedLanguage == 'English';
        selectedCategory = isEnglish ? 'All' : 'Semua';
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);
      message('${tr('Gagal mengambil data', 'Failed to load data')}: $e');
    }
  }

  // SIMPAN PILIHAN BAHASA
  Future<void> changeLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bahasa', language);

    if (!mounted) return;

    setState(() {
      isEnglish = language == 'English';
      selectedCategory = isEnglish ? 'All' : 'Semua';
    });
  }

  void message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // LOGOUT
  Future<void> logout() async {
    await auth.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  String categoryName(dynamic item) {
    return (item['nama_kategori'] ?? item['nama'] ?? 'Kategori')
        .toString();
  }

  String menuCategory(dynamic item) {
    return (item['kategori'] ?? item['nama_kategori'] ?? 'Menu')
        .toString();
  }

  double number(dynamic value) {
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String price(dynamic value) {
    return 'Rp ${number(value).toStringAsFixed(0)}';
  }

  String imageUrl(dynamic image) {
    final path = image?.toString() ?? '';

    if (path.isEmpty || path.startsWith('http')) return path;

    final base = Api.baseUrl.replaceFirst(RegExp(r'/$'), '');
    final cleanPath = path.replaceFirst(RegExp(r'^/'), '');

    return '$base/$cleanPath';
  }

  List<dynamic> get filteredMenus {
    if (selectedCategory == 'Semua' || selectedCategory == 'All') {
      return menus;
    }

    return menus.where((menu) {
      return menuCategory(menu).toLowerCase() ==
          selectedCategory.toLowerCase();
    }).toList();
  }

  // TAMBAH DAN EDIT MENU
  Future<void> openMenu({dynamic menu}) async {
    if (!isAdmin) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddMenuPage(
          token: token,
          categories: categories,
          menu: menu,
        ),
      ),
    );

    if (result == true) {
      await loadData();
      message(tr('Menu berhasil disimpan!', 'Menu saved successfully!'));
    }
  }

  // HAPUS MENU
  Future<void> deleteMenu(dynamic menu) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Hapus Menu', 'Delete Menu')),
        content: Text(
          '${tr('Hapus', 'Delete')} ${menu['nama_menu']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Hapus', 'Delete')),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final base = Api.baseUrl.replaceFirst(RegExp(r'/$'), '');

      final response = await http.delete(
        Uri.parse('$base/api/menus/${menu['id']}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        await loadData();
        message(tr('Menu berhasil dihapus!', 'Menu deleted!'));
      } else {
        message('${tr('Gagal menghapus', 'Failed to delete')}: ${response.body}');
      }
    } catch (e) {
      message('${tr('Terjadi kesalahan', 'An error occurred')}: $e');
    }
  }

  // DETAIL MAKANAN
  void showDetail(dynamic menu) {
    final image = imageUrl(menu['gambar']);
    final stock = int.tryParse(menu['stok']?.toString() ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 190,
                  width: double.infinity,
                  child: image.isEmpty
                      ? const Center(child: Icon(Icons.fastfood, size: 60))
                      : Image.network(
                          image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Center(child: Icon(Icons.fastfood, size: 60)),
                        ),
                ),
              ),
              const SizedBox(height: 15),
              Text(
                menu['nama_menu']?.toString() ?? 'Menu',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                menu['deskripsi']?.toString() ??
                    tr('Tidak ada deskripsi.', 'No description.'),
              ),
              const SizedBox(height: 10),
              Text('${tr('Kategori', 'Category')}: ${menuCategory(menu)}'),
              Text('${tr('Harga', 'Price')}: ${price(menu['harga'])}'),
              Text('${tr('Stok', 'Stock')}: ${menu['stok'] ?? '-'}'),
              const SizedBox(height: 15),
              if (!isAdmin)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: stock != null && stock <= 0
                        ? null
                        : () {
                            addToCart(menu);
                            Navigator.pop(ctx);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF7625),
                      foregroundColor: Colors.white,
                    ),
                    child: Text(tr('Tambah ke Keranjang', 'Add to Cart')),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // TAMBAH KE KERANJANG
  void addToCart(dynamic menu) {
    final index = cart.indexWhere(
      (item) => item['menu']['id'].toString() == menu['id'].toString(),
    );

    final qty = index == -1 ? 0 : cart[index]['qty'] as int;
    final stock = int.tryParse(menu['stok']?.toString() ?? '');

    if (stock != null && stock >= 0 && qty >= stock) {
      message(tr('Stok tidak mencukupi!', 'Not enough stock!'));
      return;
    }

    setState(() {
      if (index == -1) {
        cart.add({'menu': menu, 'qty': 1});
      } else {
        cart[index]['qty'] = qty + 1;
      }
    });

    message(tr('Menu ditambahkan ke keranjang!', 'Added to cart!'));
  }

  // UBAH JUMLAH KERANJANG
  void updateQty(int index, int change, StateSetter updateModal) {
    final newQty = (cart[index]['qty'] as int) + change;

    if (newQty <= 0) {
      setState(() => cart.removeAt(index));
    } else {
      final menu = cart[index]['menu'];
      final stock = int.tryParse(menu['stok']?.toString() ?? '');

      if (stock != null && stock >= 0 && newQty > stock) {
        message(tr('Stok tidak mencukupi!', 'Not enough stock!'));
        return;
      }

      setState(() => cart[index]['qty'] = newQty);
    }

    updateModal(() {});
  }

  void removeCart(int index, StateSetter updateModal) {
    setState(() => cart.removeAt(index));
    updateModal(() {});
  }

  // TAMPILKAN KERANJANG
  void showCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, updateModal) => SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.75,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  tr('Keranjang Saya', 'My Cart'),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: cart.isEmpty
                      ? Center(child: Text(tr('Keranjang kosong', 'Your cart is empty')))
                      : ListView.builder(
                          itemCount: cart.length,
                          itemBuilder: (ctx, i) {
                            final item = cart[i];
                            final menu = item['menu'];
                            final qty = item['qty'] as int;

                            return ListTile(
                              title: Text(menu['nama_menu']?.toString() ?? 'Menu'),
                              subtitle: Text('${price(menu['harga'])} x $qty'),
                              leading: const Icon(Icons.fastfood),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () => updateQty(i, -1, updateModal),
                                    icon: const Icon(Icons.remove),
                                  ),
                                  Text('$qty'),
                                  IconButton(
                                    onPressed: () => updateQty(i, 1, updateModal),
                                    icon: const Icon(Icons.add),
                                  ),
                                  IconButton(
                                    onPressed: () => removeCart(i, updateModal),
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr('Total Pesanan', 'Order Total')),
                    Text(
                      price(total),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFF7625),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: cart.isEmpty ? null : () => checkout(sheetCtx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF7625),
                      foregroundColor: Colors.white,
                    ),
                    child: Text(tr('Checkout', 'Checkout')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // CHECKOUT DENGAN PILIHAN PEMBAYARAN
  Future<void> checkout(BuildContext sheetCtx) async {
    if (cart.isEmpty) return;

    String selectedMethod = 'Transfer Bank';

    final method = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, updateDialog) => AlertDialog(
          title: Text(tr('Pilih Pembayaran', 'Choose Payment')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${tr('Total pesanan', 'Order total')}: ${price(total)}'),
              const SizedBox(height: 10),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Transfer Bank (Dummy)', 'Bank Transfer (Demo)')),
                subtitle: Text(
                  tr('Pembayaran simulasi, tanpa uang sungguhan.', 'Demo payment. No real money is transferred.'),
                ),
                value: 'Transfer Bank',
                groupValue: selectedMethod,
                onChanged: (value) {
                  if (value != null) {
                    updateDialog(() => selectedMethod = value);
                  }
                },
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Cash / Tunai', 'Cash')),
                subtitle: Text(
                  tr('Bayar saat pesanan diterima.', 'Pay when the order arrives.'),
                ),
                value: 'Cash',
                groupValue: selectedMethod,
                onChanged: (value) {
                  if (value != null) {
                    updateDialog(() => selectedMethod = value);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Batal', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, selectedMethod),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF7625),
                foregroundColor: Colors.white,
              ),
              child: Text(tr('Buat Pesanan', 'Place Order')),
            ),
          ],
        ),
      ),
    );

    if (method == null || !mounted) return;

    final orderItems = cart.map((item) {
      return {
        'menu_id': item['menu']['id'],
        'jumlah': item['qty'],
      };
    }).toList();

    try {
      final result = await orderService.createOrder(
        token: token,
        metodePembayaran: method,
        items: orderItems,
      );

      if (!mounted) return;

      setState(() => cart.clear());
      Navigator.pop(sheetCtx);

      await loadData();

      final orderId = result['data'] is Map
          ? result['data']['order_id']
          : '-';

      if (method == 'Transfer Bank') {
        message(
          tr(
            'Pesanan #$orderId berhasil dibuat. Pembayaran Transfer Bank (dummy) berhasil disimulasikan.',
            'Order #$orderId created. Demo bank transfer payment simulated successfully.',
          ),
        );
      } else {
        message(
          tr(
            'Pesanan #$orderId berhasil dibuat. Silakan bayar saat pesanan diterima.',
            'Order #$orderId created. Please pay when the order arrives.',
          ),
        );
      }
    } catch (e) {
      message(
        '${tr('Checkout gagal', 'Checkout failed')}: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // BUKA RIWAYAT MEMBER
  void openOrderHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderHistoryPage(
          token: token,
          isEnglish: isEnglish,
        ),
      ),
    );
  }

  // BUKA PENDAPATAN ADMIN
  void openRevenue() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminRevenuePage(
          token: token,
          isEnglish: isEnglish,
        ),
      ),
    );
  }

  // HALAMAN HOME
  Widget buildHomeContent() {
    return SafeArea(
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(isAdmin ? 'WARMET ADMIN' : 'Hello, Welcome!'),
                              Text(
                                nama,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(role),
                            ],
                          ),
                        ),
                        if (!isAdmin)
                          IconButton(
                            onPressed: showCart,
                            icon: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                const Icon(Icons.shopping_cart_outlined, size: 28),
                                if (cartCount > 0)
                                  Positioned(
                                    right: -8,
                                    top: -8,
                                    child: CircleAvatar(
                                      radius: 9,
                                      backgroundColor: Colors.red,
                                      child: Text(
                                        '$cartCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFD18A), Color(0xFFFF7625)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isAdmin
                            ? tr('Kelola Menu WARMET', 'Manage WARMET Menu')
                            : tr('Temukan makanan favoritmu!', 'Find your favorite food!'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    Text(
                      tr('Kategori Makanan', 'Food Categories'),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          categoryChip(tr('Semua', 'All')),
                          ...categories.map(
                            (item) => categoryChip(categoryName(item)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      isAdmin
                          ? tr('Kelola Menu', 'Manage Menu')
                          : tr('Daftar Menu', 'Menu List'),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filteredMenus.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(25),
                          child: Text(
                            tr('Belum ada menu tersedia.', 'No menus available.'),
                          ),
                        ),
                      )
                    else
                      ...filteredMenus.map(menuCard),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
    );
  }

  // HALAMAN PROFILE
  Widget buildProfileContent() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                tr('Profile', 'Profile'),
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView(
                children: [
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 27,
                            backgroundColor: Color(0xFFFFE0C2),
                            child: Icon(
                              Icons.person,
                              color: Color(0xFFFF7625),
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nama,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(role, style: const TextStyle(color: Colors.grey)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: Icon(
                        isAdmin ? Icons.account_balance_wallet : Icons.history,
                        color: const Color(0xFFFF7625),
                      ),
                      title: Text(
                        isAdmin
                            ? tr('Pendapatan', 'Revenue')
                            : tr('Riwayat Pembelian', 'Purchase History'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        isAdmin
                            ? tr('Lihat pendapatan dan transaksi masuk.', 'View revenue and incoming orders.')
                            : tr('Lihat daftar makanan yang pernah dibeli.', 'View your previous purchases.'),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: isAdmin ? openRevenue : openOrderHistory,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(
                        Icons.language,
                        color: Color(0xFFFF7625),
                      ),
                      title: Text(tr('Bahasa', 'Language')),
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: isEnglish ? 'English' : 'Indonesia',
                          items: const [
                            DropdownMenuItem(
                              value: 'Indonesia',
                              child: Text('Indonesia'),
                            ),
                            DropdownMenuItem(
                              value: 'English',
                              child: Text('English'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) changeLanguage(value);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: logout,
                icon: const Icon(Icons.logout, color: Colors.red),
                label: Text(
                  tr('Logout', 'Log Out'),
                  style: const TextStyle(color: Colors.red),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F1),
      body: IndexedStack(
        index: selectedTab,
        children: [
          buildHomeContent(),
          buildProfileContent(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedTab,
        onTap: (index) => setState(() => selectedTab = index),
        selectedItemColor: const Color(0xFFFF7625),
        unselectedItemColor: Colors.grey,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            label: tr('Home', 'Home'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline),
            label: tr('Profile', 'Profile'),
          ),
        ],
      ),
      floatingActionButton: isAdmin && !loading && selectedTab == 0
          ? FloatingActionButton.extended(
              onPressed: () => openMenu(),
              backgroundColor: const Color(0xFFFF7625),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(tr('Tambah Makanan', 'Add Menu')),
            )
          : null,
    );
  }

  Widget categoryChip(String title) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ChoiceChip(
        label: Text(title),
        selected: selectedCategory == title,
        onSelected: (_) => setState(() => selectedCategory = title),
      ),
    );
  }

  Widget menuCard(dynamic menu) {
    final image = imageUrl(menu['gambar']);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => showDetail(menu),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  SizedBox(
                    width: 90,
                    height: 90,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: image.isEmpty
                          ? const Icon(Icons.fastfood, size: 40)
                          : Image.network(
                              image,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.fastfood),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          menu['nama_menu']?.toString() ?? 'Menu',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          menuCategory(menu),
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          price(menu['harga']),
                          style: const TextStyle(
                            color: Color(0xFFFF7625),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text('${tr('Stok', 'Stock')}: ${menu['stok'] ?? '-'}'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isAdmin)
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => openMenu(menu: menu),
                    child: Text(tr('Edit', 'Edit')),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => deleteMenu(menu),
                    child: Text(
                      tr('Hapus', 'Delete'),
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
