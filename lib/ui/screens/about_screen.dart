import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// "How it works": the steps from printing to exporting, and how marks are read.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final steps = [
      (l.stepExam, l.stepExamBody),
      (l.stepPrint, l.stepPrintBody),
      (l.stepKey, l.stepKeyBody),
      (l.stepMark, l.stepMarkBody),
      (l.stepCheck, l.stepCheckBody),
      (l.stepExport, l.stepExportBody),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.howItWorks)),
      body: ListView(
        padding: EdgeInsets.only(bottom: listEnd(context)),
        children: [
          for (final (i, s) in steps.indexed)
            RegisterRow(
              leading: SizedBox(width: 20, child: Text('${i + 1}', style: context.text.titleLarge)),
              serifTitle: true,
              title: s.$1,
              subtitle: s.$2,
            ),
          SectionTitle(l.howReadingWorks),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
            child: Text(l.howReadingWorksBody, style: context.text.bodyMedium),
          ),
          SectionTitle(l.privacy),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
            child: Text(l.privacyBody, style: context.text.bodyMedium),
          ),
        ],
      ),
    );
  }
}
