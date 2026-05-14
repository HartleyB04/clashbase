import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BaseDetailScreen extends StatelessWidget {
  const BaseDetailScreen({super.key, required this.baseId});

  final String baseId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Base Detail'),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: const Center(child: Text('Coming soon')),
    );
  }
}