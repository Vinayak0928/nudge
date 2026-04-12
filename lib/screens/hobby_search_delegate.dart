import 'package:flutter/material.dart';
import '../models/hobby.dart';
import 'profile_screen.dart'; // To access HowToLearnSheet

class HobbySearchDelegate extends SearchDelegate {
  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5)),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear, color: Color(0xFF673AB7)),
          onPressed: () => query = '',
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back, color: Color(0xFF673AB7)),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final theme = Theme.of(context);
    List<Hobby> results = sampleHobbies;

    if (query.isNotEmpty) {
      results = sampleHobbies.where((hobby) {
        final lowerQuery = query.toLowerCase();
        return hobby.name.toLowerCase().contains(lowerQuery) ||
               hobby.category.toLowerCase().contains(lowerQuery);
      }).toList();
    }

    if (results.isEmpty) {
      return Center(
        child: Text(
          "No hobbies found.",
          style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5)),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final hobby = results[index];
        return Card(
          elevation: 0,
          color: theme.colorScheme.surface,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 50,
                height: 50,
                child: Image.network(
                  hobby.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(color: Colors.grey[800]),
                ),
              ),
            ),
            title: Text(
              hobby.name,
              style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
            ),
            subtitle: Text(
              hobby.category.toUpperCase(),
              style: const TextStyle(fontSize: 10, color: Color(0xFF673AB7), fontWeight: FontWeight.w800),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
            onTap: () {
              // We do not close the search; we just push the bottom sheet!
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => HowToLearnSheet(hobby: hobby),
              );
            },
          ),
        );
      },
    );
  }
}
