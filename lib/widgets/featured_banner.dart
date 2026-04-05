import 'package:flutter/material.dart';
import 'dart:async';

class BannerSlide {
  const BannerSlide({
    required this.title,
    required this.subtitle,
    this.imageUrl = '',
    this.actionType = '',
    this.actionValue = '',
  });

  final String title;
  final String subtitle;
  final String imageUrl;
  final String actionType;
  final String actionValue;
}

class FeaturedBanner extends StatefulWidget {
  const FeaturedBanner({
    super.key,
    required this.items,
    this.onTap,
    this.onPageChanged,
  });

  final List<BannerSlide> items;
  final ValueChanged<BannerSlide>? onTap;
  final ValueChanged<int>? onPageChanged;

  @override
  State<FeaturedBanner> createState() => _FeaturedBannerState();
}

class _FeaturedBannerState extends State<FeaturedBanner> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (widget.items.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!mounted || !_controller.hasClients) return;
        final next = (_index + 1) % widget.items.length;
        _controller.animateToPage(
          next,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items.isEmpty
        ? const [
            BannerSlide(
              title: 'Weekend Drop',
              subtitle: 'Up to 35% off selected essentials.',
            ),
          ]
        : widget.items;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        if (items.isEmpty || widget.onTap == null) return;
        final index = (_index >= 0 && _index < items.length) ? _index : 0;
        widget.onTap!(items[index]);
      },
      child: Column(
        children: [
          SizedBox(
            height: 164,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: PageView.builder(
                controller: _controller,
                itemCount: items.length,
                onPageChanged: (i) {
                  setState(() => _index = i);
                  widget.onPageChanged?.call(i);
                },
                itemBuilder: (context, i) {
                  final item = items[i];
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      if (item.imageUrl.trim().isNotEmpty)
                        Image.network(
                          item.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFFD4622A).withValues(alpha: 0.96),
                              const Color(0xFFDE7C48).withValues(alpha: 0.90),
                              const Color(0xFFE3A981).withValues(alpha: 0.85),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    item.subtitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Colors.white.withValues(alpha: 0.9),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          if (items.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                items.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _index == i ? 18 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _index == i
                        ? const Color(0xFFD4622A)
                        : const Color(0xFFD0D0D0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
