import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/buddy_service.dart';
import '../widgets/custom_app_bar.dart';

class BuddyScreen extends StatefulWidget {
  const BuddyScreen({super.key});
  @override
  State<BuddyScreen> createState() => _BuddyScreenState();
}

class _BuddyScreenState extends State<BuddyScreen> {
  String _suggestion = '';
  bool _loading = false;
  
  String _selected = 'Today';
  final List<String> _timeframes = ['Today', 'Tomorrow', 'Weekend'];
  
  String _energyLevel = 'Medium';
  final List<String> _energies = ['Low', 'Medium', 'High'];

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    setState(() {
      _loading = true;
      _suggestion = '';
    });
    final result = await BuddyService.getSuggestion(_selected.toLowerCase(), energy: _energyLevel);
    setState(() {
      _suggestion = result;
      _loading = false;
    });
  }

  Future<void> _saveTask() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _suggestion.isEmpty || _suggestion.startsWith('API error') || _suggestion.startsWith('Connection error')) return;

    try {
      await FirebaseFirestore.instance.collection('tasks').add({
        'userId': user.uid,
        'title': _suggestion,
        'isCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Task saved to your list!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving task: $e')));
    }
  }

  Future<void> _toggleTaskComplete(String taskId, bool currentStatus) async {
    await FirebaseFirestore.instance.collection('tasks').doc(taskId).update({
      'isCompleted': !currentStatus,
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const CustomAppBar(transparent: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Timeframe Pill Selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark 
                    ? const Color(0xFF2C2C3E)
                    : const Color(0xFFF6EEFA),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: _timeframes.map((t) {
                  final active = _selected == t;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selected = t);
                      _ask();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF673AB7) : Colors.transparent,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                              ]
                            : null,
                      ),
                      child: Text(
                        t,
                        style: TextStyle(
                          color: active 
                              ? Colors.white 
                              : theme.colorScheme.onSurface.withOpacity(0.6),
                          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),
            
            // Energy Level Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Energy Level: ',
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: theme.brightness == Brightness.dark 
                        ? const Color(0xFF2C2C3E)
                        : const Color(0xFFF6EEFA),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _energies.map((e) {
                      final active = _energyLevel == e;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _energyLevel = e);
                          _ask();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? const Color(0xFF673AB7) : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            e,
                            style: TextStyle(
                              color: active ? Colors.white : theme.colorScheme.onSurface.withOpacity(0.6),
                              fontWeight: active ? FontWeight.bold : FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Buddy Header
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundImage: const NetworkImage(
                      'https://api.dicebear.com/7.x/bottts/png?seed=buddy&backgroundColor=673AB7'), // Bot avatar
                  backgroundColor: Colors.deepPurple.shade100,
                ),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676), // Online dot
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.scaffoldBackgroundColor, width: 4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: theme.colorScheme.onSurface,
                  letterSpacing: -0.5,
                ),
                children: [
                  const TextSpan(text: 'Your Buddy is '),
                  TextSpan(
                    text: _loading ? 'thinking...' : 'here!',
                    style: const TextStyle(
                      color: Color(0xFF673AB7),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _loading 
                  ? 'Analyzing your past swipes & local weather'
                  : 'Based on your recent activity',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 32),

            // Magic Card
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(40.0),
                child: CircularProgressIndicator(color: Color(0xFF673AB7)),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.lightbulb, color: Color(0xFF673AB7), size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'DAILY NUDGE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: const Color(0xFF673AB7).withOpacity(0.8),
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.auto_awesome, color: Color(0xFFE0E0E0), size: 32),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildHighlightedText(_suggestion, theme),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _saveTask,
                        icon: const Icon(Icons.directions_run),
                        label: const Text("Let's do it", style: TextStyle(fontSize: 16)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF673AB7),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Why buddy picked this
            if (!_loading) ...[
              const SizedBox(height: 40),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'WHY BUDDY PICKED THIS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildReasonChip(Icons.fitness_center, 'Physical Intensity', theme),
                  const SizedBox(width: 12),
                  _buildReasonChip(Icons.wb_sunny, 'Perfect Weather', theme),
                ],
              ),
              const SizedBox(height: 48),

              // Active & Completed Tasks List
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'YOUR SAVED TASKS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (user != null)
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('tasks')
                      .where('userId', isEqualTo: user.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text('Error loading tasks: ${snapshot.error}');
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data!.docs.toList();
                    if (docs.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text("No tasks saved yet. Tell buddy 'Let's do it'!"),
                      );
                    }

                    docs.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      Timestamp? t1 = aData['createdAt'] as Timestamp?;
                      Timestamp? t2 = bData['createdAt'] as Timestamp?;
                      if (t1 == null || t2 == null) return 0;
                      return t2.compareTo(t1); // Descending
                    });

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final isCompleted = data['isCompleted'] ?? false;
                        final title = data['title'] ?? 'Task';
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          ),
                          child: CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            title: Text(
                              title,
                              style: TextStyle(
                                fontSize: 13,
                                decoration: isCompleted ? TextDecoration.lineThrough : null,
                                color: isCompleted ? Colors.grey : theme.colorScheme.onSurface,
                              ),
                            ),
                            value: isCompleted,
                            activeColor: const Color(0xFF673AB7),
                            onChanged: (val) {
                              _toggleTaskComplete(docs[index].id, isCompleted);
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
            ]
          ],
        ),
      ),
    );
  }

  // Parses raw text and highlights things roughly inside formatting
  Widget _buildHighlightedText(String text, ThemeData theme) {
    // If it's the raw suggestion, we'll cleanly render it.
    // For premium feel, we'll just style the whole thing beautifully and make basic guesses,
    // or just assume standard text since we can't reliably parse Groq NLP accurately without markdown.
    // We will render it as a soft paragraph.
    return Text(
      text,
      style: TextStyle(
        fontSize: 18,
        height: 1.6,
        color: theme.colorScheme.onSurface.withOpacity(0.8),
      ),
    );
  }

  Widget _buildReasonChip(IconData icon, String label, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF673AB7)),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
