import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audioplayers/audioplayers.dart';

const String kAgoraAppId = 'ac46f845edc54e6c80710f749f559c67';
const String kChannelName = 'Sky_Live1';
const String kSampleMusicUrl =
    'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: SkyLiveVoiceRoom(),
  ));
}

class ChatMessage {
  final String sender;
  final String text;
  final bool isSystem;

  const ChatMessage({
    required this.sender,
    required this.text,
    this.isSystem = false,
  });
}

class SkyLiveVoiceRoom extends StatefulWidget {
  const SkyLiveVoiceRoom({super.key});

  @override
  State<SkyLiveVoiceRoom> createState() => _SkyLiveVoiceRoomState();
}

class _SkyLiveVoiceRoomState extends State<SkyLiveVoiceRoom> {
  RtcEngine? _engine;
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isAgoraReady = false;
  bool _isJoinedChannel = false;
  int? activeMicIndex;
  bool isMicMuted = false;
  bool isMusicPlaying = false;
  int selectedThemeIndex = 0;

  final TextEditingController _messageController = TextEditingController();

  final List<List<Color>> roomThemes = [
    [Color(0xFF141824), Color(0xFF231942), Color(0xFFFFB703)],
    [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF38BDF8)],
    [Color(0xFF1A1025), Color(0xFF581C87), Color(0xFFF472B6)],
  ];

  final List<String> themeNames = [
    'زينة ذهبية',
    'زينة زرقاء',
    'زينة نيون',
  ];

  final List<ChatMessage> messages = [
    const ChatMessage(
      sender: 'النظام',
      text: 'مرحباً بك في غرفة Sky_Live1 • اختر مايكاً وابدأ الدردشة الصوتية.',
      isSystem: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _initAgora();
  }

  Future<void> _initAgora() async {
    try {
      final engine = createAgoraRtcEngine();
      await engine.initialize(const RtcEngineContext(
        appId: kAgoraAppId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ));

      engine.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
            if (!mounted) return;
            setState(() {
              _isJoinedChannel = true;
            });
          },
          onLeaveChannel: (RtcConnection connection, RtcStats stats) {
            if (!mounted) return;
            setState(() {
              _isJoinedChannel = false;
            });
          },
          onError: (ErrorCodeType err, String msg) {
            if (!mounted) return;
            setState(() {
              messages.add(ChatMessage(
                sender: 'النظام',
                text: 'تنبيه صوتي: $msg',
                isSystem: true,
              ));
            });
          },
        ),
      );

      await engine.enableAudio();
      await engine.setClientRole(role: ClientRoleType.clientRoleAudience);

      if (!mounted) return;
      setState(() {
        _engine = engine;
        _isAgoraReady = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        messages.add(ChatMessage(
          sender: 'النظام',
          text: 'تعذر تهيئة محرك الصوت حالياً: $e',
          isSystem: true,
        ));
      });
    }
  }

  Future<bool> _ensureMicPermission() async {
    final status = await Permission.microphone.request();
    if (status.isGranted) return true;
    if (!mounted) return false;
    setState(() {
      messages.add(const ChatMessage(
        sender: 'النظام',
        text: 'يرجى السماح بصلاحية الميكروفون للتحدث في الغرفة.',
        isSystem: true,
      ));
    });
    return false;
  }

  Future<void> _toggleMic(int index) async {
    final micName = index == 0 ? 'المضيف' : 'مايك ${index + 1}';

    if (activeMicIndex == index) {
      await _engine?.muteLocalAudioStream(true);
      await _engine?.setClientRole(role: ClientRoleType.clientRoleAudience);
      if (!mounted) return;
      setState(() {
        activeMicIndex = null;
        isMicMuted = false;
        messages.add(ChatMessage(
          sender: 'النظام',
          text: 'تم النزول من $micName.',
          isSystem: true,
        ));
      });
      return;
    }

    final granted = await _ensureMicPermission();
    if (!granted) return;

    if (_engine != null && _isAgoraReady) {
      await _engine!.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
      if (!_isJoinedChannel) {
        await _engine!.joinChannel(
          token: '',
          channelId: kChannelName,
          uid: 0,
          options: const ChannelMediaOptions(
            autoSubscribeAudio: true,
            publishMicrophoneTrack: true,
            clientRoleType: ClientRoleType.clientRoleBroadcaster,
          ),
        );
      } else {
        await _engine!.muteLocalAudioStream(false);
      }
    }

    if (!mounted) return;
    setState(() {
      activeMicIndex = index;
      isMicMuted = false;
      messages.add(ChatMessage(
        sender: 'النظام',
        text: 'أنت الآن على $micName • البث الصوتي المباشر نشط.',
        isSystem: true,
      ));
    });
  }

  Future<void> _toggleMute() async {
    if (activeMicIndex == null) return;
    final nextMuted = !isMicMuted;
    await _engine?.muteLocalAudioStream(nextMuted);

    if (!mounted) return;
    setState(() {
      isMicMuted = nextMuted;
      final micName =
          activeMicIndex == 0 ? 'المضيف' : 'مايك ${activeMicIndex! + 1}';
      messages.add(ChatMessage(
        sender: 'النظام',
        text: nextMuted
            ? 'تم كتم الصوت على $micName.'
            : 'تم فتح الصوت على $micName.',
        isSystem: true,
      ));
    });
  }

  Future<void> _toggleMusic() async {
    try {
      if (isMusicPlaying) {
        await _audioPlayer.pause();
        if (!mounted) return;
        setState(() {
          isMusicPlaying = false;
        });
      } else {
        await _audioPlayer.play(UrlSource(kSampleMusicUrl));
        if (!mounted) return;
        setState(() {
          isMusicPlaying = true;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isMusicPlaying = false;
        messages.add(ChatMessage(
          sender: 'النظام',
          text: 'تعذر تشغيل الموسيقى: $e',
          isSystem: true,
        ));
      });
    }
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      final speakerLabel = activeMicIndex == null
          ? 'مستمع'
          : (activeMicIndex == 0 ? 'المضيف' : 'مايك ${activeMicIndex! + 1}');
      messages.add(ChatMessage(sender: speakerLabel, text: text));
      _messageController.clear();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _audioPlayer.dispose();
    _engine?.leaveChannel();
    _engine?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeColors = roomThemes[selectedThemeIndex];
    final bgDark = themeColors[0];
    final bgAccent = themeColors[1];
    final decorColor = themeColors[2];

    final bool isLiveSpeaking = activeMicIndex != null && !isMicMuted;

    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgAccent,
        elevation: 0,
        title: Row(
          children: [
            Icon(Icons.graphic_eq, color: decorColor),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Sky_Live1 • مايك 12',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              setState(() {
                selectedThemeIndex =
                    (selectedThemeIndex + 1) % roomThemes.length;
              });
            },
            icon: Icon(Icons.auto_awesome, color: decorColor, size: 18),
            label: Text(
              themeNames[selectedThemeIndex],
              style: TextStyle(color: decorColor, fontSize: 12),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: bgAccent.withOpacity(0.65),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isLiveSpeaking ? Icons.record_voice_over : Icons.mic_off,
                      size: 16,
                      color:
                          isLiveSpeaking ? Colors.greenAccent : Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      activeMicIndex == null
                          ? 'وضع الاستماع (اضغط مايكاً للصعود)'
                          : (isMicMuted
                              ? 'المايك مكتوم'
                              : 'بث صوتي مباشر: ${activeMicIndex == 0 ? 'المضيف' : 'مايك ${activeMicIndex! + 1}'}'),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
                if (activeMicIndex != null)
                  InkWell(
                    onTap: _toggleMute,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isMicMuted ? Colors.redAccent : Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isMicMuted ? 'إلغاء الكتم' : 'كتم',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: GridView.builder(
                itemCount: 12,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.82,
                ),
                itemBuilder: (context, index) {
                  final bool isSelected = activeMicIndex == index;
                  final bool isSpeakingHere = isSelected && !isMicMuted;
                  final String label =
                      index == 0 ? 'المضيف' : 'مايك ${index + 1}';

                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _toggleMic(index),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSpeakingHere
                                  ? Colors.greenAccent
                                  : (isSelected ? decorColor : Colors.white24),
                              width: isSelected ? 3 : 1.5,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: (isSpeakingHere
                                              ? Colors.greenAccent
                                              : decorColor)
                                          .withOpacity(0.45),
                                      blurRadius: 10,
                                      spreadRadius: 1,
                                    ),
                                  ]
                                : null,
                          ),
                          child: CircleAvatar(
                            radius: 22,
                            backgroundColor:
                                isSelected ? decorColor : Colors.white12,
                            child: Icon(
                              index == 0 ? Icons.star : Icons.mic,
                              color: isSelected ? Colors.black : Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected ? decorColor : Colors.white,
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.28),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      itemCount: messages.length,
                      itemBuilder: (context, i) {
                        final msg = messages[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: RichText(
                            text: TextSpan(
                              style: const TextStyle(fontSize: 12),
                              children: [
                                TextSpan(
                                  text: '${msg.sender}: ',
                                  style: TextStyle(
                                    color: msg.isSystem
                                        ? decorColor
                                        : Colors.amberAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextSpan(
                                  text: msg.text,
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'اكتب رسالة في الغرفة...',
                            hintStyle: const TextStyle(
                                color: Colors.white54, fontSize: 12),
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white10,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 6),
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: decorColor,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.send,
                              color: Colors.black, size: 16),
                          onPressed: _sendMessage,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
      bottomNavigationBar: Container(
        color: bgAccent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isMusicPlaying ? 'الموسيقى: قيد التشغيل' : 'الموسيقى: متوقفة',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: decorColor,
                foregroundColor: Colors.black,
              ),
              onPressed: _toggleMusic,
              icon: Icon(
                  isMusicPlaying ? Icons.pause : Icons.music_note,
                  size: 18),
              label: Text(isMusicPlaying ? 'إيقاف' : 'تشغيل موسيقى'),
            ),
          ],
        ),
      ),
    );
  }
}
