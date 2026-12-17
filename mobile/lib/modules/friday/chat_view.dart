import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../../data/models/friday_models.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class ChatController extends GetxController {
  final _friday = Get.find<AuthService>().friday;
  final messages = <ChatMessage>[].obs;
  final sending = false.obs;
  final recording = false.obs;
  /// Friday asked "shall I go ahead?" and waits for yes/no.
  final pending = false.obs;
  final loading = true.obs;
  final input = TextEditingController();
  final scroll = ScrollController();
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  final playing = RxnString();

  @override
  void onInit() {
    super.onInit();
    _player.onPlayerComplete.listen((_) => playing.value = null);
    loadHistory();
  }

  @override
  void onClose() {
    input.dispose();
    scroll.dispose();
    _recorder.dispose();
    _player.dispose();
    super.onClose();
  }

  Future<void> loadHistory() async {
    loading.value = true;
    try {
      final (list, waiting) = await _friday.history();
      messages.assignAll(list);
      pending.value = waiting;
      _toBottom();
    } catch (e) {
      showError(e);
    } finally {
      loading.value = false;
    }
  }

  Future<void> sendText([String? preset]) async {
    final text = (preset ?? input.text).trim();
    if (text.isEmpty || sending.value) return;
    input.clear();
    messages.add(ChatMessage(fromUser: true, text: text));
    await _ask(() => _friday.chat(text));
  }

  Future<void> toggleRecording() async {
    if (sending.value) return;
    if (!recording.value) {
      if (!await _recorder.hasPermission()) {
        showMessage('Microphone', 'Allow microphone access to talk to Friday.');
        return;
      }
      final dir = await getTemporaryDirectory();
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),
        path: '${dir.path}/friday-${DateTime.now().millisecondsSinceEpoch}.wav',
      );
      recording.value = true;
      return;
    }
    recording.value = false;
    final path = await _recorder.stop();
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    File(path).delete().ignore();
    if (bytes.length < 8000) return; // under ~0.25 s: an accidental tap
    messages.add(ChatMessage(fromUser: true, text: '🎤 Voice message'));
    await _ask(() => _friday.chatVoice(base64Encode(bytes)));
  }

  Future<void> cancelRecording() async {
    if (!recording.value) return;
    recording.value = false;
    final path = await _recorder.stop();
    if (path != null) File(path).delete().ignore();
  }

  Future<void> _ask(Future<ChatReply> Function() call) async {
    sending.value = true;
    _toBottom();
    try {
      final reply = await call();
      String? voicePath;
      if (reply.voiceBase64 != null) {
        final dir = await getTemporaryDirectory();
        voicePath = '${dir.path}/friday-reply-${DateTime.now().millisecondsSinceEpoch}.wav';
        await File(voicePath).writeAsBytes(base64Decode(reply.voiceBase64!));
      }
      messages.add(ChatMessage(fromUser: false, text: reply.text, voicePath: voicePath));
      pending.value = reply.pending;
      if (voicePath != null) play(voicePath);
    } catch (e) {
      showError(e);
    } finally {
      sending.value = false;
      _toBottom();
    }
  }

  Future<void> play(String path) async {
    if (playing.value == path) {
      await _player.stop();
      playing.value = null;
      return;
    }
    playing.value = path;
    await _player.play(DeviceFileSource(path));
  }

  Future<void> reset() async {
    try {
      await _friday.reset();
      messages.clear();
      pending.value = false;
      showMessage('Friday', 'Started a fresh conversation. Your saved notes and reminders are kept.');
    } catch (e) {
      showError(e);
    }
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });
}

class ChatView extends GetView<ChatController> {
  const ChatView({super.key});

  static const _suggestions = ['What\'s on today?', 'Any news on my job applications?', 'Remind me tomorrow at 9 to follow up', 'Plan my week'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(children: [
      Expanded(
        child: Obx(() {
          if (controller.loading.value) return const Center(child: CircularProgressIndicator());
          final items = controller.messages;
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.chat_bubble_outline,
              title: 'Talk to Friday',
              message: 'Ask about your day, your inbox, reminders or job applications. Hold nothing back: it only answers you.',
              action: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                for (final s in _suggestions) ActionChip(label: Text(s), onPressed: () => controller.sendText(s)),
              ]),
            );
          }
          return ListView.builder(
            controller: controller.scroll,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            itemCount: items.length + (controller.sending.value ? 1 : 0),
            itemBuilder: (_, i) => i == items.length ? const _Typing() : _Bubble(items[i]),
          );
        }),
      ),
      Obx(() => controller.pending.value && !controller.sending.value
          ? Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: Row(children: [
                Expanded(child: FilledButton.icon(onPressed: () => controller.sendText('yes'), icon: const Icon(Icons.check), label: const Text('Yes, go ahead'))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton.icon(onPressed: () => controller.sendText('no'), icon: const Icon(Icons.close), label: const Text('No'))),
              ]),
            )
          : const SizedBox.shrink()),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
          child: Obx(() {
            final busy = controller.sending.value;
            if (controller.recording.value) {
              return Row(children: [
                Icon(Icons.fiber_manual_record, color: scheme.error),
                const SizedBox(width: 8),
                const Expanded(child: Text('Listening… tap send when you\'re done')),
                IconButton(onPressed: controller.cancelRecording, icon: const Icon(Icons.delete_outline), tooltip: 'Cancel'),
                IconButton.filled(onPressed: controller.toggleRecording, icon: const Icon(Icons.send), tooltip: 'Send voice'),
              ]);
            }
            return Row(children: [
              Expanded(
                child: TextField(
                  controller: controller.input,
                  enabled: !busy,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => controller.sendText(),
                  decoration: InputDecoration(
                    hintText: 'Message Friday',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(onPressed: busy ? null : controller.toggleRecording, icon: const Icon(Icons.mic_none), tooltip: 'Voice'),
              IconButton.filled(onPressed: busy ? null : controller.sendText, icon: const Icon(Icons.arrow_upward), tooltip: 'Send'),
            ]);
          }),
        ),
      ),
    ]);
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final ChatMessage m;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mine = m.fromUser;
    final c = Get.find<ChatController>();
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          SelectableText(m.text, style: TextStyle(color: mine ? scheme.onPrimary : scheme.onSurface, height: 1.35)),
          if (m.voicePath != null)
            Obx(() => TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                  onPressed: () => c.play(m.voicePath!),
                  icon: Icon(c.playing.value == m.voicePath ? Icons.stop_circle_outlined : Icons.play_circle_outline),
                  label: Text(c.playing.value == m.voicePath ? 'Stop' : 'Play voice'),
                )),
        ]),
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Text('Friday is thinking…', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
        ),
      );
}
