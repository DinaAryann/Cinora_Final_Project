import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../models/movie.dart';
import '../models/person.dart';
import '../services/tmdb_extra.dart';
import '../theme.dart';
import '../widgets/auto_dir.dart';
import '../widgets/backdrops.dart';
import '../widgets/movie_widgets.dart';

class PersonScreen extends StatefulWidget {
  final int id;
  final String? name;
  final String? photo;
  const PersonScreen({super.key, required this.id, this.name, this.photo});

  @override
  State<PersonScreen> createState() => _PersonScreenState();
}

class _PersonScreenState extends State<PersonScreen> {
  late Future<Person> _f = TmdbExtra.person(widget.id);
  int _tab = 0;
  String _sort = 'pop';
  bool _bioOpen = false;
  bool _all = false;

  List<Movie> _sorted(List<Movie> l) {
    final c = [...l];
    final old = DateTime(1900);
    if (_sort == 'new') {
      c.sort((a, b) => (b.release ?? old).compareTo(a.release ?? old));
    } else if (_sort == 'rating') {
      c.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return c;
  }

  @override
  Widget build(BuildContext context) {
    return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: AppBar(
          backgroundColor: Colors.transparent, scrolledUnderElevation: 0),
      body: FutureBuilder<Person>(
        future: _f,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Could not load details. Check your internet.'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => setState(() {
                    _f = TmdbExtra.person(widget.id);
                  }),
                  child: const Text('Retry'),
                ),
              ]),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _body(snap.data!);
        },
      ),
    );
  }

  Widget _body(Person p) {
    final cs = Theme.of(context).colorScheme;
    final faded = TextStyle(color: cs.onSurface.withValues(alpha: 0.65));
    final hasBoth = p.acting.isNotEmpty && p.directing.isNotEmpty;
    final tab = (p.acting.isEmpty && p.directing.isNotEmpty) ? 1 : _tab;
    final sorted = _sorted(tab == 1 ? p.directing : p.acting);
    final shown = _all ? sorted : sorted.take(30).toList();
    final b = p.birthday;
    final born = b == null ? null : '${fmtShort(b)}, ${b.year}';
    final filmCount = {
      for (final m in [...p.acting, ...p.directing]) m.id
    }.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      children: [
        Center(
          child: Container(
            width: 136,
            height: 136,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: cs.onSurface.withValues(alpha: 0.15), width: 3),
              boxShadow: [
                BoxShadow(
                    color: cs.primary.withValues(alpha: 0.35), blurRadius: 24),
              ],
            ),
            child: ClipOval(child: NetImage(p.photo)),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(p.name,
              textAlign: TextAlign.center,
              style: AppTheme.serif(30, cs.onSurface)),
        ),
        if (p.department.isNotEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(p.department,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: _Box('$filmCount', 'Films')),
          const SizedBox(width: 10),
          Expanded(child: _Box(b == null ? '–' : '${b.year}', 'Born')),
          const SizedBox(width: 10),
          Expanded(
              child: _Box(p.age == null ? '–' : '${p.age}',
                  p.deathday == null ? 'Age' : 'Died')),
        ]),
        if (born != null || p.place.isNotEmpty) ...[
          const SizedBox(height: 14),
          if (born != null)
            Row(children: [
              Icon(Icons.cake_outlined,
                  size: 18, color: cs.onSurface.withValues(alpha: 0.6)),
              const SizedBox(width: 8),
              Text(born, style: faded),
            ]),
          if (p.place.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                Icon(Icons.place_outlined,
                    size: 18, color: cs.onSurface.withValues(alpha: 0.6)),
                const SizedBox(width: 8),
                Expanded(child: Text(p.place, style: faded)),
              ]),
            ),
        ],
        const SizedBox(height: 18),
        _bio(p, cs),
        if (p.acting.length >= 3) ...[
          const SizedBox(height: 10),
          Text('Known for', style: AppTheme.serif(22, cs.onSurface)),
          const SizedBox(height: 12),
          SizedBox(
            height: 235,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: p.acting.take(8).length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, i) =>
                  SizedBox(width: 130, child: PosterCard(p.acting[i])),
            ),
          ),
        ],
        const SizedBox(height: 22),
        Text('Filmography', style: AppTheme.serif(22, cs.onSurface)),
        const SizedBox(height: 12),
        if (hasBoth)
          Row(children: [
            _pill('Acting (${p.acting.length})', tab == 0,
                () => setState(() {
                      _tab = 0;
                      _all = false;
                    })),
            const SizedBox(width: 8),
            _pill('Directing (${p.directing.length})', tab == 1,
                () => setState(() {
                      _tab = 1;
                      _all = false;
                    })),
          ]),
        if (hasBoth) const SizedBox(height: 10),
        Row(children: [
          _pill('Popular', _sort == 'pop', () => setState(() => _sort = 'pop')),
          const SizedBox(width: 8),
          _pill('Newest', _sort == 'new', () => setState(() => _sort = 'new')),
          const SizedBox(width: 8),
          _pill('Top rated', _sort == 'rating',
              () => setState(() => _sort = 'rating')),
        ]),
        const SizedBox(height: 14),
        if (shown.isEmpty)
          const Text('No movies found')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
              childAspectRatio: 0.55,
            ),
            itemCount: shown.length,
            itemBuilder: (_, i) => PosterCard(shown[i]),
          ),
        if (!_all && sorted.length > 30)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _all = true),
              child: Text('Show all (${sorted.length})'),
            ),
          ),
      ],
    );
  }

  Widget _bio(Person p, ColorScheme cs) {
    final bio = p.biography.trim();
    if (bio.isEmpty) {
      return Text('No biography available.',
          style: TextStyle(color: cs.onSurface.withValues(alpha: 0.65)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AutoDir(
          sample: bio,
          child: SizedBox(
            width: double.infinity,
            child: Text(bio,
                maxLines: _bioOpen ? null : 6,
                overflow: _bioOpen ? TextOverflow.visible : TextOverflow.ellipsis,
                textAlign: TextAlign.start,
                style: const TextStyle(height: 1.5, fontSize: 14.5)),
          ),
        ),
        if (bio.length > 280)
          TextButton(
            onPressed: () => setState(() => _bioOpen = !_bioOpen),
            child: Text(_bioOpen ? 'Show less' : 'Read more'),
          ),
      ],
    );
  }

  Widget _pill(String label, bool sel, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? cs.primary : cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.onSurface.withValues(alpha: 0.1)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: sel ? Colors.white : cs.onSurface)),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  final String value;
  final String label;
  const _Box(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(children: [
        Text(value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
      ]),
    );
  }
}