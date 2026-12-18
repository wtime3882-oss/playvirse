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

String _firstLetter(String text) {
  final trimmed = text.trim();
  return trimmed.isEmpty ? 'P' : trimmed.substring(0, 1).toUpperCase();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PlayvirseApp());
  unawaited(_initServices());
}

Future<void> _initServices() async {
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
  State<PlayvirseHomeShell> createState() => _PlayvirseHomeShellState();
}

class _PlayvirseHomeShellState extends State<PlayvirseHomeShell> {
  int _tabIndex = 0;
  int _coins = 100;
  AvatarStyle _avatar = const AvatarStyle();
  late String _playerName = 'Player_${1000 + Random().nextInt(9000)}';
  late final String _playerId = 'pv_${_playerName.toLowerCase()}';
  bool _syncing = false;
  RewardedAd? _rewardedAd;
  bool _loadingAd = false;
  static const String _testAdId = 'ca-app-pub-3940256099942544/5224354917';

  final TextEditingController _postCtrl = TextEditingController();
  final List<SquarePostItem> _posts = [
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

  final List<(String, String, String)> _chats = const [
    ('Aarav', 'Agla Spy round start karein?', 'Now'),
    ('Meera', 'Rose gift ke liye thanks!', '8m'),
    ('Rohan', 'Raat 9 baje mic party room me milte hain.', '1h'),
  ];

  @override
  void initState() {
    super.initState();
    _loadAd();
    _syncCloud();
  }

  Future<void> _syncCloud() async {
    if (!isSupabaseReady) return;
    if (mounted) setState(() => _syncing = true);
    try {
      final db = Supabase.instance.client;
      final row = await db
          .from('profiles')
          .select('coins, display_name')
          .eq('id', _playerId)
          .maybeSingle();
      if (row == null) {
        await db.from('profiles').insert({
          'id': _playerId,
          'display_name': _playerName,
          'coins': _coins,
        });
      } else if (mounted) {
        setState(() {
          _coins = (row['coins'] as int?) ?? _coins;
          _playerName = (row['display_name'] as String?) ?? _playerName;
        });
      }
    } catch (e) {
      debugPrint('Supabase sync error: $e');
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _saveCoins(int nextCoins) async {
    final safeCoins = nextCoins < 0 ? 0 : nextCoins;
    if (mounted) setState(() => _coins = safeCoins);
    if (!isSupabaseReady) return;
    try {
      await Supabase.instance.client.from('profiles').upsert({
        'id': _playerId,
        'display_name': _playerName,
        'coins': safeCoins,
      });
    } catch (e) {
      debugPrint('Supabase save error: $e');
    }
  }

  void _loadAd() {
    if (_loadingAd) return;
    _loadingAd = true;
    RewardedAd.load(
      adUnitId: _testAdId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _loadingAd = false;
        },
        onAdFailedToLoad: (_) {
          _rewardedAd = null;
          _loadingAd = false;
        },
      ),
    );
  }

  void _watchAd() {
    final ad = _rewardedAd;
    if (ad == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ad load ho raha hai, thodi der baad try karein.')),
      );
      _loadAd();
      return;
    }
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _rewardedAd = null;
        _loadAd();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _rewardedAd = null;
        _loadAd();
      },
    );
    ad.show(onUserEarnedReward: (_, __) => _saveCoins(_coins + 50));
  }

  Future<void> _openGame(PartyGameItem game) async {
    if (game.id == 'spy') {
      final updatedCoins = await Navigator.push<int>(
        context,
        MaterialPageRoute<int>(
          builder: (_) => SpyGameScreen(
            playerName: _playerName,
            initialCoins: _coins,
          ),
        ),
      );
      if (updatedCoins != null) await _saveCoins(updatedCoins);
      return;
    }
    if (game.id == 'quiz') {
      await _openRoom(kVoiceRooms.first);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${game.title} agle update me add hoga!')),
    );
  }

  Future<void> _openRoom(VoiceRoomItem room) async {
    final updatedCoins = await Navigator.push<int>(
      context,
      MaterialPageRoute<int>(
        builder: (_) => PartyRoomScreen(
          room: room,
          playerId: _playerId,
          playerName: _playerName,
          avatar: _avatar,
          initialCoins: _coins,
        ),
      ),
    );
    if (updatedCoins != null) await _saveCoins(updatedCoins);
  }

  Future<void> _customizeAvatar() async {
    final next = await showAvatarCustomizerDialog(context, _avatar);
    if (next != null && mounted) {
      setState(() => _avatar = next);
    }
  }

  void _editName() {
    final ctrl = TextEditingController(text: _playerName);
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
                setState(() => _playerName = v);
                _saveCoins(_coins);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  void _publishPost() {
    final text = _postCtrl.text.trim();
    if (text.isEmpty) return;
    _postCtrl.clear();
    setState(() {
      _posts.insert(
        0,
        SquarePostItem(
          id: 'p_${DateTime.now().millisecondsSinceEpoch}',
          authorName: _playerName,
          timeAgo: 'Just now',
          caption: text,
          likes: 0,
        ),
      );
    });
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    _postCtrl.dispose();
    super.dispose();
  }

  Widget _buildHeader() {
    final coinText = _syncing ? '...' : '$_coins';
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
            onTap: _customizeAvatar,
            child: AvatarBadge(style: _avatar, radius: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _editName,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _playerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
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
              children: [
                
