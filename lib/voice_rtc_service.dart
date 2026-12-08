import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';

class VoiceRtcService {
  static const String appId = 'ac46f845edc54e6c80710f749f559c67';

  RtcEngine? _engine;
  bool _joined = false;
  bool _muted = false;
  bool _speakerOn = true;

  bool get isJoined => _joined;
  bool get isMuted => _muted;
  bool get isSpeakerOn => _speakerOn;

  Future<void> initAndJoinChannel({
    required String channelName,
    required int uid,
    VoidCallback? onStateChanged,
  }) async {
    if (_engine != null) return;

    final engine = createAgoraRtcEngine();
    await engine.initialize(
      const RtcEngineContext(
        appId: appId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ),
    );

    engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          _joined = true;
          onStateChanged?.call();
        },
        onLeaveChannel: (connection, stats) {
          _joined = false;
          onStateChanged?.call();
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          onStateChanged?.call();
        },
        onUserOffline: (connection, remoteUid, reason) {
          onStateChanged?.call();
        },
        onError: (err, msg) {
          debugPrint('RTC Error: $err - $msg');
        },
      ),
    );

    await engine.enableAudio();
    await engine.setDefaultAudioRouteToSpeakerphone(true);
    await engine.setClientRole(role: ClientRoleType.clientRoleAudience);
    await engine.joinChannel(
      token: '',
      channelId: channelName,
      uid: uid,
      options: const ChannelMediaOptions(
        publishMicrophoneTrack: false,
        autoSubscribeAudio: true,
      ),
    );

    _engine = engine;
  }

  Future<void> setSpeakerRole(bool onMic) async {
    final engine = _engine;
    if (engine == null) return;

    await engine.setClientRole(
      role: onMic
          ? ClientRoleType.clientRoleBroadcaster
          : ClientRoleType.clientRoleAudience,
    );
    await engine.updateChannelMediaOptions(
      ChannelMediaOptions(
        publishMicrophoneTrack: onMic,
        autoSubscribeAudio: true,
      ),
    );
    await engine.muteLocalAudioStream(!onMic || _muted);
  }

  Future<void> toggleMute(bool mute) async {
    _muted = mute;
    await _engine?.muteLocalAudioStream(_muted);
  }

  Future<void> setSpeakerphone(bool enable) async {
    _speakerOn = enable;
    await _engine?.setEnableSpeakerphone(enable);
  }

  Future<void> dispose() async {
    final engine = _engine;
    _engine = null;
    _joined = false;
    _muted = false;
    if (engine != null) {
      await engine.leaveChannel();
      await engine.release();
    }
  }
}