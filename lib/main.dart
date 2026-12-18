import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'games/spy_game_screen.dart';
import 'games/draw_guess_screen.dart';
import 'models/playvirse_models.dart';
import 'screens/party_room_screen.dart';
import 'widgets/avatar_badge.dart';

const String supabaseUrl = '';
const String supabaseAnonKey = '';
const int zegoAppId = 0;
const String zegoAppSign = '';

bool get isSupabaseReady => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

String firstChar(String s) => s.trim().isEmpty ? 'P' : s.trim()[0].toUpperCase();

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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8B5CF6), brightness: Brightness.dark),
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
    const SquarePostItem(id: 'p1', authorName: 'Aarav', timeAgo: '2m ago', caption: "Who's the Spy room open hai!", likes: 12),
    const SquarePostItem(id: 'p2', authorName: 'Meera', timeAgo: '15m ago', caption: 'GK Rapid Fire me 6/6 sahi jawab!', likes: 19),
  ];
  static const List<(String, String, String)> chats = [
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
      final row = await db.from('profiles').select('coins, display_name').eq('id', playerId).maybeSingle();
      if (row == null) {
        await db.from('profiles').insert({'id': playerId, 'display_name': playerName, 'coins': coins});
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
    final safe = nextCoins < 0 ? 0 : nextCoins;
    if (mounted) setState(() => coins = safe);
    if (!isSupabaseReady) return;
    try {
      await Supabase.instance.client.from('profiles').upsert({'id': playerId, 'display_name': playerName, 'coins': safe});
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
        onAdFailedToLoad: (err) {
          rewardedAd = null;
          loadingAd = false;
        },
      ),
    );
  }

  void watchAd() {
    final ad = rewardedAd;
    if (ad == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ad load ho raha hai, thodi der baad try karein.')));
      loadAd();
      return;
    }
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        rewardedAd = null;
        loadAd();
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        a.dispose();
        rewardedAd = null;
        loadAd();
      },
    );
    ad.show(onUserEarnedReward: (adView, reward) => saveCoins(coins + 50));
  }

  Future<void> openGame(PartyGameItem game) async {
    if (game.id == 'spy') {
      final res = await Navigator.push<int>(context, MaterialPageRoute<int>(builder: (ctx) => SpyGameScreen(playerName: playerName, initialCoins: coins)));
      if (res != null) await saveCoins(res);
      return;
    }
        if (game.id == 'draw') {
      final res = await Navigator.push<int>(
        context,
        MaterialPageRoute<int>(
          builder: (ctx) => DrawGuessScreen(playerName: playerName, initialCoins: coins),
        ),
      );
      if (res != null) await saveCoins(res);
      return;
        }
    if (game.id == 'quiz') {
      await openRoom(kVoiceRooms.first);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${game.title} agle update me add hoga!')));
  }

  Future<void> openRoom(VoiceRoomItem room) async {
    final res = await Navigator.push<int>(
      context,
      MaterialPageRoute<int>(
        builder: (ctx) => PartyRoomScreen(
          room: room,
          playerId: playerId,
          playerName: playerName,
          avatar: avatar,
          initialCoins: coins,
          zegoAppId: zegoAppId,
          zegoAppSign: zegoAppSign,
        ),
      ),
    );
    if (res != null) await saveCoins(res);
  }

  Future<void> customizeAvatar() async {
    final next = await showAvatarCustomizerDialog(context, avatar);
    if (next != null && mounted) setState(() => avatar = next);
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
    setState(() => posts.insert(0, SquarePostItem(id: 'p_${DateTime.now().millisecondsSinceEpoch}', authorName: playerName, timeAgo: 'Just now', caption: text, likes: 0)));
  }

  @override
  void dispose() {
    rewardedAd?.dispose();
    postCtrl.dispose();
    super.dispose();
  }

  Widget buildRoomsList() {
    return Column(
      children: [
        for (final r in kVoiceRooms)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFF211A44), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white12)),
            child: Row(
              children: [
                Container(width: 46, height: 46, decoration: BoxDecoration(gradient: LinearGradient(colors: [r.startColor, r.endColor]), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.mic, color: Colors.white)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text('Host: ${r.hostName} • ${r.activeSeats}/${r.maxSeats} Seats', style: const TextStyle(fontSize: 12, color: Colors.white60)),
                    ],
                  ),
                ),
                FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEC4899)), onPressed: () => openRoom(r), child: const Text('Join')),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1A123B), Color(0xFF110C26)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF4C1D95), Color(0xFF7E22CE), Color(0xFFDB2777)]), borderRadius: BorderRadius.circular(22)),
                child: Row(
                  children: [
                    GestureDetector(onTap: customizeAvatar, child: AvatarBadge(style: avatar, radius: 24)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: editName,
                                                child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(playerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                            Text(isSupabaseReady ? 'Lv.1 • Cloud Sync ON' : 'Lv.1 • Avatar tap karein', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.amberAccent)),
                      child: Row(children: [const Icon(Icons.monetization_on, color: Colors.amber, size: 17), const SizedBox(width: 4), Text(syncing ? '...' : '$coins', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white))]),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (tabIndex == 0) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: watchAd,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFEF4444)]), borderRadius: BorderRadius.circular(18)),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.play_circle_fill, color: Colors.white), SizedBox(width: 8), Text('Watch Ad (+50 Virtual Coins)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))]),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Party Games', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.18,
                  children: [
                    for (final g in kPartyGames)
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => openGame(g),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(gradient: LinearGradient(colors: [g.startColor, g.endColor]), borderRadius: BorderRadius.circular(20)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Icon(g.icon, color: Colors.white, size: 24), Text(g.playersLabel, style: const TextStyle(fontSize: 9, color: Colors.white))]),
                              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)), Text(g.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white70))]),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text('Hot Voice Rooms', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                buildRoomsList(),
              ],
              if (tabIndex == 1) buildRoomsList(),
              if (tabIndex == 2) ...[
                Row(
                  children: [
                    Expanded(child: TextField(controller: postCtrl, decoration: InputDecoration(hintText: 'Apna moment share karein...', filled: true, fillColor: const Color(0xFF211A44), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)), onSubmitted: (v) => publishPost())),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: publishPost, child: const Text('Post')),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < posts.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: const Color(0xFF211A44), borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [CircleAvatar(radius: 15, child: Text(firstChar(posts[i].authorName))), const SizedBox(width: 8), Expanded(child: Text(posts[i].authorName, style: const TextStyle(fontWeight: FontWeight.bold))), Text(posts[i].timeAgo, style: const TextStyle(fontSize: 11, color: Colors.white54))]),
                        const SizedBox(height: 8),
                        Text(posts[i].caption),
                        const SizedBox(height: 6),
                        InkWell(onTap: () => setState(() => posts[i] = posts[i].toggleLike()), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(posts[i].isLiked ? Icons.favorite : Icons.favorite_border, color: posts[i].isLiked ? Colors.pinkAccent : Colors.white60, size: 18), const SizedBox(width: 4), Text('${posts[i].likes}')])),
                      ],
                    ),
                  ),
              ],
              if (tabIndex == 3)
                for (final c in chats)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(color: const Color(0xFF211A44), borderRadius: BorderRadius.circular(16)),
                    child: ListTile(leading: CircleAvatar(child: Text(firstChar(c.$1))), title: Text(c.$1, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(c.$2), trailing: Text(c.$3, style: const TextStyle(fontSize: 11, color: Colors.white54))),
                  ),
              if (tabIndex == 4)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: const Color(0xFF211A44), borderRadius: BorderRadius.circular(22)),
                  child: Column(
                    children: [
                      AvatarBadge(style: avatar, radius: 40),
                      const SizedBox(height: 12),
                      Text(playerName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('Virtual Coins: $coins', style: const TextStyle(color: Colors.amber)),
                      const SizedBox(height: 14),
                      Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [FilledButton.icon(onPressed: customizeAvatar, icon: const Icon(Icons.face), label: const Text('Avatar Style')), FilledButton.tonalIcon(onPressed: editName, icon: const Icon(Icons.edit), label: const Text('Edit Name'))]),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF191236),
        selectedIndex: tabIndex,
        onDestinationSelected: (i) => setState(() => tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.sports_esports), label: 'Games'),
          NavigationDestination(icon: Icon(Icons.mic), label: 'Rooms'),
          NavigationDestination(icon: Icon(Icons.explore), label: 'Square'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Me'),
        ],
      ),
    );
  }
}

                        
