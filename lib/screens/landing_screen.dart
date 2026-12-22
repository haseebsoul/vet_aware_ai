import 'package:material_ui/material_ui.dart';

import '../design_system/design_system.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/vetaware_brand_mark.dart';

/// Public landing page shown before sign-in: hero, what VetAware does,
/// how it works, FAQ and footer. Signed-in users go straight to Home.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  void _go(BuildContext context, String route) {
    SoundService.tap();
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.screenPadding,
                14,
                AppTheme.screenPadding,
                0,
              ),
              children: [
                Row(
                  children: [
                    const VetAwareBrandMark(size: 38),
                    const SizedBox(width: 10),
                    Text(
                      'VetAware AI',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _go(context, '/login'),
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Text(
                  'VETAWARE AI · PET CARE, EXPLAINED',
                  style: TextStyle(
                    color: p.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Know your companion.\nCare with confidence.',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'Keep every pet profile, vaccination record and guided '
                  'health check in one calm place — and know when it is '
                  'time to see a vet.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 22),
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'assets/images/tip_exercise.jpg',
                    height: 280,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 280,
                      color: p.primarySoft,
                      child: Icon(
                        Icons.pets_rounded,
                        size: 72,
                        color: p.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => _go(context, '/signup'),
                  child: const Text('Get started — it\'s free'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => _go(context, '/login'),
                  child: const Text('I already have an account'),
                ),
                const SizedBox(height: 40),
                const VetSectionHeading(
                  eyebrow: 'What you get',
                  title: 'Everything in one place',
                ),
                const SizedBox(height: 16),
                const _Feature(
                  icon: Icons.pets_rounded,
                  title: 'Pet profiles that remember',
                  body:
                      'Breed, age, weight, photos and notes for every '
                      'companion, synced to your account.',
                ),
                const _Feature(
                  icon: Icons.vaccines_rounded,
                  title: 'Vaccination records & boosters',
                  body:
                      'See who is covered and who is due, without digging '
                      'through paper cards.',
                ),
                const _Feature(
                  icon: Icons.medical_services_rounded,
                  title: 'Guided health checks',
                  body:
                      'Describe symptoms and get clear next steps — '
                      'guidance, never a diagnosis.',
                ),
                const _Feature(
                  icon: Icons.menu_book_rounded,
                  title: 'Care, explained beautifully',
                  body:
                      'Short, reviewed articles on nutrition, grooming, '
                      'exercise and everyday health.',
                ),
                const SizedBox(height: 28),
                const VetSectionHeading(
                  eyebrow: 'How it works',
                  title: 'Three minutes to calm',
                ),
                const SizedBox(height: 16),
                const _Step(
                  number: '1',
                  title: 'Create your account',
                  body: 'Sign up as a pet owner or a doctor in under a minute.',
                ),
                const _Step(
                  number: '2',
                  title: 'Add your companions',
                  body: 'A photo, a few details, and their records are home.',
                ),
                const _Step(
                  number: '3',
                  title: 'Check, learn, relax',
                  body:
                      'Run a guided check any time something seems off, '
                      'and learn as you go.',
                ),
                const SizedBox(height: 28),
                const VetSectionHeading(
                  eyebrow: 'Questions',
                  title: 'Frequently asked',
                ),
                const SizedBox(height: 12),
                const _Faq(
                  question: 'Is VetAware AI a replacement for a vet?',
                  answer:
                      'No. Health checks give guidance and next steps '
                      'only. If your pet shows worrying symptoms, always '
                      'contact a veterinarian.',
                ),
                const _Faq(
                  question: 'Who can see my pets and records?',
                  answer:
                      'Only you. Pets are stored under your signed-in '
                      'account and are not shared with other users.',
                ),
                const _Faq(
                  question: 'Can doctors join VetAware AI?',
                  answer:
                      'Yes — choose the Doctor role when you create your '
                      'account so we can set up the right experience.',
                ),
                const _Faq(
                  question: 'Does it cost anything?',
                  answer:
                      'Creating an account and keeping pet profiles is '
                      'free.',
                ),
                const SizedBox(height: 36),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: p.primary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Begin their care story today.',
                        style: TextStyle(
                          color: p.onPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: const Color(0xFF2A1A00),
                        ),
                        onPressed: () => _go(context, '/signup'),
                        child: const Text('Create free account'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),
                Divider(color: p.border),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const VetAwareBrandMark(size: 28),
                    const SizedBox(width: 8),
                    Text(
                      'VetAware AI',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _go(context, '/login'),
                      child: const Text('Sign in'),
                    ),
                    TextButton(
                      onPressed: () => _go(context, '/signup'),
                      child: const Text('Sign up'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Guidance, not diagnosis. Always consult a veterinarian '
                  'for medical concerns.\n© 2026 VetAware AI',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _Feature({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: p.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: p.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(body, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String number;
  final String title;
  final String body;
  const _Step({required this.number, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: p.primary,
            child: Text(
              number,
              style: TextStyle(color: p.onPrimary, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(body, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Faq extends StatelessWidget {
  final String question;
  final String answer;
  const _Faq({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        shape: const Border(),
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                answer,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
