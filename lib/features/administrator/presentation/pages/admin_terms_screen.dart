import 'package:flutter/material.dart';

import '../../../../services/terms_service.dart';

// The Super Admin writes the Terms and Conditions here.
class AdminTermsScreen extends StatefulWidget {
  const AdminTermsScreen({super.key});

  @override
  State<AdminTermsScreen> createState() => _AdminTermsScreenState();
}

class _AdminTermsScreenState extends State<AdminTermsScreen> {
  final _service = TermsService();
  final _controller = TextEditingController();
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final text = await _service.getTerms();
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _loadFailed = text == null;
      _controller.text = text ?? '';
    });
  }

  Future<void> _save() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      _showMessage('Write the terms before saving.');
      return;
    }
    setState(() => _isSaving = true);
    final saved = await _service.saveTerms(text);
    if (!mounted) return;
    setState(() => _isSaving = false);
    _showMessage(
      saved
          ? 'Terms and Conditions saved.'
          : _service.errorMessage ?? 'Could not save the terms.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms and Conditions')),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadFailed) {
      return Center(
        child: Text(_service.errorMessage ?? 'Unable to load the terms.'),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              expands: true,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textAlignVertical: TextAlignVertical.top,
              decoration: const InputDecoration(
                hintText: 'Type the Terms and Conditions here',
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _isSaving ? null : _save,
            child: Text(_isSaving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
    );
  }
}
