import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_theme.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';

/// Write a review for one delivered order item. Pops `true` on success.
class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({super.key, required this.target});
  final ReviewTarget target;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  static const _maxPhotos = 5;
  static const _maxBytes  = 5 * 1024 * 1024; // server limit per photo
  static const _labels = ['', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  final _comment = TextEditingController();
  final _picker  = ImagePicker();
  final List<XFile> _photos = [];
  int  _rating = 0;
  bool _sending = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  // Compression: image_picker re-encodes as JPEG at 80 % and max 1600 px.
  Future<void> _pick(ImageSource source) async {
    final left = _maxPhotos - _photos.length;
    if (left <= 0) return;
    try {
      final List<XFile> picked = source == ImageSource.camera
          ? [if (await _picker.pickImage(source: source, imageQuality: 80, maxWidth: 1600, maxHeight: 1600) case final f?) f]
          : await _picker.pickMultiImage(imageQuality: 80, maxWidth: 1600, maxHeight: 1600, limit: left);
      var tooBig = 0;
      final ok = <XFile>[];
      for (final f in picked.take(left)) {
        if (await f.length() > _maxBytes) {
          tooBig++;
        } else {
          ok.add(f);
        }
      }
      if (!mounted) return;
      setState(() => _photos.addAll(ok));
      if (tooBig > 0) showShopSnack(context, '$tooBig photo(s) are larger than 5 MB and were skipped.', error: true);
      if (picked.length > left) showShopSnack(context, 'You can add at most $_maxPhotos photos.');
    } catch (_) {
      if (mounted) {
        showShopSnack(context, 'Could not open the ${source == ImageSource.camera ? 'camera' : 'gallery'}. '
            'Please allow access in Settings.', error: true);
      }
    }
  }

  void _choosePhotoSource() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: ShopColors.violet),
            title: const Text('Take a photo', style: TextStyle(color: ShopColors.ink)),
            onTap: () { Navigator.pop(ctx); _pick(ImageSource.camera); },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: ShopColors.violet),
            title: const Text('Choose from gallery', style: TextStyle(color: ShopColors.ink)),
            onTap: () { Navigator.pop(ctx); _pick(ImageSource.gallery); },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Future<void> _submit() async {
    if (_sending || _rating == 0) return;
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      await ShoppingRepository.instance.createReview(
        orderItemId: widget.target.orderItemId,
        rating: _rating,
        comment: _comment.text,
        imagePaths: _photos.map((p) => p.path).toList(),
      );
      if (!mounted) return;
      showShopSnack(context, 'Thank you! Your review was posted.');
      context.pop(true);
    } on ShopException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      final first = e.fieldErrors.values.isNotEmpty ? e.fieldErrors.values.first : null;
      showShopSnack(context, first ?? e.message, error: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      showShopSnack(context, 'Could not post your review. Please try again.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.target;
    return ShopPage(
      appBar: shopAppBar(context, 'Write a Review'),
      bottomBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          child: ShopButton(
            label: _rating == 0 ? 'Choose a rating' : 'Submit Review',
            icon: Icons.send_rounded,
            loading: _sending,
            onTap: _rating == 0 || _sending ? null : _submit,
            height: 50,
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          // Product
          ShopCard(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(width: 64, height: 64,
                    child: ProductImage(url: t.imageUrl, fit: BoxFit.cover, cacheWidth: 64, iconSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.productName, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: ShopColors.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                  if (t.variantText.isNotEmpty)
                    Text(t.variantText, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: ShopColors.muted, fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),

          // Stars
          ShopCard(
            child: Column(children: [
              const Text('How would you rate this product?',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ShopColors.ink, fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i star${i == 1 ? '' : 's'}',
                      iconSize: 40,
                      onPressed: _sending ? null : () => setState(() => _rating = i),
                      icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: i <= _rating ? ShopColors.star : const Color(0xFFCFC8E3)),
                    ),
                ]),
              ),
              SizedBox(
                height: 20,
                child: Text(_rating == 0 ? 'Tap a star (required)' : _labels[_rating],
                    style: TextStyle(
                        color: _rating == 0 ? ShopColors.muted : ShopColors.violet,
                        fontSize: 13.5, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          const SizedBox(height: 14),

          // Comment
          ShopCard(
            child: TextField(
              controller: _comment,
              enabled: !_sending,
              maxLength: 500,
              minLines: 4,
              maxLines: 8,
              style: shopInputStyle,
              textCapitalization: TextCapitalization.sentences,
              decoration: shopFieldDecoration(
                hint: 'What did you like or not like? (optional)',
                label: 'Your review',
              ).copyWith(counterStyle: const TextStyle(color: ShopColors.muted, fontSize: 12)),
            ),
          ),
          const SizedBox(height: 14),

          // Photos
          ShopCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(
                  child: Text('Add photos (optional)',
                      style: TextStyle(color: ShopColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                ),
                Text('${_photos.length}/$_maxPhotos',
                    style: const TextStyle(color: ShopColors.muted, fontSize: 13)),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (var i = 0; i < _photos.length; i++)
                  _PhotoThumb(
                    file: File(_photos[i].path),
                    onRemove: _sending ? null : () => setState(() => _photos.removeAt(i)),
                  ),
                if (_photos.length < _maxPhotos)
                  InkWell(
                    onTap: _sending ? null : _choosePhotoSource,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 76, height: 76,
                      decoration: BoxDecoration(
                        color: ShopColors.lilac,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ShopColors.violet.withValues(alpha: 0.35)),
                      ),
                      child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.add_a_photo_outlined, color: ShopColors.violet),
                        SizedBox(height: 4),
                        Text('Add', style: TextStyle(color: ShopColors.violet, fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
              ]),
              const SizedBox(height: 8),
              const Text('JPG, PNG or WebP · up to 5 photos · max 5 MB each',
                  style: TextStyle(color: ShopColors.muted, fontSize: 11.5)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.file, required this.onRemove});
  final File file;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76, height: 76,
      child: Stack(clipBehavior: Clip.none, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(file, width: 76, height: 76, fit: BoxFit.cover, cacheWidth: 228,
              errorBuilder: (_, __, ___) => const ColoredBox(color: ShopColors.lilac)),
        ),
        Positioned(
          top: -6, right: -6,
          child: InkWell(
            onTap: onRemove,
            customBorder: const CircleBorder(),
            child: Container(
              width: 24, height: 24,
              decoration: BoxDecoration(
                color: ShopColors.red, shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 14),
            ),
          ),
        ),
      ]),
    );
  }
}
