import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';

const appId = "bb72ba32b931443cbd6bf3f076b74474";
const channelName = "testChannel";
const tempToken =
    "007eJxTYOC02FT19EdDwNQezupXP+Ze1266YH0wLCuneIOjI7OE2HUFhqQkc6OkRGOjJEtjQxMT4+SkFLOkNOM0A3OzJHMTE3OTuV+eZDQEMjKkPC1nZWSAQBCfm6EktbjEOSMxLy81h4EBAGYxIy4=";

class CallPage extends StatefulWidget {
  const CallPage({super.key});

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  int? _remoteUid;
  bool _localUserJoined = false;
  late RtcEngine _engine;
  bool _isPreviewStarted = false;
  int? _localUid;
  bool _isMuted = false;
  //bool _isVideoEnabled = true;

  @override
  void initState() {
    super.initState();
    initAgora();
  }

  Future<void> initAgora() async {
    await [Permission.microphone, Permission.camera].request();

    try {
      _engine = createAgoraRtcEngine();
      await _engine.initialize(
        const RtcEngineContext(appId: appId, channelProfile: ChannelProfileType.channelProfileCommunication),
      );

      _engine.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
            print('Local user joined with uid: ${connection.localUid}');
            setState(() {
              _localUserJoined = true;
              _localUid = connection.localUid;
            });
          },
          onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
            print('Remote user joined: $remoteUid');
            setState(() {
              _remoteUid = remoteUid;
            });
          },
          onUserOffline: (RtcConnection connection, int remoteUid, UserOfflineReasonType reason) {
            print('Remote user left: $remoteUid');
            setState(() {
              _remoteUid = null;
            });
          },
          onError: (ErrorCodeType errorCode, String message) {
            print('Error: $errorCode, $message');
          },
        ),
      );

      await _engine.enableVideo();

      await _engine.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 640, height: 480),
          frameRate: 15,
          bitrate: 0,
        ),
      );

      await _engine.startPreview();
      setState(() {
        _isPreviewStarted = true;
      });

      // Join channel without specifying UID (let Agora assign one)
      await _engine.joinChannel(
        token: tempToken,
        channelId: channelName,
        uid: 0, // 0 means Agora will assign a UID
        options: const ChannelMediaOptions(),
      );
    } catch (e) {
      print('Error initializing Agora: $e');
    }
  }

  Widget _localView() {
    if (_localUserJoined && _isPreviewStarted) {
      return AgoraVideoView(
        controller: VideoViewController(rtcEngine: _engine, canvas: const VideoCanvas(uid: 0)),
      );
    } else {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Text(
            'Initializing camera...',
            style: TextStyle(color: Colors.white),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
  }

  Widget _remoteView() {
    if (_remoteUid != null) {
      return AgoraVideoView(
        controller: VideoViewController.remote(
          rtcEngine: _engine,
          canvas: VideoCanvas(uid: _remoteUid),
          connection: const RtcConnection(channelId: channelName),
        ),
      );
    } else {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 10),
              Text(
                'Waiting for another user to join...',
                style: TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              Text(
                'Channel: $channelName',
                style: TextStyle(color: Colors.grey, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });
    _engine.muteLocalAudioStream(_isMuted);
  }

  // void _toggleVideo() {
  //   setState(() {
  //     _isVideoEnabled = !_isVideoEnabled;
  //   });
  //   _engine.muteLocalVideoStream(!_isVideoEnabled);
  // }

  void _switchCamera() {
    _engine.switchCamera();
  }

  void _leaveCall() {
    _engine.leaveChannel();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Call'),
        backgroundColor: Colors.deepPurple,
        actions: [
          if (_localUid != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Center(child: Text('My ID: $_localUid', style: const TextStyle(fontSize: 16))),
            ),
        ],
      ),
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  // Remote video (main view)
                  _remoteView(),
                  // Local video (pip view)
                  Positioned(
                    top: 50,
                    right: 20,
                    child: Container(
                      width: 120,
                      height: 180,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ClipRRect(borderRadius: BorderRadius.circular(8), child: _localView()),
                    ),
                  ),
                ],
              ),
            ),

            // Controls
            Container(
              height: 80,
              color: Colors.black87,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    onPressed: _toggleMute,
                    icon: Icon(_isMuted ? Icons.mic_off : Icons.mic, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: _isMuted ? Colors.red : Colors.blue),
                  ),
                  // IconButton(
                  //   onPressed: _toggleVideo,
                  //   icon: Icon(_isVideoEnabled ? Icons.videocam : Icons.videocam_off, color: Colors.white),
                  //   style: IconButton.styleFrom(backgroundColor: _isVideoEnabled ? Colors.blue : Colors.red),
                  // ),
                  IconButton(
                    onPressed: _switchCamera,
                    icon: const Icon(Icons.cameraswitch, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.blue),
                  ),
                  IconButton(
                    onPressed: _leaveCall,
                    icon: const Icon(Icons.call_end, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.red),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _engine.leaveChannel();
    _engine.release();
    super.dispose();
  }
}
