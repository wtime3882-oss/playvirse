import 'package:flutter/material.dart';

class AvatarStyle {
  final int skinIndex;
  final int hairIndex;
  final int accessoryIndex;
  final int frameColorIndex;

  const AvatarStyle({
    this.skinIndex = 0,
    this.hairIndex = 0,
    this.accessoryIndex = 0,
    this.frameColorIndex = 0,
  });

  AvatarStyle copyWith({
    int? skinIndex,
    int? hairIndex,
    int? accessoryIndex,
    int? frameColorIndex,
  }) {
    return AvatarStyle(
      skinIndex: skinIndex ?? this.skinIndex,
      hairIndex: hairIndex ?? this.hairIndex,
      accessoryIndex: accessoryIndex ?? this.accessoryIndex,
      frameColorIndex: frameColorIndex ?? this.frameColorIndex,
    );
  }

  static const List<Color> skinTones = [
    Color(0xFFF6D5B8),
    Color(0xFFE7B892),
    Color(0xFFC98E63),
    Color(0xFF8D5524),
  ];

  static const List<Color> hairColors = [
    Color(0xFF1F1A24),
    Color(0xFF6D28D9),
    Color(0xFFDB2777),
    Color(0xFFD97706),
  ];

  static const List<IconData> accessories = [
    Icons.auto_awesome,
    Icons.headphones,
    Icons.workspace_premium,
    Icons.favorite,
  ];

  static const List<Color> frameColors = [
    Color(0xFFA78BFA),
    Color(0xFFF472B6),
    Color(0xFFFBBF24),
    Color(0xFF2DD4BF),
  ];
}

class PartyGameItem {
  final String id;
  final String title;
  final String subtitle;
  final String playersLabel;
  final IconData icon;
  final Color startColor;
  final Color endColor;

  const PartyGameItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.playersLabel,
    required this.icon,
    required this.startColor,
    required this.endColor,
  });
}

class VoiceRoomItem {
  final String id;
  final String title;
  final String hostName;
  final String tag;
  final int activeSeats;
  final int maxSeats;
  final Color startColor;
  final Color endColor;

  const VoiceRoomItem({
    required this.id,
    required this.title,
    required this.hostName,
    required this.tag,
    required this.activeSeats,
    required this.maxSeats,
    required this.startColor,
    required this.endColor,
  });
}

class SquarePostItem {
  final String id;
  final String authorName;
  final String timeAgo;
  final String caption;
  final int likes;
  final bool isLiked;

  const SquarePostItem({
    required this.id,
    required this.authorName,
    required this.timeAgo,
    required this.caption,
    required this.likes,
    this.isLiked = false,
  });

  SquarePostItem toggleLike() {
    final nextLiked = !isLiked;
    return SquarePostItem(
      id: id,
      authorName: authorName,
      timeAgo: timeAgo,
      caption: caption,
      likes: nextLiked ? likes + 1 : (likes > 0 ? likes - 1 : 0),
      isLiked: nextLiked,
    );
  }
}

class GiftCatalogItem {
  final String id;
  final String name;
  final int coinCost;
  final IconData icon;
  final Color color;

  const GiftCatalogItem({
    required this.id,
    required this.name,
    required this.coinCost,
    required this.icon,
    required this.color,
  });
}

const List<PartyGameItem> kPartyGames = [
  PartyGameItem(
    id: 'spy',
    title: "Who's the Spy",
    subtitle: 'Hint do, spy pakdo',
    playersLabel: '4-8 Players',
    icon: Icons.visibility,
    startColor: Color(0xFF7C3AED),
    endColor: Color(0xFFEC4899),
  ),
  PartyGameItem(
    id: 'draw',
    title: 'Draw & Guess',
    subtitle: 'Banao aur pehchano',
    playersLabel: '2-8 Players',
    icon: Icons.brush,
    startColor: Color(0xFF0284C7),
    endColor: Color(0xFF2DD4BF),
  ),
  PartyGameItem(
    id: 'werewolf',
    title: 'Space Werewolf',
    subtitle: 'Night role & voting',
    playersLabel: '6-10 Players',
    icon: Icons.nightlight_round,
    startColor: Color(0xFF4338CA),
    endColor: Color(0xFF9333EA),
  ),
  PartyGameItem(
    id: 'quiz',
    title: 'GK Rapid Fire',
    subtitle: '15s fast trivia',
    playersLabel: '1-6 Players',
    icon: Icons.bolt,
    startColor: Color(0xFFEA580C),
    endColor: Color(0xFFFACC15),
  ),
];

const List<VoiceRoomItem> kVoiceRooms = [
  VoiceRoomItem(
    id: 'room_gk_1',
    title: 'GK Rapid Fire Arena',
    hostName: 'Aarav',
    tag: 'Quiz',
    activeSeats: 5,
    maxSeats: 8,
    startColor: Color(0xFF7C3AED),
    endColor: Color(0xFFEC4899),
  ),
  VoiceRoomItem(
    id: 'room_spy_2',
    title: 'Spy & Masti Adda',
    hostName: 'Meera',
    tag: 'Party',
    activeSeats: 6,
    maxSeats: 8,
    startColor: Color(0xFF0284C7),
    endColor: Color(0xFF38BDF8),
  ),
  VoiceRoomItem(
    id: 'room_music_3',
    title: 'Late Night Mic Chill',
    hostName: 'Rohan',
    tag: 'Music',
    activeSeats: 4,
    maxSeats: 8,
    startColor: Color(0xFFEA580C),
    endColor: Color(0xFFF59E0B),
  ),
];

const List<GiftCatalogItem> kGiftCatalog = [
  GiftCatalogItem(
    id: 'rose',
    name: 'Rose',
    coinCost: 20,
    icon: Icons.local_florist,
    color: Color(0xFFF43F5E),
  ),
  GiftCatalogItem(
    id: 'crown',
    name: 'Crown',
    coinCost: 50,
    icon: Icons.workspace_premium,
    color: Color(0xFFFBBF24),
  ),
  GiftCatalogItem(
    id: 'rocket',
    name: 'Rocket',
    coinCost: 120,
    icon: Icons.rocket_launch,
    color: Color(0xFF38BDF8),
  ),
];
