import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../services/taste_service.dart';
import '../models/hobby.dart';
import '../services/auth_service.dart';
import '../theme/theme_provider.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/post_card.dart';
import 'follow_list_screen.dart';
import 'buddy_profile_screen.dart';
import 'chat_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId; // null = current user
  const ProfileScreen({super.key, this.userId});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Map<String, double> _profile = {};
  List<Hobby> _liked = [];
  List<Hobby> _superLiked = [];
  int _followersCount = 0;
  int _followingCount = 0;
  bool _isFollowing = false;
  bool _isOwnProfile = true;

  String _displayName = 'Nudger';
  String _subtitle = 'Adventure Seeker & Creative Soul';
  String? _photoUrl;

  String get _uid => widget.userId ?? _auth.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _isOwnProfile =
        widget.userId == null || widget.userId == _auth.currentUser?.uid;
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _load() async {
    // 1. Fetch Follow stats
    final followersSnap = await _firestore
        .collection('follows')
        .where('following', isEqualTo: _uid)
        .get();
    final followingSnap = await _firestore
        .collection('follows')
        .where('follower', isEqualTo: _uid)
        .get();

    bool isFollowing = false;
    if (!_isOwnProfile) {
      final currentUid = _auth.currentUser?.uid;
      final followDoc = await _firestore
          .collection('follows')
          .doc('${currentUid}_$_uid')
          .get();
      isFollowing = followDoc.exists;

      try {
        final mem = await _firestore.collection('memories').where('userId', isEqualTo: _uid).limit(1).get();
        if (mem.docs.isNotEmpty) {
          final data = mem.docs.first.data();
          _displayName = data['userName'] ?? 'User';
          _photoUrl = data['userPhoto'];
        } else {
          _displayName = 'User';
        }
      } catch (e) {
        _displayName = 'User';
      }
    } else {
      _displayName = _auth.currentUser?.displayName ?? 'Nudger';
      _photoUrl = _auth.currentUser?.photoURL;
    }

    // 2. Fetch Taste profile
    final profile = await TasteService.getTasteProfile();
    final liked = <Hobby>[];
    final superLiked = <Hobby>[];

    final swipesDoc = await _firestore.collection('swipes').doc(_uid).get();
    if (swipesDoc.exists) {
      final data = swipesDoc.data()!;
      for (final hobby in sampleHobbies) {
        final action = data[hobby.name];
        if (action == 'superlike') {
          superLiked.add(hobby);
        } else if (action == 'like') {
          liked.add(hobby);
        }
      }
    }

    if (mounted) {
      setState(() {
        _profile = profile;
        _liked = liked;
        _superLiked = superLiked;
        _followersCount = followersSnap.docs.length;
        _followingCount = followingSnap.docs.length;
        _isFollowing = isFollowing;

        // Custom Subtitle logic
        if (superLiked.isNotEmpty) {
          _subtitle = '${superLiked.first.category.toUpperCase()} Enthusiast';
        }
      });
    }
  }

  Future<void> _toggleFollow() async {
    final currentUid = _auth.currentUser!.uid;
    final docId = '${currentUid}_$_uid';
    final ref = _firestore.collection('follows').doc(docId);

    if (_isFollowing) {
      await ref.delete();
      setState(() {
        _isFollowing = false;
        _followersCount--;
      });
    } else {
      await ref.set({
        'follower': currentUid,
        'followerName': _auth.currentUser?.displayName ?? 'User',
        'followerPhoto': _auth.currentUser?.photoURL ?? '',
        'following': _uid,
        'followingName': _displayName,
        'followingPhoto': _photoUrl ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      setState(() {
        _isFollowing = true;
        _followersCount++;
      });
    }
  }

  void _navToFollow(String type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FollowListScreen(userId: _uid, listType: type),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeProv = Provider.of<ThemeProvider>(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppBar(
        transparent: true,
        showLogo: !_isOwnProfile, // Hide logo if viewing self, just show settings
        actions: _isOwnProfile
            ? [
                IconButton(
                  icon: Icon(themeProv.isDarkMode ? Icons.light_mode : Icons.dark_mode, color: const Color(0xFF673AB7)),
                  onPressed: () => themeProv.toggleTheme(),
                ),
                IconButton(
                  icon: const Icon(Icons.settings, color: Color(0xFF673AB7)),
                  onPressed: () => AuthService.signOut(),
                ),
              ]
            : null,
      ),
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverToBoxAdapter(
            child: Container(
              color: Colors.transparent,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Column(
                children: [
                  // Avatar with Ring & Badge
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF673AB7), width: 3), // Purple Ring
                        ),
                        child: CircleAvatar(
                          radius: 46,
                          backgroundImage: _photoUrl != null && _photoUrl!.isNotEmpty
                              ? NetworkImage(_photoUrl!)
                              : null,
                          backgroundColor: Colors.deepPurple.shade50,
                          child: _photoUrl == null || _photoUrl!.isEmpty
                              ? Text(
                                  _displayName.isNotEmpty ? _displayName[0].toUpperCase() : 'U',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    color: Color(0xFF673AB7),
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF673AB7),
                            shape: BoxShape.circle,
                            border: Border.all(color: theme.scaffoldBackgroundColor, width: 3),
                          ),
                          child: const Icon(Icons.verified, color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _displayName,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _subtitle,
                    style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6), fontSize: 13),
                  ),
                  const SizedBox(height: 32),

                  // Stats Grid (2x2 style)
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => SavedHobbiesScreen(title: 'LIKED', hobbies: _liked, prefKey: 'liked')));
                          },
                          child: _StatCard(label: 'LIKED', count: _liked.length.toString(), color: const Color(0xFF673AB7)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => SavedHobbiesScreen(title: 'SUPER-LIKED', hobbies: _superLiked, prefKey: 'super_liked')));
                          },
                          child: _StatCard(label: 'SUPER-LIKED', count: _superLiked.length.toString(), color: const Color(0xFF9C27B0)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _navToFollow('followers'),
                          child: _StatCard(label: 'FOLLOWERS', count: '${_followersCount >= 1000 ? '${(_followersCount / 1000).toStringAsFixed(1)}k' : _followersCount}', color: theme.colorScheme.onSurface),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _navToFollow('following'),
                          child: _StatCard(label: 'FOLLOWING', count: _followingCount.toString(), color: theme.colorScheme.onSurface),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Follow button (only on other profiles)
                  if (!_isOwnProfile)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _toggleFollow,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isFollowing
                                ? theme.colorScheme.surfaceVariant
                                : const Color(0xFF673AB7),
                            foregroundColor:
                                _isFollowing ? theme.colorScheme.onSurface : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: Text(_isFollowing ? 'Following' : 'Follow', style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabBarDelegate(
              TabBar(
                controller: _tabController,
                labelColor: const Color(0xFF673AB7),
                unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.4),
                indicatorColor: const Color(0xFF673AB7),
                indicatorWeight: 3,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                tabs: const [
                  Tab(text: 'Posts'),
                  Tab(text: 'Learned'),
                  Tab(text: 'Following'),
                ],
              ),
              theme.scaffoldBackgroundColor,
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _UserPostsView(userId: _uid),
            _LearnedHobbiesView(liked: _liked, superLiked: _superLiked),
            _FollowingListView(userId: _uid),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String count;
  final Color color;

  const _StatCard({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 10, letterSpacing: 1.0, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// ── Saved Hobbies Screen ──────────────────────────────────────────
class SavedHobbiesScreen extends StatefulWidget {
  final String title;
  final List<Hobby> hobbies;
  final String prefKey;

  const SavedHobbiesScreen({required this.title, required this.hobbies, required this.prefKey});

  @override
  State<SavedHobbiesScreen> createState() => _SavedHobbiesScreenState();
}

class _SavedHobbiesScreenState extends State<SavedHobbiesScreen> {
  List<Hobby> _unfinishedSaved = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUnfinished();
  }

  Future<void> _loadUnfinished() async {
    final prefs = await SharedPreferences.getInstance();
    
    final user = FirebaseAuth.instance.currentUser;
    List<Hobby> validHobbies = [];
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('swipes').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        final actionToLookFor = widget.prefKey == 'liked' ? 'like' : 'superlike';
        for (var hobby in sampleHobbies) {
           if (data.containsKey(hobby.name) && data[hobby.name] == actionToLookFor) {
              validHobbies.add(hobby);
           }
        }
      }
    }
    if (validHobbies.isEmpty && user == null) {
       validHobbies = widget.hobbies;
    }

    final uniqueSaved = validHobbies.fold<List<Hobby>>([], (prev, element) {
      if (!prev.any((e) => e.name == element.name)) prev.add(element);
      return prev;
    });

    List<Hobby> pending = [];
    for (var h in uniqueSaved) {
      final savedProgress = prefs.getStringList('progress_${h.name}');
      final stepCount = h.steps?.length ?? 5;
      if (savedProgress == null || savedProgress.where((e) => e == 'true').length < stepCount) {
        pending.add(h);
      }
    }

    if (mounted) {
      setState(() {
        _unfinishedSaved = pending;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget body;

    if (_isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_unfinishedSaved.isEmpty) {
      body = Center(
        child: Text(
          'No saved hobbies yet.',
          style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5)),
        ),
      );
    } else {
      body = GridView.builder(
        padding: const EdgeInsets.all(24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.85,
        ),
        itemCount: _unfinishedSaved.length,
        itemBuilder: (_, i) => _SavedCard(
           hobby: _unfinishedSaved[i],
           onChanged: _loadUnfinished,
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: theme.colorScheme.primary,
      ),
      body: body,
    );
  }
}

class _SavedCard extends StatefulWidget {
  final Hobby hobby;
  final VoidCallback? onChanged;
  const _SavedCard({required this.hobby, this.onChanged});

  @override
  State<_SavedCard> createState() => _SavedCardState();
}

class _SavedCardState extends State<_SavedCard> {
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('progress_${widget.hobby.name}');
    final stepCount = widget.hobby.steps?.length ?? 5;
    if (saved != null && saved.length == stepCount) {
      final completed = saved.where((e) => e == 'true').length;
      if (mounted) setState(() => _progress = completed / stepCount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () async {
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => HowToLearnSheet(hobby: widget.hobby),
        );
        await _loadProgress(); // Refresh progress locally upon sheet close
        widget.onChanged?.call(); // Refresh parent view
      },
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                widget.hobby.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: Colors.grey[800]),
              ),
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black87],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              // Text at bottom
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Text(
                  widget.hobby.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    height: 1.2,
                  ),
                ),
              ),
              // Mini Progress Bar pinned to bottom
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 5,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation(
                    _progress == 1.0 ? Colors.green : const Color(0xFF673AB7),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── How To Learn Interactive Sheet ─────────────────────────────────
class HowToLearnSheet extends StatefulWidget {
  final Hobby hobby;
  const HowToLearnSheet({super.key, required this.hobby});

  @override
  State<HowToLearnSheet> createState() => HowToLearnSheetState();
}

class HowToLearnSheetState extends State<HowToLearnSheet> {
  SharedPreferences? _prefs;
  late List<bool> _steps;
  String _selectedGenre = 'All';
  
  List<String> get _stepLabels => widget.hobby.steps ?? [
    "Research gear & basics",
    "Find a local class or group",
    "Attend your first session",
    "Practice consistently for a month",
    "Master the fundamentals"
  ];

  @override
  void initState() {
    super.initState();
    _steps = List.generate(_stepLabels.length, (index) => false);
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs?.getStringList('progress_${widget.hobby.name}');
    if (saved != null && saved.length == _stepLabels.length) {
      if (mounted) {
        setState(() {
          _steps = saved.map((e) => e == 'true').toList();
        });
      }
    }
  }

  Future<void> _unlearn() async {
     final prefs = await SharedPreferences.getInstance();
     await prefs.remove('progress_${widget.hobby.name}');

     final user = FirebaseAuth.instance.currentUser;
     if (user != null) {
       await FirebaseFirestore.instance.collection('swipes').doc(user.uid).update({
         widget.hobby.name: FieldValue.delete(),
       });
     }
     
     if (mounted) Navigator.pop(context);
  }

  Future<void> _toggleStep(int index) async {
    setState(() {
      _steps[index] = !_steps[index];
    });
    if (_prefs != null) {
      await _prefs!.setStringList(
        'progress_${widget.hobby.name}',
        _steps.map((e) => e.toString()).toList(),
      );
    }
  }

  Widget _buildTrendingBooks(ThemeData theme) {
    final allBooks = [
      {
        'title': 'Atomic Habits',
        'author': 'James Clear',
        'genre': 'Self-Help',
        'img': 'https://covers.openlibrary.org/b/id/10855146-M.jpg',
        'url': 'https://www.amazon.com/Atomic-Habits-Proven-Build-Break/dp/0735211299'
      },
      {
        'title': 'Dune',
        'author': 'Frank Herbert',
        'genre': 'Sci-Fi',
        'img': 'https://covers.openlibrary.org/b/id/12836261-M.jpg',
        'url': 'https://www.amazon.com/Dune-Frank-Herbert/dp/0441172717'
      },
      {
        'title': 'The Alchemist',
        'author': 'Paulo Coelho',
        'genre': 'Fiction',
        'img': 'https://covers.openlibrary.org/b/id/8259439-M.jpg',
        'url': 'https://www.amazon.com/Alchemist-Paulo-Coelho/dp/0062315005'
      },
      {
        'title': 'Project Hail Mary',
        'author': 'Andy Weir',
        'genre': 'Sci-Fi',
        'img': 'https://covers.openlibrary.org/b/id/10521270-M.jpg',
        'url': 'https://www.amazon.com/Project-Hail-Mary-Andy-Weir/dp/0593135202'
      },
      {
        'title': 'Think and Grow Rich',
        'author': 'Napoleon Hill',
        'genre': 'Self-Help',
        'img': 'https://covers.openlibrary.org/b/id/8258380-M.jpg',
        'url': 'https://www.amazon.com/Think-Grow-Rich-Landmark-Bestseller/dp/1585424331'
      },
    ];

    final genres = ['All', 'Self-Help', 'Sci-Fi', 'Fiction'];
    final books = _selectedGenre == 'All' 
        ? allBooks 
        : allBooks.where((b) => b['genre'] == _selectedGenre).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              '🔥 Trending Books',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Genre Chips
          SizedBox(
            height: 32,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: genres.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final genre = genres[index];
                final isSelected = _selectedGenre == genre;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedGenre = genre;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF673AB7) : theme.dividerColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF673AB7) : theme.dividerColor,
                      ),
                    ),
                    child: Text(
                      genre,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: books.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (_, index) {
                final book = books[index];
                return GestureDetector(
                  onTap: () => launchUrl(Uri.parse(book['url']!)),
                  child: SizedBox(
                    width: 110,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              image: DecorationImage(
                                image: NetworkImage(book['img']!),
                                fit: BoxFit.cover,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          book['title']!,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          book['author']!,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completedCount = _steps.where((e) => e).length;
    final progress = completedCount / _steps.length;

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Image with progress
          Stack(
            alignment: Alignment.bottomLeft,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                child: SizedBox(
                  width: double.infinity,
                  height: 200,
                  child: Image.network(
                    widget.hobby.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: Colors.grey[800]),
                  ),
                ),
              ),
              Container(
                height: 200,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black87],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.hobby.name,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.hobby.description,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          // Progress Bar
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation(
              progress == 1.0 ? Colors.green : const Color(0xFF673AB7),
            ),
          ),
          
          // Step List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: _steps.length,
              itemBuilder: (context, i) {
                final isDone = _steps[i];
                return Column(
                  children: [
                    GestureDetector(
                      onTap: () => _toggleStep(i),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDone 
                              ? const Color(0xFF673AB7).withOpacity(0.05) 
                              : theme.scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDone 
                                ? const Color(0xFF673AB7).withOpacity(0.3)
                                : theme.dividerColor.withOpacity(0.5),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDone ? const Color(0xFF673AB7) : Colors.transparent,
                                border: Border.all(
                                  color: isDone ? Colors.transparent : Colors.grey.shade400,
                                  width: 2,
                                ),
                              ),
                              child: isDone
                                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                _stepLabels[i],
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: isDone ? FontWeight.bold : FontWeight.w500,
                                  color: isDone 
                                      ? const Color(0xFF673AB7)
                                      : theme.colorScheme.onSurface,
                                  decoration: isDone ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (i == 0 && widget.hobby.name == 'Book Reading') ...[
                      _buildTrendingBooks(theme),
                    ] else if (i == 0) ...[
                      // Affiliate Inject 1: Quick Commerce
                      _buildAffiliateCTA(
                        icon: Icons.flash_on,
                        label: 'Get Supplies in 10 Mins on Blinkit',
                        url: 'https://blinkit.com/s/?q=${Uri.encodeComponent(widget.hobby.name)}',
                      ),
                      // Affiliate Inject 2: Traditional E-commerce
                      _buildAffiliateCTA(
                        icon: Icons.shopping_bag,
                        label: 'Shop Full Starter Kits on Amazon',
                        url: 'https://www.amazon.com/s?k=${Uri.encodeComponent(widget.hobby.name)}+starter+kit',
                      ),
                    ],
                    if (i == 1) // Affiliate Inject 2
                      _buildAffiliateCTA(
                        icon: Icons.location_on,
                        label: 'Find Local Classes on MindBody',
                        url: 'https://www.mindbodyonline.com/explore/search?q=${Uri.encodeComponent(widget.hobby.name)}',
                      ),
                  ],
                );
              },
            ),
          ),
          
          const SizedBox(height: 16),
          // Unlearn & Unsave Button
          Center(
            child: TextButton.icon(
              onPressed: _unlearn,
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              label: const Text(
                'Unsave & Remove Hobby',
                 style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                backgroundColor: Colors.red.withOpacity(0.05),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildAffiliateCTA({required IconData icon, required String label, required String url}) {
    return GestureDetector(
      onTap: () => launchUrl(Uri.parse(url)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber.shade200),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.amber.shade800, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber.shade900,
                ),
              ),
            ),
            Icon(Icons.open_in_new, color: Colors.amber.shade800, size: 14),
          ],
        ),
      ),
    );
  }
}

// ── Taste Profile Viz ─────────────────────────────────────────────
class _TasteProfile extends StatelessWidget {
  final Map<String, double> profile;
  const _TasteProfile({required this.profile});

  static const List<Color> _barColors = [
    Color(0xFF673AB7), // Deep Purple
    Color(0xFF9C27B0), // Purple
    Color(0xFF00BFA5), // Teal
    Color(0xFFE91E63), // Pink
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (profile.isEmpty) {
      return Center(
        child: Text(
          'Swipe more to generate your profile!',
          style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5)),
        ),
      );
    }

    final maxScore = profile.values.reduce((a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Taste Profile',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
            ),
            const Icon(Icons.insights, color: Color(0xFF673AB7)),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(
            children: profile.entries.toList().asMap().entries.map((entry) {
              final i = entry.key;
              final e = entry.value;
              final color = _barColors[i % _barColors.length];
              final percent = (e.value / maxScore) * 100;
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(e.key.toUpperCase(),
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.0, color: theme.colorScheme.onSurface)),
                        Text(
                          '${percent.toInt()}%',
                          style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: e.value / maxScore,
                        minHeight: 10,
                        backgroundColor: color.withOpacity(0.1),
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ── Tab bar delegate ──────────────────────────────────────────────
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color bgColor;
  const _TabBarDelegate(this.tabBar, this.bgColor);

  @override
  Widget build(_, __, ___) => Container(
    color: bgColor,
    child: tabBar,
  );

  @override
  double get maxExtent => tabBar.preferredSize.height;
  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => oldDelegate.bgColor != bgColor;
}

// ── Following List View ──────────────────────────────────────────
class _FollowingListView extends StatelessWidget {
  final String userId;
  const _FollowingListView({required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('follows')
          .where('follower', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Error loading following.'));
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('Not following anyone yet.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final name = data['followingName'] ?? 'Unknown Buddy';
            final avatarUrl = data['followingPhoto'] ?? 'https://i.pravatar.cc/150?img=11';
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: _buildBuddyRow(
                context,
                userId: data['following'] ?? '',
                name: name,
                status: 'Active recently',
                avatarUrl: avatarUrl,
                buttonText: 'Chat',
                isPrimaryAction: true,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBuddyRow(BuildContext context, {required String userId, required String name, required String status, required String avatarUrl, required String buttonText, required bool isPrimaryAction}) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => BuddyProfileScreen(
          userId: userId,
          userName: name,
          userPhoto: avatarUrl,
        )));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundImage: NetworkImage(avatarUrl),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () {
                if (buttonText == 'Chat') {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const ChatScreen()));
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: isPrimaryAction ? const Color(0xFF673AB7) : theme.colorScheme.secondary,
                foregroundColor: isPrimaryAction ? Colors.white : Colors.black87,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isPrimaryAction) ...[
                    const Icon(Icons.chat_bubble, size: 14),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    buttonText,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── User Posts View ───────────────────────────────────────────────
class _UserPostsView extends StatelessWidget {
  final String userId;
  const _UserPostsView({required this.userId});

  void _showAddPostSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _AddPostSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('memories')
          .where('userId', isEqualTo: userId)
          // Removed .orderBy to avoid requiring a composite index in Firestore
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error loading posts. ${snapshot.error}'));
        }
        
        final docs = snapshot.data?.docs.toList() ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('No posts yet.'));
        }
        
        // Sort locally by createdAt descending
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          Timestamp? t1 = aData['createdAt'] as Timestamp?;
          Timestamp? t2 = bData['createdAt'] as Timestamp?;
          if (t1 == null || t2 == null) return 0;
          return t2.compareTo(t1);
        });

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            return PostCard(
              postId: docs[index].id,
              authorId: data['userId'] ?? '',
              authorName: data['userName'] ?? 'Unknown',
              authorAvatar: data['userPhoto'] ?? 'https://i.pravatar.cc/150?img=11',
              imageUrl: data['imageUrl'] ?? 'https://images.unsplash.com/photo-1544816155-12df9643f363?w=600&q=80',
              caption: data['caption'] ?? '',
              time: 'RECENT',
              initialLikes: data['likes'] ?? [],
            );
          },
        );
      },
    ),
      // Floating Action Button to Add Post
      Positioned(
        bottom: 24,
        right: 24,
        child: FloatingActionButton.extended(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (ctx) => const _AddPostSheet(),
            );
          },
          backgroundColor: const Color(0xFF673AB7),
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Add Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    ]);
  }
}

// ── Add Post Bottom Sheet ─────────────────────────────────────────
class _AddPostSheet extends StatefulWidget {
  const _AddPostSheet();

  @override
  State<_AddPostSheet> createState() => _AddPostSheetState();
}

class _AddPostSheetState extends State<_AddPostSheet> {
  final _captionController = TextEditingController();
  final _picker = ImagePicker();
  String? _imagePath;
  bool _isPosting = false;

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _imagePath = picked.path;
      });
    }
  }

  Future<void> _postMemory() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || (_imagePath == null && _captionController.text.isEmpty)) return;

    setState(() => _isPosting = true);

    try {
      await FirebaseFirestore.instance.collection('memories').add({
        'userId': user.uid,
        'userName': user.displayName ?? 'User',
        'userPhoto': user.photoURL ?? 'https://i.pravatar.cc/150?img=11',
        'imageUrl': _imagePath ?? '',
        'caption': _captionController.text.trim(),
        'likes': [],
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post added!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      setState(() => _isPosting = false);
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Create New Post',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                ),
                child: _imagePath != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.file(File(_imagePath!), fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo, size: 40, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          Text('Tap to select photo', style: TextStyle(color: Colors.grey.shade600)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _captionController,
              decoration: InputDecoration(
                hintText: 'Write a caption...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isPosting ? null : _postMemory,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF673AB7),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _isPosting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Share Post', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Learned Hobbies View ──────────────────────────────────────────
class _LearnedHobbiesView extends StatefulWidget {
  final List<Hobby> liked;
  final List<Hobby> superLiked;

  const _LearnedHobbiesView({required this.liked, required this.superLiked});

  @override
  State<_LearnedHobbiesView> createState() => _LearnedHobbiesViewState();
}

class _LearnedHobbiesViewState extends State<_LearnedHobbiesView> {
  List<Hobby> _learned = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLearned();
  }

  Future<void> _loadLearned() async {
    final prefs = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;
    List<Hobby> validHobbies = [];
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('swipes').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        for (var hobby in sampleHobbies) {
           if (data.containsKey(hobby.name) && (data[hobby.name] == 'like' || data[hobby.name] == 'superlike')) {
              validHobbies.add(hobby);
           }
        }
      }
    }
    if (validHobbies.isEmpty && user == null) {
       validHobbies = [...widget.superLiked, ...widget.liked];
    }

    final uniqueSaved = validHobbies.fold<List<Hobby>>([], (prev, element) {
      if (!prev.any((e) => e.name == element.name)) prev.add(element);
      return prev;
    });

    List<Hobby> learned = [];
    for (var h in uniqueSaved) {
      final saved = prefs.getStringList('progress_${h.name}');
      final stepCount = h.steps?.length ?? 5;
      if (saved != null && saved.length == stepCount) {
        if (saved.where((e) => e == 'true').length == stepCount) {
          learned.add(h);
        }
      }
    }

    if (mounted) {
      setState(() {
        _learned = learned;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_learned.isEmpty) {
      return Center(
        child: Text('No learned hobbies yet.', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 0.85,
      ),
      itemCount: _learned.length,
      itemBuilder: (_, i) => _SavedCard(
        hobby: _learned[i],
        onChanged: _loadLearned,
      ),
    );
  }
}
