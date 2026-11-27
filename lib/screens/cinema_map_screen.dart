import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/booking_models.dart';
import '../services/cinema_data.dart';
import '../theme.dart';
import '../widgets/cinema_actions.dart';

class CinemaMapScreen extends StatefulWidget {
  final Cinema? initial;
  const CinemaMapScreen({super.key, this.initial});

  @override
  State<CinemaMapScreen> createState() => _CinemaMapScreenState();
}

class _CinemaMapScreenState extends State<CinemaMapScreen> {
  final _map = MapController();
  late Cinema _sel = widget.initial ?? CinemaData.cinemas.first;

  void _select(Cinema c) {
    setState(() => _sel = c);
    _map.move(LatLng(c.lat, c.lng), 15);
  }

  Future<void> _openMaps() async {
    final uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${_sel.lat},${_sel.lng}');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open that')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: LatLng(_sel.lat, _sel.lng),
              initialZoom: 14,
              minZoom: 4,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.cinora',
                tileBuilder: dark
                    ? (context, tileWidget, tile) => ColorFiltered(
                          colorFilter: const ColorFilter.matrix(<double>[
                            -0.2126, -0.7152, -0.0722, 0, 255,
                            -0.2126, -0.7152, -0.0722, 0, 255,
                            -0.2126, -0.7152, -0.0722, 0, 255,
                            0, 0, 0, 1, 0,
                          ]),
                          child: tileWidget,
                        )
                    : null,
              ),
              MarkerLayer(
                markers: [
                  for (final c in CinemaData.cinemas)
                    Marker(
                      point: LatLng(c.lat, c.lng),
                      width: 150,
                      height: 86,
                      child: GestureDetector(
                        onTap: () => _select(c),
                        child: _Pin(c, selected: c.id == _sel.id),
                      ),
                    ),
                ],
              ),
            ],
          ),
          // top bar: back + cinema chips
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: cs.surface,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 8)
                        ],
                      ),
                      child: const Icon(Icons.arrow_back),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: [
                        for (final c in CinemaData.cinemas)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: GestureDetector(
                              onTap: () => _select(c),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 11),
                                decoration: BoxDecoration(
                                  color: c.id == _sel.id
                                      ? cs.primary
                                      : cs.surface,
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Colors.black26, blurRadius: 8)
                                  ],
                                ),
                                child: Text(c.name,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: c.id == _sel.id
                                            ? Colors.white
                                            : cs.onSurface)),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          // info card
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _card(cs),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(ColorScheme cs) {
    final c = _sel;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 18)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(c.name, style: AppTheme.serif(22, cs.onSurface)),
            ),
            const Icon(Icons.star, color: Color(0xFFF5A623), size: 18),
            const SizedBox(width: 4),
            Text('${c.rating}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 10),
          _line(Icons.place_outlined, '${c.address} • ${c.distanceKm} km', cs),
          _line(Icons.schedule, c.hours, cs),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder()),
                onPressed: _openMaps,
                icon: const Icon(Icons.navigation_outlined, size: 18),
                label: const Text('Open in Google Maps'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(56, 48),
                shape: const StadiumBorder(),
                foregroundColor: cs.onSurface,
                side: BorderSide(color: cs.onSurface.withValues(alpha: 0.25)),
              ),
              onPressed: () => showCinemaContact(context, c),
              child: const Icon(Icons.call_outlined, size: 20),
            ),
          ]),
          const SizedBox(height: 8),
          Text('Map data © OpenStreetMap contributors',
              style: TextStyle(
                  fontSize: 10, color: cs.onSurface.withValues(alpha: 0.5))),
        ],
      ),
    );
  }

  Widget _line(IconData i, String t, ColorScheme cs) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Icon(i, size: 18, color: cs.onSurface.withValues(alpha: 0.6)),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: const TextStyle(fontSize: 13))),
        ]),
      );
}

class _Pin extends StatelessWidget {
  final Cinema c;
  final bool selected;
  const _Pin(this.c, {required this.selected});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = selected ? AppTheme.link(context) : cs.primary;
    return AnimatedScale(
      scale: selected ? 1.12 : 0.92,
      duration: const Duration(milliseconds: 200),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
            ),
            child: Text(c.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
          ),
          Icon(Icons.location_on, size: 46, color: color),
        ],
      ),
    );
  }
}