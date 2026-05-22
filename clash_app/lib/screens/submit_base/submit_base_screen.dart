import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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

class SubmitBaseScreen extends StatefulWidget {
  const SubmitBaseScreen({super.key, this.existingBase});

  /// When non-null, the screen operates in edit mode.
  final Base? existingBase;

  /// Notifier so the nav bar can check for unsaved changes before switching tabs.
  static final dirtyNotifier = ValueNotifier<bool>(false);

  @override
  State<SubmitBaseScreen> createState() => _SubmitBaseScreenState();
}

class _SubmitBaseScreenState extends State<SubmitBaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _linkController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagController = TextEditingController();
  final _storageService = StorageService();
  final _imagePicker = ImagePicker();
  final _clanCastleController = TextEditingController();

  File? _selectedImage;
  bool _isSubmitting = false;
  bool _isDirty = false;
  int? _detectedTownHall;
  BaseType _selectedType = BaseType.war;
  VillageType _detectedVillage = VillageType.home;
  final List<String> _tags = [];

  bool get _isEditMode => widget.existingBase != null;

  void _markDirty() {
    if (!_isDirty) {
      setState(() => _isDirty = true);
      SubmitBaseScreen.dirtyNotifier.value = true;
    }
  }

  Future<bool> _confirmDiscard() async {
    if (!_isDirty) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text(
          'You have unsaved changes. Leaving this page will lose your progress.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return result == true;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBase;
    if (existing != null) {
      _titleController.text = existing.title;
      _descriptionController.text = existing.description ?? '';
      _clanCastleController.text = existing.clanCastle ?? '';
      _tags.addAll(existing.tags);
      _selectedType = existing.baseType;
      _detectedTownHall = existing.townHallLevel;
      _detectedVillage = existing.villageType;
      _linkController.text = existing.copyLink;
    }
  }

  @override
  void dispose() {
    SubmitBaseScreen.dirtyNotifier.value = false;
    _titleController.dispose();
    _linkController.dispose();
    _descriptionController.dispose();
    _tagController.dispose();
    _clanCastleController.dispose();
    super.dispose();
  }

  void _onLinkChanged(String value) {
    _markDirty();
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
      final bytes = await picked.length();
      if (bytes > 10 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Image must be under 10 MB.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }
      setState(() => _selectedImage = File(picked.path));
      _markDirty();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not access camera or gallery.')),
      );
    }
  }

  void _addTag(String tag) {
    final cleaned = tag.trim().toLowerCase();
    if (cleaned.isEmpty) return;
    if (_tags.contains(cleaned)) return;
    if (_tags.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Maximum 5 tags allowed.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }
    _markDirty();
    setState(() {
      _tags.add(cleaned);
      _tagController.clear();
    });
  }

  void _removeTag(String tag) {
    setState(() => _tags.remove(tag));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'All required fields must be filled in correctly.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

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
            'Could not detect Town Hall level from link. Check the link is correct.',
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
      if (_isEditMode) {
        await _runUpdate(baseState, messenger, router);
      } else {
        await _runCreate(authState, baseState, messenger, router);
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

  Future<void> _runCreate(
    AuthState authState,
    BaseState baseState,
    ScaffoldMessengerState messenger,
    GoRouter router,
  ) async {
    final user = authState.currentUser!;
    final imageUrl = await _storageService.uploadBaseImage(_selectedImage!);
    if (!mounted) return;

    final base = Base(
      baseId: const Uuid().v4(),
      authorId: user.uid,
      authorName: user.displayName,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      clanCastle:
          _detectedVillage == VillageType.home &&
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

    final error = await baseState.submitBase(base);
    if (!mounted) return;

    if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColours.error),
      );
      return;
    }

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Base submitted successfully!'),
        backgroundColor: Colors.green,
      ),
    );
    router.go('/home');
  }

  Future<void> _runUpdate(
    BaseState baseState,
    ScaffoldMessengerState messenger,
    GoRouter router,
  ) async {
    final existing = widget.existingBase!;

    String imageUrl = existing.imageUrl;
    if (_selectedImage != null) {
      imageUrl = await _storageService.uploadBaseImage(_selectedImage!);
    }
    if (!mounted) return;

    final updates = <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      'clanCastle':
          _detectedVillage == VillageType.home &&
              _clanCastleController.text.trim().isNotEmpty
          ? _clanCastleController.text.trim()
          : null,
      'baseType': _selectedType.name,
      'tags': _tags,
      'imageUrl': imageUrl,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    };

    final error = await baseState.updateBase(existing.baseId, updates);
    if (!mounted) return;

    if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColours.error),
      );
      return;
    }

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Base updated!'),
        backgroundColor: Colors.green,
      ),
    );
    router.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_isEditMode ? 'Edit base' : 'Submit base')),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: Theme.of(context).inputDecorationTheme
                      .copyWith(
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildImagePicker(),
                      const SizedBox(height: 20),
                      _buildLinkField(),
                      const SizedBox(height: 12),
                      _buildTownHallIndicator(),
                      const SizedBox(height: 16),
                      _buildTitleField(),
                      const SizedBox(height: 16),
                      _buildBaseTypeDropdown(),
                      const SizedBox(height: 16),
                      _buildDescriptionField(),
                      const SizedBox(height: 16),
                      _buildTagsField(),
                      const SizedBox(height: 32),
                      _buildClanCastleField(),
                      const SizedBox(height: 32),
                      _buildSubmitButton(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
            if (_isSubmitting) _buildLoadingOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    final existingUrl = widget.existingBase?.imageUrl;
    final hasExistingImage = existingUrl != null && existingUrl.isNotEmpty;

    return GestureDetector(
      onTap: () => _pickImage(ImageSource.gallery),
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
            : hasExistingImage
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: existingUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit, color: Colors.white, size: 32),
                          SizedBox(height: 6),
                          Text(
                            'Tap to replace image',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 48,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add base screenshot',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap to choose from gallery',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildLinkField() {
    return TextFormField(
      controller: _linkController,
      onChanged: _isEditMode ? null : _onLinkChanged,
      readOnly: _isEditMode,
      decoration: InputDecoration(
        labelText: 'Base link',
        hintText: 'https://link.clashofclans.com/en/?action=OpenLayout&id=...',
        prefixIcon: const Icon(Icons.link),
        helperText: _isEditMode
            ? 'Link cannot be changed after submission'
            : 'Copy from in-game → Share → Copy Link',
        fillColor: _isEditMode ? Colors.grey.shade100 : null,
      ),
      validator: Validators.cocLink,
      keyboardType: TextInputType.url,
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
          Icon(
            Icons.check_circle,
            color: townHallColour(_detectedTownHall!),
            size: 18,
          ),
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
      onChanged: (_) => _markDirty(),
    );
  }

  Widget _buildBaseTypeDropdown() {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => _BaseTypeSheet(
          current: _selectedType,
          onSelect: (t) {
            setState(() => _selectedType = t);
            _markDirty();
            Navigator.pop(context);
          },
        ),
      ),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Base type',
          prefixIcon: Icon(Icons.shield_outlined),
          suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
        ),
        child: Text(_selectedType.label, style: textTheme.bodyMedium),
      ),
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      controller: _descriptionController,
      maxLines: 3,
      maxLength: 300,
      onChanged: (_) => _markDirty(),
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
      decoration: const InputDecoration(
        labelText: 'Description (optional)',
        hintText: 'Describe your base strategy...',
        prefixIcon: Icon(Icons.description_outlined),
      ),
    );
  }

  Widget _buildClanCastleField() {
    if (_detectedVillage != VillageType.home) return const SizedBox.shrink();
    return TextFormField(
      controller: _clanCastleController,
      maxLines: 2,
      maxLength: 150,
      onChanged: (_) => _markDirty(),
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
      decoration: const InputDecoration(
        labelText: 'Clan Castle troops (optional)',
        hintText: 'e.g. Dragon, Balloons x2',
        prefixIcon: Icon(Icons.castle_outlined),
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
      icon: Icon(_isEditMode ? Icons.save_outlined : Icons.upload),
      label: Text(_isEditMode ? 'Update base' : 'Submit base'),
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

class _BaseTypeSheet extends StatelessWidget {
  const _BaseTypeSheet({required this.current, required this.onSelect});

  final BaseType current;
  final ValueChanged<BaseType> onSelect;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: colorScheme.onSurface.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Base type',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...BaseType.values.map((t) {
            final isSelected = current == t;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: isSelected
                    ? colorScheme.primary.withValues(alpha: 0.08)
                    : colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.4,
                      ),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelect(t),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.label,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isSelected ? colorScheme.primary : null,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
