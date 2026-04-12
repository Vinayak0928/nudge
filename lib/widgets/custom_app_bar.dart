import 'package:flutter/material.dart';
import '../screens/profile_screen.dart';
import '../screens/hobby_search_delegate.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final List<Widget>? actions;
  final bool showLogo;
  final bool transparent;

  const CustomAppBar({
    super.key,
    this.actions,
    this.showLogo = true,
    this.transparent = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: transparent ? Colors.transparent : Theme.of(context).colorScheme.surface,
      surfaceTintColor: Colors.transparent, // Prevents Material 3 tinting
      elevation: 0,
      centerTitle: false,
      title: showLogo ? const _NudgeLogo() : null,
      actions: [
        ...?actions,
        IconButton(
          icon: Icon(
            Icons.search,
            color: Theme.of(context).colorScheme.primary,
            size: 26,
          ),
          onPressed: () {
            showSearch(
              context: context,
              delegate: HobbySearchDelegate(),
            );
          },
        ),
        IconButton(
          icon: Icon(
            Icons.notifications_active,
            color: Theme.of(context).colorScheme.primary, // Deep purple
            size: 26,
          ),
          onPressed: () {},
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _NudgeLogo extends StatelessWidget {
  const _NudgeLogo();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Stack(
            children: [
              Positioned(
                top: 2,
                left: 0,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF673AB7),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                bottom: 2,
                left: 2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Color(0xFF673AB7),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                bottom: 6,
                right: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: Color(0xFF7E57C2),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'Nudge',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            letterSpacing: -0.8,
            color: Color(0xFF673AB7), // deep purple core accent
          ),
        ),
      ],
    );
  }
}
