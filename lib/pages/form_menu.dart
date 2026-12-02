
import 'package:flutter/material.dart';

class FormMenuPage extends StatefulWidget {
  final Map<String, dynamic>? menu;

  const FormMenuPage({
    super.key,
    this.menu,
  });

  @override
  State<FormMenuPage> createState() => _FormMenuPageState();
}

class _FormMenuPageState extends State<FormMenuPage> {
  final namaController = TextEditingController();
  final deskripsiController = TextEditingController();
  final hargaController = TextEditingController();
  final stokController = TextEditingController();
  final gambarController = TextEditingController();

  final List<String> categories = [
    'Makanan',
    'Minuman',
    'Cemilan',
  ];

  String selectedCategory = 'Makanan';

  bool get isEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();

    if (isEdit) {
      namaController.text = widget.menu!['nama'].toString();
      deskripsiController.text =
          widget.menu!['deskripsi'].toString();
      hargaController.text = widget.menu!['harga'].toString();
      stokController.text = widget.menu!['stok'].toString();
      gambarController.text = widget.menu!['gambar'].toString();

      selectedCategory = widget.menu!['kategori'];
    } else {
      gambarController.text =
          'https://picsum.photos/seed/warmet/500/300';
    }
  }

  @override
  void dispose() {
    namaController.dispose();
    deskripsiController.dispose();
    hargaController.dispose();
    stokController.dispose();
    gambarController.dispose();
    super.dispose();
  }

  void saveMenu() {
    final nama = namaController.text.trim();
    final deskripsi = deskripsiController.text.trim();
    final harga = int.tryParse(hargaController.text);
    final stok = int.tryParse(stokController.text);
    final gambar = gambarController.text.trim();

    if (nama.isEmpty ||
        deskripsi.isEmpty ||
        hargaController.text.isEmpty ||
        stokController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua kolom wajib diisi'),
        ),
      );
      return;
    }

    if (harga == null || harga <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harga harus berupa angka lebih dari 0'),
        ),
      );
      return;
    }

    if (stok == null || stok < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok harus berupa angka minimal 0'),
        ),
      );
      return;
    }

    Navigator.pop(context, {
      'nama': nama,
      'kategori': selectedCategory,
      'deskripsi': deskripsi,
      'harga': harga,
      'stok': stok,
      'gambar': gambar.isEmpty
          ? 'https://picsum.photos/seed/warmet/500/300'
          : gambar,
    });
  }

  InputDecoration inputStyle(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isEdit ? 'Edit Menu' : 'Tambah Menu',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nama Menu',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: namaController,
              decoration: inputStyle(
                'Contoh: Nasi Goreng',
                Icons.restaurant,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Kategori',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: selectedCategory,
              decoration: inputStyle(
                'Pilih kategori',
                Icons.category_outlined,
              ),
              items: categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedCategory = value;
                  });
                }
              },
            ),

            const SizedBox(height: 20),

            const Text(
              'Deskripsi',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: deskripsiController,
              maxLines: 3,
              decoration: inputStyle(
                'Masukkan deskripsi menu',
                Icons.description_outlined,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Harga',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: hargaController,
              keyboardType: TextInputType.number,
              decoration: inputStyle(
                'Contoh: 15000',
                Icons.payments_outlined,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Stok',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: stokController,
              keyboardType: TextInputType.number,
              decoration: inputStyle(
                'Contoh: 10',
                Icons.inventory_2_outlined,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'URL Gambar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: gambarController,
              decoration: inputStyle(
                'Masukkan URL gambar',
                Icons.image_outlined,
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: saveMenu,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isEdit ? 'SIMPAN PERUBAHAN' : 'TAMBAH MENU',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
