import 'package:flutter/material.dart';

import '../models/visit.dart';
import '../state/visit_store.dart';

class AddVisitScreen extends StatefulWidget {
  const AddVisitScreen({
    super.key,
    required this.store,
    this.existingVisit,
  });

  final VisitStore store;
  final Visit? existingVisit;

  @override
  State<AddVisitScreen> createState() => _AddVisitScreenState();
}

class _AddVisitScreenState extends State<AddVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _shopNameController;
  late final TextEditingController _noteController;
  late VisitOutcome _selectedOutcome;
  bool _isSaving = false;

  bool get _isEditing => widget.existingVisit != null;

  @override
  void initState() {
    super.initState();
    _shopNameController =
        TextEditingController(text: widget.existingVisit?.shopName ?? '');
    _noteController =
        TextEditingController(text: widget.existingVisit?.note ?? '');
    _selectedOutcome =
        widget.existingVisit?.outcome ?? VisitOutcome.orderPlaced;
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);
    if (_isEditing) {
      await widget.store.updateVisit(
        visit: widget.existingVisit!,
        shopName: _shopNameController.text,
        outcome: _selectedOutcome,
        note: _noteController.text,
      );
    } else {
      await widget.store.addVisit(
        shopName: _shopNameController.text,
        outcome: _selectedOutcome,
        note: _noteController.text,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Visit'),
        content: Text(
          'Delete "${widget.existingVisit!.shopName}" from local storage?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.store.deleteVisit(widget.existingVisit!.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Text(
          _isEditing ? 'Edit Visit' : 'Add Visit',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete Visit',
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Shop Details',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _shopNameController,
              style: const TextStyle(color: Color(0xFF0F172A)),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Shop Name',
                hintText: 'e.g. Sunrise Mart',
                prefixIcon: const Icon(
                  Icons.storefront_rounded,
                  color: Color(0xFF2563EB),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2563EB)),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a shop name';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            const Text(
              'Visit Outcome',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: VisitOutcome.values.map((outcome) {
                final selected = _selectedOutcome == outcome;
                return ChoiceChip(
                  label: Text(outcome.label),
                  selected: selected,
                  selectedColor: const Color(0xFF2563EB),
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF334155),
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF2563EB)
                        : const Color(0xFFE2E8F0),
                  ),
                  onSelected: (_) => setState(() => _selectedOutcome = outcome),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            const Text(
              'Notes',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteController,
              style: const TextStyle(color: Color(0xFF0F172A)),
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Optional details about the visit...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2563EB)),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4338CA), Color(0xFF2563EB), Color(0xFF0EA5E9)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(
                  _isSaving
                      ? 'Saving...'
                      : (_isEditing ? 'Update Visit' : 'Save Visit'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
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
