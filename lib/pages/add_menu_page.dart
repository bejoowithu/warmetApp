import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api.dart';
import '../services/category_service.dart';

class AddMenuPage extends StatefulWidget {
  final String token;
  final List<dynamic> categories;
  final dynamic menu;

  const AddMenuPage({
    super.key,
    required this.token,
    required this.categories,
    this.menu,
  });

  @override
  State<AddMenuPage> createState() => _AddMenuPageState();
}

class _AddMenuPageState extends State<AddMenuPage> {
  final formKey = GlobalKey<FormState>();
  final categoryService = CategoryService();

  final nama = TextEditingController();
  final deskripsi = TextEditingController();
  final harga = TextEditingController();
  final stok = TextEditingController();

  List<dynamic> categories = [];

  int? categoryId;
  XFile? gambar;
  bool loading = false;
  bool loadingCategory = true;

  bool get isEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();

    categories = widget.categories;

    if (isEdit) {
      nama.text = widget.menu['nama_menu']?.toString() ?? '';
      deskripsi.text = widget.menu['deskripsi']?.toString() ?? '';
      harga.text = widget.menu['harga']?.toString() ?? '';
      stok.text = widget.menu['stok']?.toString() ?? '';

      categoryId = int.tryParse(
        widget.menu['category_id']?.toString() ?? '',
      );
    }

    loadCategories();
  }

  @override
  void dispose() {
    nama.dispose();
    deskripsi.dispose();
    harga.dispose();
    stok.dispose();
    super.dispose();
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  String getCategoryName(dynamic item) {
    return (item['nama_kategori'] ??
            item['nama'] ??
            'Kategori')
        .toString();
  }

  int? getCategoryId(dynamic item) {
    return int.tryParse(item['id']?.toString() ?? '');
  }

  // AMBIL KATEGORI MENGGUNAKAN SERVICE HOME PAGE
  Future<void> loadCategories() async {
    try {
      final result =
          await categoryService.getCategories(widget.token);

      if (!mounted) return;

      setState(() {
        if (result.isNotEmpty) {
          categories = result;
        }

        if (!categories.any(
          (item) => getCategoryId(item) == categoryId,
        )) {
          categoryId = categories.isNotEmpty
              ? getCategoryId(categories.first)
              : null;
        }

        loadingCategory = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loadingCategory = false;
      });

      showMessage('Gagal memuat kategori: $e');
    }
  }

  // PILIH GAMBAR
  Future<void> pickImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) return;

      if (await image.length() > 2 * 1024 * 1024) {
        showMessage('Ukuran gambar maksimal 2 MB.');
        return;
      }

      setState(() => gambar = image);
    } catch (e) {
      showMessage('Gagal memilih gambar: $e');
    }
  }

  // SIMPAN MENU
  Future<void> saveMenu() async {
    if (!formKey.currentState!.validate()) return;

    if (categoryId == null) {
      showMessage('Pilih kategori terlebih dahulu.');
      return;
    }

    setState(() => loading = true);

    try {
      final baseUrl = Api.baseUrl.replaceFirst(
        RegExp(r'/$'),
        '',
      );

      final url = isEdit
          ? '$baseUrl/api/menus/${widget.menu['id']}'
          : '$baseUrl/api/menus';

      final request = http.MultipartRequest(
        isEdit ? 'PUT' : 'POST',
        Uri.parse(url),
      );

      request.headers['Authorization'] =
          'Bearer ${widget.token}';

      request.fields.addAll({
        'category_id': categoryId.toString(),
        'nama_menu': nama.text.trim(),
        'deskripsi': deskripsi.text.trim(),
        'harga': harga.text.trim(),
        'stok': stok.text.trim(),
      });

      // UPLOAD GAMBAR MELALUI MULTER
      if (gambar != null) {
        final extension = gambar!.name.split('.').last.toLowerCase();

        final mimeType = {
          'jpg': MediaType('image', 'jpeg'),
          'jpeg': MediaType('image', 'jpeg'),
          'png': MediaType('image', 'png'),
          'webp': MediaType('image', 'webp'),
        }[extension];

        if (mimeType == null) {
          showMessage('Format gambar harus JPG, PNG, atau WEBP.');
          return;
        }

        request.files.add(
          await http.MultipartFile.fromPath(
            'gambar',
            gambar!.path,
            contentType: mimeType,
          ),
        );
      }

      final result = await request.send();
      final response = await http.Response.fromStream(result);

      if (!mounted) return;

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        Navigator.pop(context, true);
      } else {
        String errorMessage = response.body;

        try {
          final data = jsonDecode(response.body);
          if (data is Map) {
            errorMessage = (data['message'] ??
                    data['error'] ??
                    response.body)
                .toString();
          }
        } catch (_) {}

        showMessage(
          'Gagal (${response.statusCode}): $errorMessage',
        );
      }
    } catch (e) {
      showMessage('Terjadi kesalahan: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Widget textInput(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType keyboard = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return '$label wajib diisi';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F1),
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Menu' : 'Tambah Makanan'),
        backgroundColor: const Color(0xFFFF7625),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              textInput('Nama Makanan', nama),

              const SizedBox(height: 20),

              // KATEGORI
              const Text(
                'Pilih Kategori',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              if (loadingCategory)
                const Center(
                  child: CircularProgressIndicator(),
                )
              else if (categories.isEmpty)
                const Text(
                  'Kategori belum ditemukan di database.',
                  style: TextStyle(color: Colors.red),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((item) {
                    final id = getCategoryId(item);

                    if (id == null) {
                      return const SizedBox.shrink();
                    }

                    return ChoiceChip(
                      label: Text(getCategoryName(item)),
                      selected: categoryId == id,
                      selectedColor: const Color(0xFFFFD18A),
                      onSelected: loading
                          ? null
                          : (_) {
                              setState(() {
                                categoryId = id;
                              });
                            },
                    );
                  }).toList(),
                ),

              const SizedBox(height: 20),

              textInput(
                'Deskripsi',
                deskripsi,
                maxLines: 3,
              ),

              const SizedBox(height: 15),

              textInput(
                'Harga',
                harga,
                keyboard: TextInputType.number,
              ),

              const SizedBox(height: 15),

              textInput(
                'Stok',
                stok,
                keyboard: TextInputType.number,
              ),

              const SizedBox(height: 20),

              // GAMBAR
              const Text(
                'Foto Makanan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              InkWell(
                onTap: loading ? null : pickImage,
                child: Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE8CF),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: gambar == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo,
                              size: 40,
                              color: Colors.orange,
                            ),
                            SizedBox(height: 10),
                            Text('Pilih Foto Makanan'),
                          ],
                        )
                      : FutureBuilder(
                          future: gambar!.readAsBytes(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            return ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.memory(
                                snapshot.data!,
                                fit: BoxFit.cover,
                              ),
                            );
                          },
                        ),
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: loading ||
                          loadingCategory ||
                          categories.isEmpty
                      ? null
                      : saveMenu,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF7625),
                    foregroundColor: Colors.white,
                  ),
                  child: loading
                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      : Text(
                          isEdit ? 'Simpan Perubahan' : 'Simpan Menu',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}