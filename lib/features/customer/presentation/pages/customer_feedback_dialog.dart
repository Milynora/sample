import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../services/order_feedback_service.dart';
import '../../../../theme/app_colors.dart';

class CustomerFeedbackDialog extends StatefulWidget {
  const CustomerFeedbackDialog({
    super.key,
    required this.stationId,
    required this.orderId,
  });

  final String stationId;
  final String orderId;

  @override
  State<CustomerFeedbackDialog> createState() => _CustomerFeedbackDialogState();
}

class _CustomerFeedbackDialogState extends State<CustomerFeedbackDialog> {
  final _service = OrderFeedbackService();
  final _commentController = TextEditingController();
  OrderFeedback? _existingFeedback;
  String? _error;
  String? _loadError;
  int _rating = 5;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadFeedback();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadFeedback() async {
    final feedback = await _service.getForOrder(
      stationId: widget.stationId,
      orderId: widget.orderId,
    );
    if (!mounted) return;
    setState(() {
      _existingFeedback = feedback;
      _isLoading = false;
      _error = _service.errorMessage;
      _loadError = _service.errorMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _existingFeedback == null ? 'Rate this delivery' : 'Your feedback',
      ),
      content: _isLoading
          ? const SizedBox(
              height: 72,
              child: Center(child: CircularProgressIndicator()),
            )
          : _loadError != null
          ? Text(_loadError!)
          : _existingFeedback != null
          ? _buildExistingFeedback(_existingFeedback!)
          : _buildForm(),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(_existingFeedback == null ? 'Not now' : 'Close'),
        ),
        if (!_isLoading && _loadError == null && _existingFeedback == null)
          FilledButton(
            onPressed: _isSaving ? null : _submit,
            child: Text(_isSaving ? 'Saving…' : 'Submit'),
          ),
      ],
    );
  }

  Widget _buildExistingFeedback(OrderFeedback feedback) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ratingStars(feedback.rating, enabled: false),
        if (feedback.comment.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(feedback.comment),
        ],
      ],
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('How was your delivery?'),
          const SizedBox(height: 8),
          _ratingStars(_rating, enabled: true),
          const SizedBox(height: 12),
          TextField(
            controller: _commentController,
            maxLength: 1000,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Comment (optional)',
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.error),
            ),
          ],
        ],
      ),
    );
  }

  Widget _ratingStars(int rating, {required bool enabled}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var value = 1; value <= 5; value++)
          IconButton(
            tooltip: enabled ? 'Rate $value stars' : null,
            onPressed: enabled ? () => setState(() => _rating = value) : null,
            icon: Icon(
              LucideIcons.star,
              color: value <= rating
                  ? AppColors.softYellow
                  : AppColors.textSecondary,
              fill: value <= rating ? 1 : 0,
            ),
          ),
      ],
    );
  }

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final success = await _service.submit(
      stationId: widget.stationId,
      orderId: widget.orderId,
      rating: _rating,
      comment: _commentController.text,
    );
    if (!mounted) return;
    if (!success) {
      setState(() {
        _isSaving = false;
        _error = _service.errorMessage ?? 'Unable to save feedback.';
      });
      return;
    }
    Navigator.of(context).pop(true);
  }
}
