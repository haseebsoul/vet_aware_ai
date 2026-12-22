import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/pet.dart';
import '../services/ai_chat_repository.dart';
import '../services/ai_provider.dart';
import '../services/health_check_service.dart';
import '../services/notification_service.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_snack.dart';
import 'ai_report_screen.dart';
import '../design_system/motion.dart';

/// ChatGPT-style AI care chat.
///
/// When an AI provider is configured (see ai_provider.dart, keys via
/// --dart-define) messages go to the provider fallback chain. When no
/// provider is configured the screen is explicitly labelled
/// "guided triage (AI provider not configured)" and runs structured,
/// rule-based questions through [HealthCheckService] — it never pretends
/// a model answered.
///
/// History persists to Firestore `users/{uid}/aiConversations` with a
/// local fallback; conversations can be scoped per pet.
class AiChatScreen extends StatefulWidget {
  final Pet? initialPet;
  final AiService? service;
  final AiChatRepository? repository;
  final List<Pet>? initialPets;

  const AiChatScreen({
    super.key,
    this.initialPet,
    this.service,
    this.repository,
    this.initialPets,
  });

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  late final AiService _service = widget.service ?? AiService();
  late final AiChatRepository _repository =
      widget.repository ?? AiChatRepository();
  final _input = TextEditingController();
  final _scroll = ScrollController();

  List<AiConversation> _conversations = [];
  List<Pet> _pets = [];
  AiConversation? _active;
  Pet? _activePet;
  bool _loading = true;
  bool _sending = false;
  bool _showHistory = false;

  // Guided-triage state (only used when no provider is configured, or
  // when the user explicitly starts triage after a provider error).
  int _triageStep =
      -1; // -1 idle, 0 red flags, 1 symptoms, 2 duration, 3 severity
  final Set<String> _triageRedFlags = {};
  final Set<String> _triageSymptoms = {};
  String? _triageDuration;

  bool get _configured => _service.isConfigured;
  bool get _inTriage => _triageStep >= 0;

  @override
  void initState() {
    super.initState();
    _pets =
        widget.initialPets ??
        (widget.initialPet != null ? [widget.initialPet!] : []);
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final conversations = await _repository.loadAll();
    if (widget.initialPets == null) {
      try {
        _pets = await PetRepository.instance.getPetsOnce();
      } catch (_) {
        _pets = widget.initialPet != null ? [widget.initialPet!] : [];
      }
    }
    if (!mounted) return;
    setState(() {
      _conversations = conversations;
      _loading = false;
    });
    if (widget.initialPet != null) {
      _startConversation(pet: widget.initialPet);
    }
  }

  Pet? _petFor(AiConversation conversation) {
    for (final pet in _pets) {
      if (pet.id != null && pet.id == conversation.petId) return pet;
    }
    return null;
  }

  void _startConversation({Pet? pet}) {
    final now = DateTime.now();
    final conversation = AiConversation(
      id: 'ai_${now.microsecondsSinceEpoch}',
      title: pet != null ? 'Care chat · ${pet.name}' : 'AI care chat',
      petId: pet?.id,
      petName: pet?.name,
      updatedAt: now,
      guidedTriage: !_configured,
      messages: [
        AiMessage(
          role: 'assistant',
          text: _configured
              ? 'Hi, I\'m VetAware AI${pet != null ? ' — let\'s talk about ${pet.name}' : ''}. '
                    'Ask me about symptoms, feeding, behaviour or preventive care. '
                    'I give general guidance only and never replace a veterinarian.'
              : 'Guided triage (AI provider not configured). I\'ll ask structured '
                    'questions and use VetAware\'s rule-based health check to '
                    'suggest next steps. This is not a diagnosis. '
                    'Tap "Start guided triage" below, or describe what you noticed.',
        ),
      ],
    );
    setState(() {
      _active = conversation;
      _activePet = pet;
      _showHistory = false;
      _triageStep = -1;
    });
    unawaited(_persist(conversation));
  }

  Future<void> _persist(AiConversation conversation) async {
    await _repository.save(conversation);
    if (!mounted) return;
    setState(() {
      final index = _conversations.indexWhere((c) => c.id == conversation.id);
      if (index >= 0) {
        _conversations[index] = conversation;
      } else {
        _conversations.insert(0, conversation);
      }
      _conversations.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    });
  }

  void _appendMessage(String role, String text) {
    final active = _active;
    if (active == null) return;
    final updated = active.copyWith(
      messages: [
        ...active.messages,
        AiMessage(role: role, text: text),
      ],
      updatedAt: DateTime.now(),
      guidedTriage: active.guidedTriage || !_configured,
    );
    setState(() => _active = updated);
    unawaited(_persist(updated));
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending || _active == null) return;
    _input.clear();
    _appendMessage('user', text);

    if (!_configured) {
      _replyUnconfigured(text);
      return;
    }
    setState(() => _sending = true);
    _scrollToBottom();
    try {
      final response = await _service.reply(
        pet: _activePet,
        history: _active!.messages,
      );
      if (!mounted) return;
      _appendMessage('assistant', response.text);
      unawaited(
        NotificationService.instance.notify(
          kind: NotificationKind.aiReply,
          title: 'VetAware AI replied',
          body: response.text.length > 90
              ? '${response.text.substring(0, 90)}…'
              : response.text,
        ),
      );
    } on AiUnconfiguredException {
      if (mounted) _replyUnconfigured(text);
    } catch (e) {
      if (!mounted) return;
      _appendMessage(
        'assistant',
        'I couldn\'t reach the AI provider ($e). You can retry, or use '
            'guided triage (rule-based) instead — tap "Start guided triage".',
      );
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  /// Honest unconfigured behaviour: emergency keywords escalate at once,
  /// everything else is routed into the structured triage questions.
  void _replyUnconfigured(String text) {
    final lower = text.toLowerCase();
    const emergencyPhrases = [
      'difficulty breathing',
      'can\'t breathe',
      'cannot breathe',
      'collapsed',
      'collapse',
      'seizure',
      'heavy bleeding',
      'bleeding heavily',
      'poison',
      'unable to urinate',
      'can\'t urinate',
      'unresponsive',
    ];
    if (emergencyPhrases.any(lower.contains)) {
      _appendMessage(
        'assistant',
        '⚠ This sounds like an emergency. Contact an emergency veterinary '
            'clinic immediately or go there now. Keep your pet warm, calm '
            'and still. Do not give human medication or induce vomiting '
            'unless a vet tells you to.\n\n${HealthCheckService.disclaimer}',
      );
      return;
    }
    _appendMessage(
      'assistant',
      'Guided triage (AI provider not configured): I can\'t answer free-text '
          'questions without a provider, but I can run structured triage. '
          'Tap "Start guided triage" and answer the questions.',
    );
  }

  // ---------------------------------------------------------- triage flow
  void _startTriage() {
    setState(() {
      _triageStep = 0;
      _triageRedFlags.clear();
      _triageSymptoms.clear();
      _triageDuration = null;
    });
    _appendMessage(
      'assistant',
      'Guided triage (AI provider not configured) — step 1 of 4: '
          'does ${_activePet?.name ?? 'your pet'} have any emergency signs? '
          'Select all that apply, or "None of these".',
    );
  }

  void _triageAnswer(String summary) {
    _appendMessage('user', summary);
    if (_triageStep < 3) {
      setState(() => _triageStep++);
      final prompts = [
        '',
        'Step 2 of 4: which symptoms have you noticed? Select all that apply.',
        'Step 3 of 4: how long has this been going on?',
        'Step 4 of 4: how severe does it seem?',
      ];
      _appendMessage('assistant', prompts[_triageStep]);
      return;
    }
    _finishTriage(summary);
  }

  void _finishTriage(String severity) {
    final pet =
        _activePet ??
        Pet(name: _active?.petName ?? 'your pet', breed: '', age: 0);
    final result = HealthCheckService.evaluate(
      pet: pet,
      selectedSymptoms: _triageSymptoms,
      selectedRedFlags: _triageRedFlags,
      duration: _triageDuration ?? HealthCheckService.durations.first,
      severity: severity,
    );
    setState(() => _triageStep = -1);
    unawaited(
      NotificationService.instance.notify(
        kind: NotificationKind.aiReply,
        title: 'Guided triage complete',
        body: result.headline,
      ),
    );
    _appendMessage(
      'assistant',
      '${result.urgency.label}\n${result.headline}\n\n'
          '${result.guidance.map((g) => '• $g').join('\n')}\n\n'
          '${HealthCheckService.disclaimer}',
    );
  }

  // ------------------------------------------------------------------ UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(
          _showHistory ? 'AI care history' : (_active?.title ?? 'AI care'),
        ),
        actions: [
          IconButton(
            tooltip: 'Conversation history',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => setState(() => _showHistory = !_showHistory),
          ),
          IconButton(
            tooltip: 'New conversation',
            icon: const Icon(Icons.add_comment_rounded),
            onPressed: _pickPetForNewChat,
          ),
          if (_active != null && !_showHistory)
            IconButton(
              tooltip: 'Generate report',
              icon: const Icon(Icons.description_rounded),
              onPressed: () => Navigator.of(context).push(
                VetPageRoute<void>(
                  builder: (_) => AiReportScreen(
                    conversation: _active!,
                    pet: _activePet,
                    repository: _repository,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : FadeSlideSwitcher(
              child: KeyedSubtree(
                key: ValueKey(
                  _showHistory ? 'history' : (_active?.id ?? 'welcome'),
                ),
                child: _showHistory
                    ? _historyList()
                    : _active == null
                    ? _welcome()
                    : _chat(),
              ),
            ),
    );
  }

  Future<void> _pickPetForNewChat() async {
    if (_pets.isEmpty) {
      _startConversation();
      return;
    }
    final choice = await showModalBottomSheet<Pet?>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'New conversation about…',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.pets_rounded),
              title: const Text('General pet care'),
              onTap: () => Navigator.of(sheetContext).pop(null),
            ),
            for (final pet in _pets)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: context.accentSoft,
                  child: Icon(Icons.pets_rounded, color: context.accentDeep),
                ),
                title: Text(pet.name),
                subtitle: Text('${pet.species} · ${pet.breed}'),
                onTap: () => Navigator.of(sheetContext).pop(pet),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    // Modal returns null both for "General" and dismissal; only start when
    // the sheet was used. Dismissal also starting a general chat is
    // harmless but surprising, so check mounted + a sentinel is overkill:
    // starting a fresh general chat on dismiss matches the + intent.
    if (mounted) _startConversation(pet: choice);
  }

  Widget _welcome() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            AnimatedReveal(
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 56,
                color: context.accent,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'AI care assistant',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _configured
                  ? _service.statusLabel
                  : 'Mode: guided triage (AI provider not configured) — structured, '
                        'rule-based questions until a provider key is supplied '
                        'via --dart-define.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            AnimatedReveal(
              index: 2,
              child: AppButton(
                label: 'Start a conversation',
                icon: Icons.chat_bubble_rounded,
                onPressed: _pickPetForNewChat,
              ),
            ),
            if (_conversations.isNotEmpty) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => setState(() => _showHistory = true),
                child: const Text('View history'),
              ),
            ],
            const Spacer(),
            Text(
              HealthCheckService.disclaimer,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyList() {
    if (_conversations.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'No AI care conversations yet. Start one with the + button.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return Column(
      children: [
        if (_repository.lastLoadWasLocal)
          Container(
            width: double.infinity,
            color: AppTheme.warningSoft,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: const Text(
              'Showing conversations saved on this device (cloud history '
              'unavailable or signed out).',
              style: TextStyle(color: AppTheme.warning, fontSize: 12.5),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(AppTheme.screenPadding),
            itemCount: _conversations.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final conversation = _conversations[i];
              final last = conversation.messages.isEmpty
                  ? ''
                  : conversation.messages.last.text;
              return ScrollReveal(
                index: i,
                child: PressScale(
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: context.accentSoft,
                        child: Icon(
                          conversation.guidedTriage
                              ? Icons.fact_check_rounded
                              : Icons.auto_awesome_rounded,
                          color: context.accentDeep,
                        ),
                      ),
                      title: Text(
                        conversation.title,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        [
                          if (conversation.petName != null)
                            'About ${conversation.petName}',
                          if (conversation.guidedTriage) 'Guided triage',
                          last.replaceAll('\n', ' '),
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: 'Delete conversation',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          final messengerContext = context;
                          await _repository.delete(conversation.id);
                          if (!mounted) return;
                          setState(() {
                            _conversations.removeWhere(
                              (c) => c.id == conversation.id,
                            );
                            if (_active?.id == conversation.id) _active = null;
                          });
                          if (messengerContext.mounted) {
                            showAppSnack(
                              messengerContext,
                              'Conversation deleted.',
                            );
                          }
                        },
                      ),
                      onTap: () => setState(() {
                        _active = conversation;
                        _activePet = _petFor(conversation);
                        _showHistory = false;
                        _triageStep = -1;
                      }),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _chat() {
    final active = _active!;
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: _configured ? context.accentSoft : AppTheme.warningSoft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(
            _configured
                ? _service.statusLabel
                : 'Mode: guided triage (AI provider not configured) — rule-based, '
                      'not a diagnosis.',
            style: TextStyle(
              color: _configured ? context.accentDeep : AppTheme.warning,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            itemCount: active.messages.length + (_sending ? 1 : 0),
            itemBuilder: (context, i) {
              if (i == active.messages.length) {
                return AnimatedReveal(child: _typingBubble());
              }
              return AnimatedReveal(
                offsetY: 10,
                child: _bubble(active.messages[i]),
              );
            },
          ),
        ),
        if (_inTriage) _triagePanel(),
        if (!_inTriage)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                avatar: const Icon(Icons.fact_check_rounded, size: 17),
                label: Text(
                  _configured
                      ? 'Start guided triage'
                      : 'Start guided triage (rule-based)',
                ),
                onPressed: _sending ? null : _startTriage,
              ),
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: _configured
                          ? 'Message VetAware AI…'
                          : 'Describe what you noticed…',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PressScale(
                  enabled: !_sending,
                  pressedScale: 0.9,
                  child: FilledButton(
                    onPressed: _sending ? null : _send,
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(14),
                      minimumSize: const Size(52, 52),
                    ),
                    child: const Icon(Icons.arrow_upward_rounded),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bubble(AiMessage message) {
    final mine = message.role == 'user';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          color: mine ? context.accent : AppTheme.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          border: mine ? null : Border.all(color: AppTheme.border),
        ),
        child: SelectableText(
          message.text,
          style: TextStyle(
            color: mine ? Colors.white : AppTheme.ink,
            fontSize: 14.5,
            height: 1.45,
          ),
        ),
      ),
    );
  }

  Widget _typingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border),
        ),
        child: const _TypingDots(),
      ),
    );
  }

  Widget _triagePanel() {
    final (options, multi) = switch (_triageStep) {
      0 => (HealthCheckService.redFlags, true),
      1 => (HealthCheckService.symptoms, true),
      2 => (HealthCheckService.durations, false),
      _ => (HealthCheckService.severities, false),
    };
    final selected = _triageStep == 0
        ? _triageRedFlags
        : _triageStep == 1
        ? _triageSymptoms
        : const <String>{};
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 240),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Guided triage · step ${_triageStep + 1} of 4',
            style: TextStyle(
              color: context.accentDeep,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in options)
                    FilterChip(
                      label: Text(option),
                      selected: selected.contains(option),
                      showCheckmark: false,
                      onSelected: (on) {
                        if (!multi) {
                          if (_triageStep == 2) _triageDuration = option;
                          _triageAnswer(option);
                          return;
                        }
                        setState(
                          () => on
                              ? selected.add(option)
                              : selected.remove(option),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          if (multi)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AppButton(
                label: selected.isEmpty
                    ? 'None of these — continue'
                    : 'Continue (${selected.length} selected)',
                onPressed: () => _triageAnswer(
                  selected.isEmpty ? 'None of these' : selected.join(', '),
                ),
              ),
            ),
          TextButton(
            onPressed: () {
              setState(() => _triageStep = -1);
              _appendMessage('assistant', 'Guided triage cancelled.');
            },
            child: const Text('Cancel triage'),
          ),
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'VetAware AI is typing',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Opacity(
                opacity: 0.3 + 0.7 * ((_controller.value * 3 - i) % 1).abs(),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
