import 'package:flutter/material.dart';
import 'package:appinio_swiper/appinio_swiper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/hobby.dart';
import '../services/taste_service.dart';
import '../widgets/custom_app_bar.dart';

class SwipeScreen extends StatefulWidget {
  const SwipeScreen({super.key});

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  final AppinioSwiperController _controller = AppinioSwiperController();
  String _lastAction = '';
  bool _isLoading = true;
  bool _finished = false;
  List<Hobby> _activeHobbies = [];

  @override
  void initState() {
    super.initState();
    _loadHobbies();
  }

  Future<void> _loadHobbies() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() { _activeHobbies = List.from(sampleHobbies); _isLoading = false; });
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance.collection('swipes').doc(uid).get();
      if (!doc.exists) {
        if (mounted) setState(() { _activeHobbies = List.from(sampleHobbies); _isLoading = false; });
        return;
      }

      final data = doc.data()!;
      final swipedNames = data.keys.toSet();
      final filtered = sampleHobbies.where((h) => !swipedNames.contains(h.name)).toList();

      if (mounted) {
        setState(() {
          _activeHobbies = filtered;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _activeHobbies = List.from(sampleHobbies); _isLoading = false; });
    }
  }

  void _handleSwipeEnd(int previousIndex, int? currentIndex, SwiperActivity activity) {
    if (activity is! Swipe) return;
    if (previousIndex >= _activeHobbies.length) return;

    final hobby = _activeHobbies[previousIndex];
    final dir = activity.direction;

    String action;
    if (dir == AxisDirection.right) {
      action = 'like';
    } else if (dir == AxisDirection.up) {
      action = 'superlike';
    } else {
      action = 'skip';
    }

    TasteService.recordSwipe(hobby.category, action);
    
    // Sync specific hobby to Firestore so Profile screen can render it
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      FirebaseFirestore.instance.collection('swipes').doc(uid).set(
        {hobby.name: action},
        SetOptions(merge: true),
      );
    }

    setState(() {}); // No status text needed in the new design!
  }

  void _onEnd() {
    setState(() {
      _finished = true;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const CustomAppBar(),
      body: Column(
        children: [
          // Card stack or finished state
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF673AB7)))
              : _activeHobbies.isEmpty || _finished
                ? _buildFinishedState(theme)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                    child: AppinioSwiper(
                      controller: _controller,
                      cardCount: _activeHobbies.length,
                      swipeOptions: const SwipeOptions.all(),
                      onSwipeEnd: _handleSwipeEnd,
                      onEnd: _onEnd,
                      cardBuilder: (context, index) {
                        return _HobbyCardWidget(hobby: _activeHobbies[index], theme: theme);
                      },
                    ),
                  ),
          ),

          // Action buttons perfectly matching the design
          if (!_finished) _buildButtons(theme),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildFinishedState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark
                    ? Colors.deepPurple.withOpacity(0.2)
                    : Colors.deepPurple.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome,
                color: theme.brightness == Brightness.dark
                    ? Colors.deepPurple.shade100
                    : Colors.deepPurple,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Taste profile built!',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: 10),
            Text(
              'Buddy now knows what you like.\nHead over and get your first suggestion.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _finished = false;
                  _lastAction = '';
                });
                _loadHobbies();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF673AB7),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text('Swipe again', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButtons(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Skip (X)
          _FloatingActionBtn(
            icon: Icons.close_rounded,
            color: Colors.grey.shade600,
            bgColor: theme.colorScheme.surface,
            size: 60,
            iconSize: 30,
            onTap: () => _controller.swipeLeft(),
            hasShadow: true,
          ),
          // Love (Heart)
          _FloatingActionBtn(
            icon: Icons.favorite_rounded,
            color: Colors.white,
            bgColor: const Color(0xFF673AB7),
            size: 80, // Bigger!
            iconSize: 40,
            onTap: () => _controller.swipeRight(),
            hasShadow: true,
          ),
          // Super Like (Star)
          _FloatingActionBtn(
            icon: Icons.star_rounded,
            color: const Color(0xFF673AB7),
            bgColor: theme.colorScheme.surface,
            size: 60,
            iconSize: 30,
            onTap: () => _controller.swipeUp(),
            hasShadow: true,
          ),
        ],
      ),
    );
  }
}

class _FloatingActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double size;
  final double iconSize;
  final VoidCallback onTap;
  final bool hasShadow;

  const _FloatingActionBtn({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.size,
    required this.iconSize,
    required this.onTap,
    this.hasShadow = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          boxShadow: hasShadow
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ]
              : null,
        ),
        child: Center(
          child: Icon(icon, color: color, size: iconSize),
        ),
      ),
    );
  }
}

class _HobbyCardWidget extends StatelessWidget {
  final Hobby hobby;
  final ThemeData theme;
  const _HobbyCardWidget({required this.hobby, required this.theme});

  static const List<Color> _bgColors = [
    Color(0xFFEEEDFE),
    Color(0xFFE1F5EE),
    Color(0xFFFAECE7),
    Color(0xFFFBEAF0),
    Color(0xFFE6F1FB),
    Color(0xFFEAF3DE),
    Color(0xFFFAEEDA),
  ];

  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _bgColors[sampleHobbies.indexOf(hobby) % _bgColors.length];
    final isDark = theme.brightness == Brightness.dark;
    final topColor = isDark ? Color.alphaBlend(Colors.black.withOpacity(0.6), color) : color;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Column(
          children: [
            // Immersive Top Section
            Expanded(
              flex: 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Network Image Background
                  Image.network(
                    hobby.imageUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          color: const Color(0xFF673AB7),
                          value: progress.expectedTotalBytes != null
                              ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                    errorBuilder: (_, __, ___) => Container(color: Colors.grey[200]),
                  ),
                  // Dark fade overlay for legibility at bottom
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, Colors.black54],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  // Category Pill
                  Positioned(
                    top: 24,
                    left: 24,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF673AB7).withOpacity(0.9), // Purple pill
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        hobby.category.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Text Panel
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            hobby.name,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                              color: theme.colorScheme.onSurface,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        Text(hobby.emoji, style: const TextStyle(fontSize: 40)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      hobby.description,
                      style: TextStyle(
                        fontSize: 16,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                        height: 1.5,
                      ),
                    ),
                    const Spacer(),
                    // Taste Tags
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildTag('+ENERGY'),
                        _buildTag('BEGINNER'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE7F6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
          color: Color(0xFF673AB7),
        ),
      ),
    );
  }
}
