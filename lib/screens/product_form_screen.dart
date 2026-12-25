import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';
import '../widgets/product_image.dart';

/// Form tambah/ubah produk.
/// [product] null berarti tambah produk baru.
/// Halaman ditutup dengan nilai `true` bila produk tersimpan.
class ProductFormScreen extends StatefulWidget {
  final Product? product;

  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  static const _categorySuggestions = ['Segi Empat', 'Pashmina', 'Bergo'];

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name = TextEditingController(
    text: widget.product?.name,
  );
  late final TextEditingController _category = TextEditingController(
    text: widget.product?.category,
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.product != null ? '${widget.product!.price}' : '',
  );
  late final TextEditingController _originalPrice = TextEditingController(
    text: widget.product?.originalPrice?.toString() ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.product?.description,
  );
  late final TextEditingController _colors = TextEditingController(
    text: widget.product?.colors.join(', '),
  );
  late final TextEditingController _imageLink = TextEditingController(
    text: _isNetwork(widget.product?.imageUrl) ? widget.product!.imageUrl : '',
  );

  late String _assetImage = _isNetwork(widget.product?.imageUrl)
      ? ''
      : widget.product?.imageUrl ?? '';
  late bool _isNew = widget.product?.isNew ?? false;
  List<String> _imageOptions = [];
  bool _isSaving = false;

  bool get _isEdit => widget.product != null;

  static bool _isNetwork(String? url) =>
      url != null && (url.startsWith('http://') || url.startsWith('https://'));

  /// Gambar yang akan disimpan: tautan (bila diisi) atau asset terpilih.
  String get _imageUrl {
    final link = _imageLink.text.trim();
    return link.isNotEmpty ? link : _assetImage;
  }

  @override
  void initState() {
    super.initState();
    _loadImageOptions();
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _price.dispose();
    _originalPrice.dispose();
    _description.dispose();
    _colors.dispose();
    _imageLink.dispose();
    super.dispose();
  }

  /// Ambil daftar gambar produk yang tersedia di bundle assets/images/.
  Future<void> _loadImageOptions() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final images =
          manifest
              .listAssets()
              .where(
                (asset) =>
                    asset.startsWith('assets/images/') &&
                    !asset.contains('/logo') &&
                    RegExp(r'\.(jpg|jpeg|png|webp)$').hasMatch(asset),
              )
              .toList()
            ..sort();
      if (!mounted) return;
      setState(() {
        _imageOptions = images;
        if (_assetImage.isEmpty &&
            _imageLink.text.isEmpty &&
            images.isNotEmpty) {
          _assetImage = images.first;
        }
      });
    } catch (_) {
      // Manifest tidak tersedia (mis. di lingkungan tertentu) — abaikan.
    }
  }

  List<String> _parseColors() {
    final result = <String>[];
    for (final part in _colors.text.split(',')) {
      final name = part.trim();
      if (name.isEmpty) continue;
      final normalized = name[0].toUpperCase() + name.substring(1);
      if (!result.any((c) => c.toLowerCase() == normalized.toLowerCase())) {
        result.add(normalized);
      }
    }
    return result;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final repository = ProductRepository.instance;
    final product = Product(
      id: widget.product?.id ?? repository.nextId(),
      name: _name.text.trim(),
      imageUrl: _imageUrl,
      price: int.parse(_price.text.trim()),
      originalPrice: int.tryParse(_originalPrice.text.trim()),
      category: _category.text.trim(),
      description: _description.text.trim(),
      colors: _parseColors(),
      isNew: _isNew,
    );

    try {
      if (_isEdit) {
        await repository.update(product);
      } else {
        await repository.add(product);
      }
    } on ProductSaveException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showAppSnack(context, error.message, icon: Icons.error_outline);
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Produk' : 'Tambah Produk')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pratinjau gambar
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ProductImage(
                  imageUrl: _imageUrl,
                  productName: _name.text.isEmpty ? 'Produk' : _name.text,
                  height: 180,
                ),
              ),
              const SizedBox(height: 12),

              // Pilihan gambar bawaan
              if (_imageOptions.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _imageOptions.contains(_assetImage)
                      ? _assetImage
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Gambar produk',
                    prefixIcon: Icon(Icons.image_outlined),
                  ),
                  items: _imageOptions
                      .map(
                        (path) => DropdownMenuItem(
                          value: path,
                          child: Text(
                            path.split('/').last,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _assetImage = value);
                  },
                ),
              const SizedBox(height: 12),

              _label('Informasi produk'),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama produk'),
                onChanged: (_) => setState(() {}),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama produk wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _category,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Kategori (mis. Pashmina)',
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final suggestion in _categorySuggestions)
                    ActionChip(
                      label: Text(suggestion),
                      onPressed: () =>
                          setState(() => _category.text = suggestion),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Harga (Rp)',
                      ),
                      validator: (value) {
                        final price = int.tryParse(value?.trim() ?? '');
                        if (value == null || value.trim().isEmpty) {
                          return 'Harga wajib diisi';
                        }
                        if (price == null || price <= 0) {
                          return 'Harga tidak valid';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _originalPrice,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Harga coret',
                        hintText: 'opsional',
                      ),
                      validator: (value) {
                        final original = int.tryParse(value?.trim() ?? '');
                        final price = int.tryParse(_price.text.trim());
                        if (original == null || price == null) return null;
                        if (original <= price) {
                          return 'Harus > harga jual';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                minLines: 3,
                maxLines: 5,
                maxLength: 400,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 4),
              TextFormField(
                controller: _colors,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Warna tersedia',
                  hintText: 'pisahkan dengan koma, mis. Mocca, Hitam',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _imageLink,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Link gambar (opsional)',
                  hintText: 'https://...',
                  prefixIcon: Icon(Icons.link),
                ),
                onChanged: (_) => setState(() {}),
                validator: (value) {
                  final link = value?.trim() ?? '';
                  if (link.isEmpty || _isNetwork(link)) return null;
                  return 'Link harus diawali http:// atau https://';
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                value: _isNew,
                onChanged: (value) => setState(() => _isNew = value),
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.roseDark,
                title: Text(
                  'Tandai sebagai koleksi baru',
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
                subtitle: Text(
                  'Muncul di bagian Koleksi Terbaru dengan label BARU',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEdit ? 'Simpan Perubahan' : 'Tambah Produk'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(text, style: AppText.brand(size: 17, color: AppColors.ink)),
    );
  }
}
