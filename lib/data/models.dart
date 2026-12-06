import 'package:flutter/material.dart';

enum Monetisation { free, coins, tier }

class Book {
  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.genre,
    required this.blurb,
    required this.colors,
    required this.chapters,
    required this.reads,
    required this.rating,
    this.mono = Monetisation.free,
    this.freeChapters = 0,
    this.coinPrice = 20,
    this.tierNaira = 299,
    this.status = 'Ongoing',
    this.published = true,
    this.tags = const [],
    this.authorId = 'seed',
    this.cover,
    this.isShort = false,
    this.exclusive = false,
    this.fanfiction = false,
    this.featured = false,
    this.editorsPick = false,
    this.slots = const [],
    this.saves = 0,
    this.ageRating = '16+',
    this.warnings = const [],
    this.votes = 0,
    this.voters = 0,
    DateTime? created,
    DateTime? updated,
  })  : created = created ?? DateTime(2026, 9, 1),
        updated = updated ?? DateTime(2026, 11, 1);

  final String id;
  String title;
  String author;
  String authorId;
  String genre;
  String blurb;
  List<Color> colors;
  int chapters;
  int reads;
  double rating;
  Monetisation mono;
  int freeChapters;
  int coinPrice;
  int tierNaira;
  String status;
  bool published;
  List<String> tags;
  String? cover; // uploaded cover asset id
  final bool isShort, exclusive, featured, editorsPick, fanfiction;
  final List<String> slots; // promotion slots ticked by the editors
  final int saves;
  final String ageRating;
  final List<String> warnings;
  final int votes, voters;
  final DateTime created, updated;
  final chapterTitles = <int, String>{};

  String get monoLabel => switch (mono) {
        Monetisation.free => 'Free',
        Monetisation.coins => 'Coins',
        Monetisation.tier => 'Tier',
      };
}

class Post {
  Post({
    required this.id,
    required this.author,
    required this.body,
    this.pinned = false,
    this.likes = 0,
    this.poll,
    this.cover,
    DateTime? at,
    List<String>? comments,
  })  : at = at ?? DateTime.now(),
        comments = comments ?? [];

  final String id;
  final String author;
  String body;
  bool pinned;
  int likes;
  bool liked = false;
  bool mine = false;
  Poll? poll;
  List<Color>? cover;
  DateTime at;
  List<String> comments;
}

class Poll {
  Poll(this.options) : votes = List.filled(options.length, 0);
  final List<String> options;
  final List<int> votes;
  int? mine;
  int get total => votes.fold(0, (a, b) => a + b);
}

class AppNotification {
  AppNotification(this.text, this.icon, {DateTime? at, this.kind, this.ref}) : at = at ?? DateTime.now();
  final String? kind, ref;
  final String text;
  final IconData icon;
  final DateTime at;
  bool read = false;
}

class Review {
  Review(this.author, this.rating, this.body, {this.mine = false, this.reply});
  final String? reply;
  final String author;
  final int rating;
  final String body;
  final bool mine;
}

class Person {
  Person({this.avatar, this.bio});
  String? avatar; // 'p:N' bundled photo or uploaded asset id
  String? bio;
}

class WalletTx {
  WalletTx(this.kind, this.amount, this.note, this.at);
  final String kind;
  final int amount;
  final String note;
  final DateTime at;
}
