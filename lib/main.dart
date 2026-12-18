import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';
import 'games/spy_game_screen.dart';
import 'models/playvirse_models.dart';
import 'widgets/avatar_badge.dart';

const String supabaseUrl = '';
const String supabaseAnonKey = '';
const int zegoAppId = 0;
const String zegoAppSign = '';

bool get isSupabaseReady => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

String firstLetter(String text) {
  final trimmed = text.trim();
  return trimmed.isEmpty ? 'P' : trimmed.substring(0, 1).toUpperCase();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PlayvirseApp());
  unawaited(initServices());
}

Future<void> initServices() async {
  try {
    await MobileAds.instance.initialize();
  } catch (e) {
    debugPrint('MobileAds init error: $e');
  }
  if (isSupabaseReady) {
    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    } catch (e) {
      debugPrint('Supabase init error: $e');
    }
  }
}

class PlayvirseApp extends StatelessWidget {
  const PlayvirseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Playvirse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF140F2D),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B5CF6),
          brightness: Brightness.dark,
        ),
      ),
      home: const PlayvirseHomeShell(),
    );
  }
}

class PlayvirseHomeShell extends StatefulWidget {
  const PlayvirseHomeShell({super.key});

  @override
  State<PlayvirseHomeShell> createState() => PlayvirseHomeShellState();
}

class PlayvirseHomeShellState extends State<PlayvirseHomeShell> {
  int tabIndex = 0;
  int coins = 100;
  AvatarStyle avatar = const AvatarStyle();
  late String playerName = 'Player_${1000 + Random().nextInt(9000)}';
  late final String playerId = 'pv_${playerName.toLowerCase()}';
  bool syncing = false;
  RewardedAd? rewardedAd;
  bool loadingAd = false;
  static const String testAdId = 'ca-app-pub-3940256099942544/5224354917';

  final TextEditingController postCtrl = TextEditingController();
  final List<SquarePostItem> posts = [
    const SquarePostItem(
      id: 'p1',
      authorName: 'Aarav',
      timeAgo: '2m ago',
      caption: "Who's the Spy room open hai, 2 seats khali hain!",
      likes: 12,
    ),
    const SquarePostItem(
      id: 'p2',
      authorName: 'Meera',
      timeAgo: '15m ago',
      caption: 'GK Rapid Fire me aaj 6/6 sahi jawab diye.',
      likes: 19,
    ),
  ];

  final List<(String, String, String)> chats = const [
    ('Aarav', 'Agla Spy round start karein?', 'Now'),
    ('Meera', 'Rose gift ke liye thanks!', '8m'),
    ('Rohan', 'Raat 9 baje mic party room me milte hain.', '1h'),
  ];

  @override
  void initState() {
    super.initState();
    loadAd();
    syncCloud();
  }

  Future<void> syncCloud() async {
    if (!isSupabaseReady) return;
    if (mounted) setState(() => syncing = true);
    try {
      final db = Supabase.instance.client;
      final row = await db
          .from('profiles')
          .select('coins, display_name')
          .eq('id', playerId)
          .maybeSingle();
      if (row == null) {
        await db.from('profiles').insert({
          'id': playerId,
          'display_name': playerName,
          'coins': coins,
        });
      } else if (mounted) {
        setState(() {
          coins = (row['coins'] as int?) ?? coins;
          playerName = (row['display_name'] as String?) ?? playerName;
        });
      }
    } catch (e) {
      debugPrint('Supabase sync error: $e');
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  Future<void> saveCoins(int nextCoins) async {
    final safeCoins = nextCoins < 0 ? 0 : nextCoins;
    if (mounted) setState(() => coins = safeCoins);
    if (!isSupabaseReady) return;
    try {
      await Supabase.instance.client.from('profiles').upsert({
        'id': playerId,
        'display_name': playerName,
        'coins': safeCoins,
      });
    } catch (e) {
      debugPrint('Supabase save error: $e');
    }
  }

  void loadAd() {
    if (loadingAd) return;
    loadingAd = true;
    RewardedAd.load(
      adUnitId: testAdId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          rewardedAd = ad;
          loadingAd = false;
        },
        onAdFailedToLoad: (error) {
          rewardedAd = null;
          loadingAd = false;
        },
      ),
    );
  }

  void watchAd() {
    final ad = rewardedAd;
    if (ad == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ad load ho raha hai, thodi der baad try karein.')),
      );
      loadAd();
      return;
    }
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        rewardedAd = null;
        loadAd();
      },
      onAdFailedToShowFullScreenContent: (a, error) {
        a.dispose();
        rewardedAd = null;
        loadAd();
      },
    );
    ad.show(onUserEarnedReward: (adView, reward) => saveCoins(coins + 50));
  }

  Future<void> openGame(PartyGameItem game) async {
    if (game.id == 'spy') {
      final updatedCoins = await Navigator.push<int>(
        context,
        MaterialPageRoute<int>(
          builder: (ctx) => SpyGameScreen(
            playerName: playerName,
            initialCoins: coins,
          ),
        ),
      );
      if (updatedCoins != null) await saveCoins(updatedCoins);
      return;
    }
    if (game.id == 'quiz') {
      await openRoom(kVoiceRooms.first);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${game.title} agle update me add hoga!')),
    );
  }

  Future<void> openRoom(VoiceRoomItem room) async {
    final updatedCoins = await Navigator.push<int>(
      context,
      MaterialPageRoute<int>(
        builder: (ctx) => PartyRoomScreen(
          room: room,
          playerId: playerId,
          playerName: playerName,
          avatar: avatar,
          initialCoins: coins,
        ),
      ),
    );
    if (updatedCoins != null) await saveCoins(updatedCoins);
  }

  Future<void> customizeAvatar() async {
    final next = await showAvatarCustomizerDialog(context, avatar);
    if (next != null && mounted) {
      setState(() => avatar = next);
    }
  }

  void editName() {
    final ctrl = TextEditingController(text: playerName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E163B),
        title: const Text('Apna Naam Badlein'),
        content: TextField(controller: ctrl, maxLength: 18),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = ctrl.text.trim();
              if (v.isNotEmpty) {
                setState(() => playerName = v);
                saveCoins(coins);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  void publishPost() {
    final text = postCtrl.text.trim();
    if (text.isEmpty) return;
    postCtrl.clear();
    setState(() {
      posts.insert(
        0,
        SquarePostItem(
          id: 'p_${DateTime.now().millisecondsSinceEpoch}',
          authorName: playerName,
          timeAgo: 'Just now',
          caption: text,
          likes: 0,
        ),
      );
    });
  }

  @override
  void dispose() {
    rewardedAd?.dispose();
    postCtrl.dispose();
    super.dispose();
  }

  Widget buildHeader() {
    final coinText = syncing ? '...' : '$coins';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4C1D95), Color(0xFF7E22CE), Color(0xFFDB2777)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: customizeAvatar,
            child: AvatarBadge(style: avatar, radius: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: editName,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    isSupabaseReady ? 'Lv.1 • Cloud Sync ON' : 'Lv.1 • Avatar tap karein',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black38,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.7)),
            ),
            child: Row(
              
