import 'package:material_ui/material_ui.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    Widget step(int n, String title, String body, IconData icon) => Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: t.colorScheme.primaryContainer,
          child: Icon(icon, color: t.colorScheme.onPrimaryContainer),
        ),
        title: Text('$n. $title', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(body),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('How OMRCheck works')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          step(
            1,
            'Create an exam',
            'Choose the number of questions, options (A–D or A–E), roll digits and marking.',
            Icons.edit_note,
          ),
          const SizedBox(height: 8),
          step(
            2,
            'Print the answer sheet',
            'Print the generated A4 sheet at 100% and hand it to students.',
            Icons.print_outlined,
          ),
          const SizedBox(height: 8),
          step(
            3,
            'Set the answer key',
            'Tap the correct answers, or fill one sheet as a master and scan it.',
            Icons.key_outlined,
          ),
          const SizedBox(height: 8),
          step(
            4,
            'Scan',
            'Photograph each sheet. The app finds the corner squares, straightens the page and '
                'reads every bubble — even if the photo is tilted or upside down.',
            Icons.document_scanner_outlined,
          ),
          const SizedBox(height: 8),
          step(
            5,
            'Check & save',
            'Anything unclear (light marks, erasures, two answers) is highlighted. '
                'Tap a bubble to fix it, then save.',
            Icons.fact_check_outlined,
          ),
          const SizedBox(height: 8),
          step(
            6,
            'Export',
            'See averages and hardest questions, and export all results to a spreadsheet.',
            Icons.table_view_outlined,
          ),
          const SizedBox(height: 24),
          Text('How the reading works', style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Every bubble is compared with the paper right around it, so shadows and uneven light do not '
            'count as marks. The app then learns, for each sheet, how dark a "filled" bubble is for that '
            'student\'s pen or pencil and that photo\'s exposure, and decides each answer with a confidence '
            'score. Low-confidence answers are never guessed silently — they are flagged for you.\n\n'
            'Everything runs on your phone. No internet connection is needed and no photos leave the device.',
            style: t.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
