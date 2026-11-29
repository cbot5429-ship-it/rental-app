import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../main.dart' show supabase;
import '../providers/service_providers.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

class AddPropertyScreen extends ConsumerStatefulWidget {
  const AddPropertyScreen({super.key});
  @override
  ConsumerState<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends ConsumerState<AddPropertyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _bedsCtrl = TextEditingController();
  final _bathsCtrl = TextEditingController();

  String? _type;
  String? _furnishing;
  String? _listingType = 'rent';
  final List<XFile> _images = [];
  bool _loading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _cityCtrl.dispose();
    _pincodeCtrl.dispose();
    _priceCtrl.dispose();
    _bedsCtrl.dispose();
    _bathsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picked = await ref.read(imageServiceProvider).pickMultiple();
    if (picked.isNotEmpty && mounted) {
      setState(() => _images.addAll(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_images.isEmpty) {
      showErrorSnack(context, 'Please add at least one photo');
      return;
    }

    setState(() => _loading = true);
    try {
      final uid = AuthSession.requireId();
      final imageUrls = await ref
          .read(imageServiceProvider)
          .uploadAll(_images, uid);

      await supabase.from('properties').insert({
        'owner_id': uid,
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'pincode': _pincodeCtrl.text.trim(),
        'price_per_month': double.parse(_priceCtrl.text.trim()),
        'bedrooms': int.parse(_bedsCtrl.text.trim()),
        'bathrooms': int.parse(_bathsCtrl.text.trim()),
        'property_type': _type,
        'furnishing': _furnishing,
        'listing_type': _listingType,
        'images': imageUrls,
        'is_available': true,
      });

      if (mounted) context.go('/home?listed=1');
    } catch (_) {
      if (mounted) showErrorSnack(context, 'Could not publish the listing');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('List Your Property'),
      ),
      body: AppContent(
        maxWidth: 720,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionHeader(
                  title: 'Photos',
                  subtitle: 'The first photo becomes the cover image.',
                ),
                SizedBox(
                  height: 104,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ..._images.map(
                        (file) => Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: FutureBuilder<Uint8List>(
                            future: file.readAsBytes(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const SizedBox(width: 104);
                              }
                              return ClipRRect(
                                borderRadius: AppRadius.rMd,
                                child: Image.memory(
                                  snapshot.data!,
                                  width: 104,
                                  height: 104,
                                  fit: BoxFit.cover,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _pickImages,
                        borderRadius: AppRadius.rMd,
                        child: Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: AppRadius.rMd,
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Icon(
                            Icons.add_a_photo_outlined,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const AppSectionHeader(title: 'Listing details'),
                DropdownButtonFormField<String>(
                  initialValue: _listingType,
                  decoration: const InputDecoration(labelText: 'Listing Type'),
                  items: const [
                    DropdownMenuItem(
                      value: 'buy',
                      child: Text('For Sale (Buy)'),
                    ),
                    DropdownMenuItem(value: 'rent', child: Text('For Rent')),
                    DropdownMenuItem(
                      value: 'commercial',
                      child: Text('Commercial'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _listingType = v),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _titleCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: FormValidators.required,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _cityCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'City / Locality',
                        ),
                        validator: FormValidators.required,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _pincodeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Pincode'),
                        validator: (v) => FormValidators.combine([
                          FormValidators.required,
                          FormValidators.pincode,
                        ], v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Price (₹)',
                        ),
                        validator: (v) => FormValidators.combine([
                          FormValidators.required,
                          FormValidators.numeric,
                        ], v),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _bedsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Beds'),
                        validator: (v) => FormValidators.combine([
                          FormValidators.required,
                          FormValidators.integer,
                        ], v),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _bathsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Baths'),
                        validator: (v) => FormValidators.combine([
                          FormValidators.required,
                          FormValidators.integer,
                        ], v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _type,
                        decoration: const InputDecoration(
                          labelText: 'Property Type',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Apartment',
                            child: Text('Apartment'),
                          ),
                          DropdownMenuItem(
                            value: 'Gated Society',
                            child: Text('Gated Society'),
                          ),
                          DropdownMenuItem(
                            value: 'Gated Community Villa',
                            child: Text('Gated Community Villa'),
                          ),
                          DropdownMenuItem(
                            value: 'Independent House/Villa',
                            child: Text('Independent House/Villa'),
                          ),
                        ],
                        onChanged: (v) => setState(() => _type = v),
                        validator: FormValidators.required,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _furnishing,
                        decoration: const InputDecoration(
                          labelText: 'Furnishing',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Furnished',
                            child: Text('Furnished'),
                          ),
                          DropdownMenuItem(
                            value: 'Semi-Furnished',
                            child: Text('Semi-Furnished'),
                          ),
                          DropdownMenuItem(
                            value: 'Unfurnished',
                            child: Text('Unfurnished'),
                          ),
                        ],
                        onChanged: (v) => setState(() => _furnishing = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    alignLabelWithHint: true,
                  ),
                  validator: FormValidators.required,
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Text('Publish Listing'),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
