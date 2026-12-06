import 'package:flutter/material.dart';
import '../data/world.dart';
import 'theme.dart';

/// Searchable list of every country with its flag (and dial code when [dial] is true).
Future<World?> pickWorld(BuildContext context, {String title = 'Choose your country', bool dial = false}) {
  var q = '';
  final all = worldSorted();
  return showModalBottomSheet<World>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        final s = q.toLowerCase().replaceAll('+', '');
        final list = all.where((w) => w.name.toLowerCase().contains(s) || w.dial.replaceAll('+', '').startsWith(s) || w.iso.toLowerCase() == s).toList();
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * .8,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: FrText.display(size: 26)),
                const SizedBox(height: 12),
                TextField(onChanged: (v) => set(() => q = v), decoration: InputDecoration(hintText: dial ? 'Search country or code' : 'Search country', prefixIcon: const Icon(Icons.search_rounded))),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                itemCount: list.length,
                itemBuilder: (_, i) => ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  leading: Text(list[i].flag, style: const TextStyle(fontSize: 26)),
                  title: Text(list[i].name, style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w600)),
                  trailing: dial ? Text(list[i].dial, style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w700)) : null,
                  onTap: () => Navigator.pop(ctx, list[i]),
                ),
              ),
            ),
          ]),
        );
      },
    ),
  );
}
