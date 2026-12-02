import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:hope_metahuman_native/hope_metahuman_native.dart';
import 'package:hope_metahuman_avatar/hope_metahuman_avatar.dart';
import 'package:hope_metahuman_live/hope_metahuman_live.dart';

void main() => runApp(const MaterialApp(home: HopeExample()));

class HopeExample extends StatefulWidget {
  const HopeExample({super.key});
  @override
  State<HopeExample> createState() => _HopeExampleState();
}

class _HopeExampleState extends State<HopeExample> {
  static const baseUrl = String.fromEnvironment('HOPE_BASE_URL');
  static const tokenUrl = String.fromEnvironment('HOPE_TOKEN_URL');
  static const metahumanId = String.fromEnvironment('HOPE_METAHUMAN_ID');
  static const model = String.fromEnvironment('HOPE_MODEL_PATH');
  static const premium = bool.fromEnvironment('HOPE_PREMIUM');
  final input = TextEditingController();
  HopeMetahumanController? controller;
  LiveAvatarCoordinator? live;
  String error = '';
  @override
  void initState() {
    super.initState();
    if (baseUrl.isEmpty || tokenUrl.isEmpty || metahumanId.isEmpty) {
      error = 'Supply HOPE_BASE_URL, HOPE_TOKEN_URL, and HOPE_METAHUMAN_ID via --dart-define.';
      return;
    }
    try {
      final client = HopeClient(
        baseUrl,
        TokenEndpointProvider(Uri.parse(tokenUrl)),
      );
      controller = HopeMetahumanController(
        client: client,
        metahumanId: metahumanId,
        createSession: (history) {
          final audio = premium ? null : NativeHopeAudio();
          return MetahumanSession(
            client: client,
            metahumanId: metahumanId,
            sessionId: 'flutter-${DateTime.now().microsecondsSinceEpoch}',
            history: history.name,
            microphone: premium
                ? LiveKitMicrophoneCapture()
                : audio!.microphone,
            player: audio,
            tools: {
              'device_time': (_) => {
                'time': DateTime.now().toUtc().toIso8601String(),
              },
            },
          );
        },
        onStart: (session) async {
          if (premium) {
            final coordinator = LiveAvatarCoordinator(
              session: session,
              client: LiveAvatarSessionClient(client),
            );
            live = coordinator;
            if (mounted) setState(() {});
            await coordinator.start();
          } else {
            await session.startListening();
            await session.greet();
          }
        },
        onEnd: (_) async {
          final coordinator = live;
          live = null;
          try {
            await coordinator?.close();
          } finally {
            coordinator?.dispose();
          }
        },
      );
    } catch (e) {
      error = '$e';
    }
  }

  void showError(Object e) {
    if (mounted)
      setState(() {
        error = '$e';
      });
  }

  Future<void> history() async {
    try {
      final items = await controller!.listHistory();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Conversation history'),
          content: SizedBox(
            width: 420,
            child: items.isEmpty
                ? const Text('No saved conversations.')
                : ListView(
                    shrinkWrap: true,
                    children: items
                        .map(
                          (item) => ListTile(
                            title: Text(item.metahumanName),
                            subtitle: Text(
                              '${item.messageCount} messages · ${item.lastMessageAt.toLocal()}',
                            ),
                            onTap: () async {
                              Navigator.pop(context);
                              try {
                                await controller!.resumeHistory(item.id);
                              } catch (e) {
                                showError(e);
                              }
                            },
                            trailing: IconButton(
                              tooltip: 'Delete conversation',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                final accepted = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text(
                                      'Delete this conversation?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                );
                                if (accepted != true) return;
                                try {
                                  await controller!.deleteHistory(item.id);
                                  if (context.mounted) Navigator.pop(context);
                                } catch (e) {
                                  showError(e);
                                }
                              },
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      showError(e);
    }
  }

  Widget content(BuildContext context, MetahumanSession session) {
    final current = controller!;
    return Column(
      children: [
        ConversationRecordingBadge(recording: current.recording.name),
        if (live case final coordinator?)
          SizedBox(
            height: 260,
            child: LiveAvatarVideoView(
              coordinator: coordinator,
              placeholder: const Center(
                child: Text('Waiting for avatar video…'),
              ),
            ),
          ),
        if (!premium && model.isNotEmpty)
          SizedBox(
            height: 260,
            child: MetahumanAvatarView(
              assetPath: model,
              session: session,
              onError: showError,
            ),
          ),
        if (live case final coordinator?)
          ListenableBuilder(
            listenable: coordinator,
            builder: (context, _) => Row(
              children: [
                Text('Avatar: ${coordinator.state.name}'),
                if (coordinator.state == LiveAvatarState.ended ||
                    coordinator.state == LiveAvatarState.failed)
                  TextButton(
                    onPressed: () async {
                      try {
                        await coordinator.resume();
                      } catch (e) {
                        showError(e);
                      }
                    },
                    child: const Text('Resume avatar'),
                  ),
              ],
            ),
          ),
        Expanded(
          child: ListView(
            children: current.transcript
                .map(
                  (line) => ListTile(
                    title: Text(line.role == 'user' ? 'You' : 'HOPE'),
                    subtitle: SelectableText(line.text),
                  ),
                )
                .toList(),
          ),
        ),
        if (current.interim.isNotEmpty) Text(current.interim),
        TextField(
          controller: input,
          enabled: !current.busy,
          decoration: const InputDecoration(labelText: 'Message'),
        ),
        Wrap(
          spacing: 8,
          children: [
            ElevatedButton(
              onPressed: current.busy
                  ? null
                  : () async {
                      final text = input.text.trim();
                      if (text.isEmpty) return;
                      input.clear();
                      try {
                        await current.send(text);
                      } catch (e) {
                        showError(e);
                      }
                    },
              child: const Text('Send'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await session.interrupt();
                } catch (e) {
                  showError(e);
                }
              },
              child: const Text('Interrupt'),
            ),
            TextButton(
              onPressed: current.busy
                  ? null
                  : () async {
                      try {
                        if (session.isListening) {
                          await session.stopListening();
                        } else {
                          await session.startListening();
                        }
                      } catch (e) {
                        showError(e);
                      }
                    },
              child: Text(session.isListening ? 'Mute microphone' : 'Listen'),
            ),
            TextButton(
              onPressed: current.busy ? null : history,
              child: const Text('History'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await current.end();
                } catch (e) {
                  showError(e);
                }
              },
              child: const Text('End'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(premium ? 'HOPE Premium' : 'HOPE Standard')),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (error.isNotEmpty) Text(error),
          if (controller case final current?)
            Expanded(
              child: ListenableBuilder(
                listenable: current,
                builder: (context, _) => Column(
                  children: [
                    if (current.error != null && current.session != null)
                      Text('${current.error}'),
                    Expanded(
                      child: HopeMetahumanView(
                        controller: current,
                        builder: content,
                        errorBuilder: (context, error) => Column(
                          children: [
                            Text('$error'),
                            TextButton(
                              onPressed: () {
                                unawaited(
                                  current.loadPolicy().catchError(showError),
                                );
                              },
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
  @override
  void dispose() {
    input.dispose();
    controller?.dispose();
    super.dispose();
  }
}
