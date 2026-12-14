import 'package:flutter/material.dart';
import '../core/widgets/clay_button.dart';
import '../core/widgets/clay_card.dart';
import '../core/widgets/clay_input.dart';
import '../core/theme/app_typography.dart';

class DesignSystemPreviewScreen extends StatelessWidget {
  const DesignSystemPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Design System Preview'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Typography', style: AppTypography.displayMedium),
            const SizedBox(height: 16),
            Text('Display Large', style: AppTypography.textTheme.displayLarge),
            Text('Display Medium', style: AppTypography.textTheme.displayMedium),
            Text('Body Large', style: AppTypography.textTheme.bodyLarge),
            const SizedBox(height: 32),
            Text('Widgets', style: AppTypography.displayMedium),
            const SizedBox(height: 16),
            const ClayCard(
              child: Column(
                children: [
                  Text('This is a Clay Card', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 16),
                  ClayInput(
                    label: 'Sample Input',
                    hintText: 'Enter something...',
                  ),
                  SizedBox(height: 16),
                  ClayButton(text: 'Primary Button'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const ClayButton(text: 'Wide Button'),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: ClayButton(text: 'Small', onPressed: () {})),
                const SizedBox(width: 16),
                Expanded(child: ClayButton(text: 'Small', onPressed: () {})),
              ],
            ),
            const SizedBox(height: 32),
            Center(
              child: Image.asset(
                'assets/clay_logo.png',
                width: 100,
                height: 100,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
