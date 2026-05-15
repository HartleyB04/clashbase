import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/services/storage_service.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/utils/constants.dart';
import 'package:clash_app/utils/validators.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// A unified form screen for both submitting new bases and editing existing ones.
///
/// When [existingBase] is null the screen is in **create mode**:
/// - All fields start empty
/// - An image is required
/// - On submit a new [Base] document is created in Firestore
///
/// When [existingBase] is provided the screen is in **edit mode**:
/// - Fields are pre-filled from the existing base
/// - Image is optional (existing image is kept if no new one is picked)
/// - On submit only changed fields are written via [BaseState.updateBase]
class SubmitBaseScreen extends StatefulWidget {
  const SubmitBaseScreen({super.key, this.existingBase});

  /// When non-null the screen operates in edit mode.
  final Base? existingBase;

  bool get isEditMode => existingBase != null;

  @override
  State<SubmitBaseScreen> createState() => _SubmitBaseScreenState();
}

class _SubmitBaseScreenState extends State<SubmitBaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _linkController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagController = TextEditingController();
  final _clanCastleController = TextEditingController();
  final _storageService = StorageService();
  final _imagePicker = ImagePicker();

  File? _selectedImage;
  bool _isSubmitting = false;
  int? _detectedTownHall;
  BaseType _selectedType = BaseType.war;
  VillageType _detectedVillage = VillageType.home;
  final List<String> _tags = [];

  bool get _isEditMode => widget.isEditMode;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) _prefillFromExisting();
  }

  /// Pre-fills all form fields from [widget.existingBase].
  void _prefillFromExisting() {
    final base = widget.existingBase!;
    _titleController.text = base.title;
    _linkController.text = base.copyLink;
    _descriptionController.text = base.description ?? '';
    _clanCastleController.text = base.clanCastle ?? '';
    _selectedType = base.baseType;
    _detectedTownHall = base.townHallLevel;
    _detectedVillage = base.villageType;
    _tags.addAll(base.tags);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _linkController.dispose();
    _descriptionController.dispose();
    _tagController.dispose();
    _clanCastleController.dispose();
    super.dispose();
  }

  /// Listens to link field changes to auto-detect town hall level.
  void _onLinkChanged(String value) {
    final detectedTH = Validators.parseTownHallLevel(value);
    final detectedVillage = Validators.parseVillageType(value);
    setState(() {
      _detectedTownHall = detectedTH;
      _detectedVillage = detectedVillage;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (picked == null) return;
      setState(() => _selectedImage = File(picked.path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not access camera or gallery.')),
      );
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _addTag(String tag) {
    final cleaned = tag.trim().toLowerCase();
    if (cleaned.isEmpty) return;
    if (_tags.contains(cleaned)) return;
    if (_tags.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 5 tags allowed.')),
      );
      return;
    }
    setState(() {
      _tags.add(cleaned);
      _tagController.clear();
    });
  }

  void _removeTag(String tag) => setState(() => _tags.remove(tag));

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // In create mode an image is required.
    // In edit mode it is optional — existing image is kept.
    if (!_isEditMode) {
      final imageError = Validators.imageFile(_selectedImage);
      if (imageError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(imageError),
            backgroundColor: AppColours.error,
          ),
        );
        return;
      }
    }

    if (_detectedTownHall == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not detect Town Hall level from link. '
            'Check the link is correct.',
          ),
          backgroundColor: AppColours.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    // Capture context-dependent objects before any await.
    final authState = context.read<AuthState>();
    final baseState = context.read<BaseState>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    try {
      String? error;

      if (_isEditMode) {
        error = await _submitEdit(baseState, messenger);
      } else {
        error = await _submitCreate(authState, baseState);
      }

      if (!mounted) return;

      if (error != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppColours.error,
          ),
        );
        return;
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Base updated successfully!'
                : 'Base submitted successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      // In edit mode go back to the detail screen.
      // In create mode go home.
      if (_isEditMode) {
        router.pop();
      } else {
        router.go('/home');
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed: ${e.toString()}'),
          backgroundColor: AppColours.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Handles the create flow — uploads image then writes new Firestore doc.
  Future<String?> _submitCreate(
    AuthState authState,
    BaseState baseState,
  ) async {
    final user = authState.currentUser!;
    final imageUrl = await _storageService.uploadBaseImage(_selectedImage!);
    if (!mounted) return 'Upload cancelled.';

    final base = Base(
      baseId: const Uuid().v4(),
      authorId: user.uid,
      authorName: user.displayName,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      clanCastle: _detectedVillage == VillageType.home &&
              _clanCastleController.text.trim().isNotEmpty
          ? _clanCastleController.text.trim()
          : null,
      townHallLevel: _detectedTownHall!,
      villageType: _detectedVillage,
      baseType: _selectedType,
      imageUrl: imageUrl,
      copyLink: _linkController.text.trim(),
      upvoteCount: 0,
      saveCount: 0,
      tags: _tags,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return baseState.submitBase(base);
  }

  /// Handles the edit flow — optionally uploads new image then updates
  /// only changed fields in Firestore.
  Future<String?> _submitEdit(
    BaseState baseState,
    ScaffoldMessengerState messenger,
  ) async {
    final existing = widget.existingBase!;

    // Upload new image if one was selected, otherwise keep existing URL.
    String imageUrl = existing.imageUrl;
    if (_selectedImage != null) {
      imageUrl = await _storageService.uploadBaseImage(_selectedImage!);
      if (!mounted) return 'Upload cancelled.';
    }

    final updates = <String, dynamic>{
      'title': _titleController.text.trim(),
      'baseType': _selectedType.name,
      'description': _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      'clanCastle': _detectedVillage == VillageType.home &&
              _clanCastleController.text.trim().isNotEmpty
          ? _clanCastleController.text.trim()
          : null,
      'tags': _tags,
      'imageUrl': imageUrl,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    };

    return baseState.updateBase(existing.baseId, updates);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit base' : 'Submit base'),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildImagePicker(),
                  const SizedBox(height: 20),
                  // In edit mode the link field is read-only since TH level
                  // and village type are already determined.
                  _isEditMode
                      ? _buildReadOnlyLinkField()
                      : _buildLinkField(),
                  const SizedBox(height: 12),
                  _buildTownHallIndicator(),
                  const SizedBox(height: 16),
                  _buildTitleField(),
                  const SizedBox(height: 16),
                  _buildBaseTypeDropdown(),
                  const SizedBox(height: 16),
                  _buildDescriptionField(),
                  const SizedBox(height: 16),
                  _buildClanCastleField(),
                  const SizedBox(height: 16),
                  _buildTagsField(),
                  const SizedBox(height: 32),
                  _buildSubmitButton(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          if (_isSubmitting) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _showImageSourceSheet,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: _selectedImage != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  _selectedImage!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              )
            : _isEditMode && widget.existingBase!.imageUrl.isNotEmpty
                // In edit mode show the existing image as a preview.
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          widget.existingBase!.imageUrl,
                          fit: BoxFit.cover,
                        ),
                        Container(
                          color: Colors.black26,
                          child: const Center(
                            child: Icon(
                              Icons.edit_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                          size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      Text(
                        'Add base screenshot',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to choose from camera or gallery',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade400),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildLinkField() {
    return TextFormField(
      controller: _linkController,
      onChanged: _onLinkChanged,
      decoration: const InputDecoration(
        labelText: 'Base link',
        hintText:
            'https://link.clashofclans.com/en/?action=OpenLayout&id=...',
        prefixIcon: Icon(Icons.link),
        helperText: 'Copy from in-game → Share → Copy Link',
      ),
      validator: Validators.cocLink,
      keyboardType: TextInputType.url,
    );
  }

  /// Read-only link display in edit mode — the link cannot be changed
  /// since it determines TH level and village type.
  Widget _buildReadOnlyLinkField() {
    return TextFormField(
      controller: _linkController,
      readOnly: true,
      decoration: InputDecoration(
        labelText: 'Base link (cannot be changed)',
        prefixIcon: const Icon(Icons.link),
        filled: true,
        fillColor: Colors.grey.shade200,
      ),
    );
  }

  Widget _buildTownHallIndicator() {
    if (_detectedTownHall == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: townHallColour(_detectedTownHall!).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: townHallColour(_detectedTownHall!).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle,
              color: townHallColour(_detectedTownHall!), size: 18),
          const SizedBox(width: 8),
          Text(
            'TH$_detectedTownHall · ${_detectedVillage.label} detected',
            style: TextStyle(
              color: townHallColour(_detectedTownHall!),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleField() {
    return TextFormField(
      controller: _titleController,
      decoration: const InputDecoration(
        labelText: 'Base title',
        hintText: 'e.g. Anti 3-star War Base',
        prefixIcon: Icon(Icons.title),
      ),
      validator: Validators.title,
      maxLength: 60,
    );
  }

  Widget _buildBaseTypeDropdown() {
    return DropdownButtonFormField<BaseType>(
      initialValue: _selectedType,
      decoration: const InputDecoration(
        labelText: 'Base type',
        prefixIcon: Icon(Icons.shield_outlined),
      ),
      items: BaseType.values
          .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
          .toList(),
      onChanged: (v) => setState(() => _selectedType = v!),
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      controller: _descriptionController,
      maxLines: 3,
      maxLength: 300,
      decoration: const InputDecoration(
        labelText: 'Description (optional)',
        hintText: 'Describe your base strategy...',
        prefixIcon: Icon(Icons.description_outlined),
        alignLabelWithHint: true,
      ),
    );
  }

  Widget _buildClanCastleField() {
    if (_detectedVillage != VillageType.home) return const SizedBox.shrink();
    return TextFormField(
      controller: _clanCastleController,
      maxLines: 2,
      maxLength: 150,
      decoration: const InputDecoration(
        labelText: 'Clan Castle troops (optional)',
        hintText: 'e.g. Dragon, Balloons x10, Rage Spell',
        prefixIcon: Icon(Icons.castle_outlined),
        alignLabelWithHint: true,
        helperText: 'Only shown for Home Village bases',
      ),
    );
  }

  Widget _buildTagsField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _tagController,
          decoration: InputDecoration(
            labelText: 'Tags (optional, max 5)',
            hintText: 'e.g. anti-3star',
            prefixIcon: const Icon(Icons.tag),
            suffixIcon: IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _addTag(_tagController.text),
            ),
          ),
          onFieldSubmitted: _addTag,
        ),
        if (_tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: _tags
                .map(
                  (tag) => Chip(
                    label: Text(tag),
                    onDeleted: () => _removeTag(tag),
                    deleteIcon: const Icon(Icons.close, size: 16),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton.icon(
      onPressed: _isSubmitting ? null : _submit,
      icon: Icon(_isEditMode ? Icons.save_rounded : Icons.upload_rounded),
      label: Text(_isEditMode ? 'Save changes' : 'Submit base'),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black45,
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(_isEditMode ? 'Saving changes...' : 'Uploading base...'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}