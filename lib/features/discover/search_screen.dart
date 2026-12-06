import 'package:flutter/material.dart';
import '../../core/ads.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../state/app_state.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final res = AppState.I.books.where((b) => _q.isEmpty || '${b.title} ${b.author} ${b.genre} ${b.tags.join(' ')}'.toLowerCase().contains(_q.toLowerCase())).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
              Expanded(
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => _q = v),
                  decoration: InputDecoration(hintText: 'Search stories, authors, tags', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: FrColors.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: FrColors.line)), contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
                ),
              ),
            ]),
          ),
          Expanded(child: res.isEmpty ? Center(child: Text('No stories found', style: FrText.body())) : ListView(children: withAds([for (final b in res) BookRow(b)]))),
        ]),
      ),
    );
  }
}
