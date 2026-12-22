import 'package:material_ui/material_ui.dart';

import '../data/learn_articles.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_image.dart';

/// Learn, composed as an editorial magazine ("The Care Journal"):
/// masthead, full-photo featured story with overlay title, category
/// pills, then alternating large-thumbnail article rows.
/// Search + category filtering preserved; the featured story is hidden
/// while searching/filtering so titles never duplicate.
class PetCareAwarenessScreen extends StatefulWidget {
  const PetCareAwarenessScreen({super.key});
  @override
  State<PetCareAwarenessScreen> createState() => _PetCareAwarenessScreenState();
}

class _PetCareAwarenessScreenState extends State<PetCareAwarenessScreen> {
  final _search = TextEditingController();
  String _query = '';
  String _category = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<LearnArticle> get _filtered => learnArticles.where((a) {
    final q = _query.trim().toLowerCase();
    final inCategory = _category == 'All' || a.category == _category;
    final matches =
        q.isEmpty ||
        a.title.toLowerCase().contains(q) ||
        a.summary.toLowerCase().contains(q) ||
        a.category.toLowerCase().contains(q);
    return inCategory && matches;
  }).toList();

  bool get _browsing => _query.trim().isEmpty && _category == 'All';

  void _open(LearnArticle article) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ArticleDetailScreen(article: article),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final articles = _filtered;
    final featured = _browsing && articles.isNotEmpty ? articles.first : null;
    final rows = featured == null ? articles : articles.skip(1).toList();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          18,
          AppTheme.screenPadding,
          110,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ---- Masthead ----
                Row(
                  children: [
                    Expanded(
                      child: Container(height: 2, color: context.palette.ink),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'LEARN · VETAWARE AI',
                        style: TextStyle(
                          color: context.accentDeep,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(height: 2, color: context.palette.ink),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'The Care\nJournal',
                  style: TextStyle(
                    color: context.palette.ink,
                    fontSize: 46,
                    fontWeight: FontWeight.w800,
                    height: 1.02,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Trusted everyday care guidance for pet owners.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'VOL. 01',
                      style: TextStyle(
                        color: context.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // ---- Search ----
                TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search articles',
                    filled: true,
                    fillColor: context.palette.fieldFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                      borderSide: BorderSide(color: context.palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                      borderSide: BorderSide(color: context.palette.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                      borderSide: BorderSide(color: context.accent, width: 1.6),
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: context.accentDeep,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () => setState(() {
                              _search.clear();
                              _query = '';
                            }),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                // ---- Category pills ----
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: learnCategories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final category = learnCategories[i];
                      final selected = _category == category;
                      return ChoiceChip(
                        label: Text(category),
                        selected: selected,
                        showCheckmark: false,
                        backgroundColor: context.palette.chipFill,
                        selectedColor: context.accent,
                        side: BorderSide.none,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 11,
                        ),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : context.palette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _category = category),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                if (articles.isEmpty)
                  StateMessage(
                    icon: Icons.search_off_rounded,
                    title: 'No articles found',
                    message: 'Try a different search or category.',
                    actionLabel: 'Show all articles',
                    onAction: () => setState(() {
                      _search.clear();
                      _query = '';
                      _category = 'All';
                    }),
                  )
                else ...[
                  if (featured != null) ...[
                    _FeaturedStory(
                      article: featured,
                      onTap: () => _open(featured),
                    ),
                    const SizedBox(height: 30),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Latest stories',
                            style: TextStyle(
                              color: context.palette.ink,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        Text(
                          '${rows.length} ARTICLES',
                          style: TextStyle(
                            color: context.accent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ] else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '${articles.length} '
                        '${articles.length == 1 ? 'result' : 'results'}',
                        style: TextStyle(
                          color: context.accentDeep,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0)
                      Divider(height: 1, color: context.palette.border),
                    _ArticleRow(
                      article: rows[i],
                      index: i,
                      onTap: () => _open(rows[i]),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-photo featured story with the title overlaid on the image.
class _FeaturedStory extends StatelessWidget {
  final LearnArticle article;
  final VoidCallback onTap;
  const _FeaturedStory({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: AppTheme.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SizedBox(
            height: 348,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  article.imagePath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: context.accentSoft,
                    child: Icon(
                      Icons.menu_book_rounded,
                      size: 56,
                      color: context.accentDeep,
                    ),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x331D0E10),
                        Colors.transparent,
                        Color(0xE01D0E10),
                      ],
                      stops: [0, 0.35, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.accent,
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                    child: const Text(
                      'FEATURED STORY',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        article.category.toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFFF0C9C4),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        article.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.12,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        article.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xE6FFFFFF),
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _overlayPill(
                            Icons.schedule_rounded,
                            '${article.readMinutes} min read',
                          ),
                          const SizedBox(width: 8),
                          _overlayPill(Icons.arrow_forward_rounded, 'Read'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _overlayPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.primary),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: AppTheme.ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Editorial article row: large portrait thumbnail alternating sides,
/// category eyebrow, bold title, summary and read time.
class _ArticleRow extends StatelessWidget {
  final LearnArticle article;
  final int index;
  final VoidCallback onTap;
  const _ArticleRow({
    required this.article,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image.asset(
        article.imagePath,
        width: 124,
        height: 152,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: 124,
          height: 152,
          color: context.accentSoft,
          child: Icon(
            Icons.menu_book_rounded,
            size: 36,
            color: context.accentDeep,
          ),
        ),
      ),
    );
    final copy = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            article.category.toUpperCase(),
            style: TextStyle(
              color: context.accent,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            article.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.palette.ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            article.summary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.palette.muted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 15, color: context.accent),
              const SizedBox(width: 4),
              Text(
                '${article.readMinutes} min read',
                style: TextStyle(
                  color: context.palette.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: context.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: context.accentDeep,
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: index.isEven
              ? [thumb, const SizedBox(width: 18), copy]
              : [copy, const SizedBox(width: 18), thumb],
        ),
      ),
    );
  }
}

/// Article detail: hero photo with overlaid title, lede, body
/// typography and the source/review note.
class ArticleDetailScreen extends StatelessWidget {
  final LearnArticle article;
  const ArticleDetailScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 64),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---- Hero photo with overlay title ----
            SizedBox(
              height: 392,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    article.imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: context.accentSoft,
                      child: Icon(
                        Icons.menu_book_rounded,
                        size: 64,
                        color: context.accentDeep,
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x4D1D0E10),
                          Colors.transparent,
                          Color(0xE61D0E10),
                        ],
                        stops: [0, 0.35, 1],
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Back',
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              color: context.palette.ink,
                            ),
                            onPressed: () => Navigator.maybePop(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 24,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.accent,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusPill,
                            ),
                          ),
                          child: Text(
                            '${article.category} · '
                            '${article.readMinutes} min read',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          article.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            letterSpacing: -0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // ---- Body column ----
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.screenPadding,
                    26,
                    AppTheme.screenPadding,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'THE CARE JOURNAL',
                        style: TextStyle(
                          color: context.accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        article.summary,
                        style: TextStyle(
                          color: context.palette.ink,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w600,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: 56,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      const SizedBox(height: 22),
                      for (final paragraph in article.body) ...[
                        Text(
                          paragraph,
                          style: TextStyle(
                            color: context.palette.ink,
                            fontSize: 16,
                            height: 1.68,
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: context.accentSoft,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: context.accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              color: context.accentDeep,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                LearnArticle.sourceNote,
                                style: TextStyle(
                                  color: context.palette.ink,
                                  fontSize: 13,
                                  height: 1.55,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
