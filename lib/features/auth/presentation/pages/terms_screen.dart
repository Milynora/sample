import 'package:flutter/material.dart';

import '../../../../services/terms_service.dart';

// Read-only Terms and Conditions, opened from registration.
class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key});

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  late final Stream<String> _terms = TermsService().watchTerms();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms and Conditions')),
      body: SafeArea(
        child: StreamBuilder<String>(
          stream: _terms,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Unable to load the terms. Please try again.'),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final text = snapshot.data!.trim();
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Text(
                text.isEmpty
                    ? 'The Terms and Conditions have not been added yet.'
                    : text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
