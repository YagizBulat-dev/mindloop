import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../card_quality/logic/card_quality.dart';
import '../../../card_quality/presentation/card_quality_panel.dart';
import '../../../card_quality/service/card_coach_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../controllers/deck_controller.dart';
import '../../data/models/app_card.dart';
import '../widgets/tag_input_field.dart';

class CardFormScreen extends StatefulWidget {
  const CardFormScreen({super.key});

  @override
  State<CardFormScreen> createState() => _CardFormScreenState();
}

class _CardFormScreenState extends State<CardFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _front;
  late final TextEditingController _back;
  late final DeckController _deckController;
  late final CardCoachService _coach;
  List<String> _tags = [];
  Timer? _qualityDebounce;
  CardQualityResult _quality = const CardQualityResult([]);
  String? _deckId;
  String? _cardId;
  var _argumentsValid = false;

  // --- New state fields ---
  CardType _selectedType = CardType.basic;
  String? _imagePath;
  String? _audioPath;

  AppCard? _existingCardCache;

  AppCard? get _existingCard {
    if (_existingCardCache != null || _cardId == null) {
      return _existingCardCache;
    }
    _existingCardCache = _deckController.cards
        .where((item) => item.id == _cardId)
        .firstOrNull;
    return _existingCardCache;
  }

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is Map) {
      final deckId = args['deckId'];
      final cardId = args['cardId'];
      _deckId = deckId is String && deckId.trim().isNotEmpty ? deckId : null;
      _cardId = cardId is String && cardId.trim().isNotEmpty ? cardId : null;
    }
    _deckController = Get.find<DeckController>();
    _coach = Get.find<CardCoachService>();
    final card = _existingCard;
    _argumentsValid =
        _deckId != null &&
        _deckController.deckById(_deckId!) != null &&
        (_cardId == null || card?.deckId == _deckId);
    // Restore existing card state for new fields.
    if (card != null) {
      _selectedType = card.effectiveCardType;
      _imagePath = card.imagePath;
      _audioPath = card.audioPath;
    }

    _front = TextEditingController(text: card?.front);
    _back = TextEditingController(text: card?.back);
    _tags = List<String>.of(card?.tags ?? const []);

    // Defer listeners until after the first frame to avoid triggering
    // _onEdited when EditableText syncs its cursor position during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _front.addListener(_onEdited);
      _back.addListener(_onEdited);
    });

    _runQualityAnalysis();
  }

  void _onEdited() {
    _qualityDebounce?.cancel();
    _qualityDebounce = Timer(
      const Duration(milliseconds: 250),
      _runQualityAnalysis,
    );
  }

  void _runQualityAnalysis() {
    if (!mounted) return;
    setState(() {
      _quality = analyzeCardQuality(
        front: _front.text,
        back: _back.text,
        siblings: _deckController.cards,
        exclude: _existingCard,
      );
    });
  }

  @override
  void dispose() {
    _qualityDebounce?.cancel();
    _front.dispose();
    _back.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Contextual labels
  // ---------------------------------------------------------------------------

  String get _frontLabel => switch (_selectedType) {
    CardType.basic => 'Ön yüz',
    CardType.reverse => 'Soru',
    CardType.cloze => 'Cümle (boşluk {{1::cevap}})',
  };

  String get _frontHint => switch (_selectedType) {
    CardType.basic => 'Soru veya ipucu',
    CardType.reverse => 'Soru',
    CardType.cloze => 'Örnek: Türkiye\'nin başkenti {{1::Ankara}}',
  };

  String get _backLabel => switch (_selectedType) {
    CardType.basic => 'Arka yüz',
    CardType.reverse => 'Cevap',
    CardType.cloze => 'Cevap (isteğe bağlı)',
  };

  String get _backHint => switch (_selectedType) {
    CardType.basic => 'Cevap veya açıklama',
    CardType.reverse => 'Cevap',
    CardType.cloze =>
      'Cevap: {{1::Ankara}} (otomatik oluşturulur, boş bırakabilirsin)',
  };

  bool get _isCloze => _selectedType == CardType.cloze;

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) => !_argumentsValid
      ? Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 16),
                    const Text('Geçersiz deste veya kart bilgisi.'),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: Get.back,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Geri dön'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
      : Scaffold(
          appBar: AppBar(
            title: Text(_cardId == null ? 'Yeni kart' : 'Kartı düzenle'),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // --- Card type selector ---
                        _buildCardTypeSelector(),
                        const SizedBox(height: 20),

                        // --- Reverse-mode helper text ---
                        if (_selectedType == CardType.reverse)
                          _InfoBanner(
                            text:
                                'Soru–Cevap çifti (ters yönlü sor): '
                                'Kart gösterildiğinde önce soru sorulur, '
                                'sonra cevap gösterilir.',
                          ),

                        // --- Front field ---
                        TextFormField(
                          controller: _front,
                          minLines: 3,
                          maxLines: 8,
                          autofocus: true,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            labelText: _frontLabel,
                            hintText: _frontHint,
                          ),
                          validator: _required,
                        ),
                        const SizedBox(height: 20),

                        // --- Back field ---
                        TextFormField(
                          controller: _back,
                          minLines: 4,
                          maxLines: 12,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            labelText: _backLabel,
                            hintText: _backHint,
                            helperText: _isCloze
                                ? 'Arka yüzü boş bırakırsanız cevap otomatik oluşturulur.'
                                : null,
                          ),
                          // Cloze back field is optional.
                          validator: _isCloze ? null : _required,
                        ),
                        const SizedBox(height: 20),

                        // --- Media section ---
                        _buildMediaSection(),
                        const SizedBox(height: 20),

                        // --- Quality panel ---
                        if (_quality.hasWarnings) ...[
                          CardQualityPanel(result: _quality),
                          const SizedBox(height: 16),
                        ],

                        // --- Tags ---
                        TagInputField(
                          key: const ValueKey('card-tags'),
                          initialTags: _tags,
                          onChanged: (tags) => _tags = tags,
                        ),
                        const SizedBox(height: 28),

                        // --- Save button ---
                        FilledButton(
                          onPressed: _save,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Text('Kartı kaydet'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

  // ---------------------------------------------------------------------------
  // Card type selector
  // ---------------------------------------------------------------------------

  Widget _buildCardTypeSelector() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Kart tipi', style: theme.textTheme.titleSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Basic'),
              avatar: const Icon(Icons.view_carousel_outlined, size: 18),
              selected: _selectedType == CardType.basic,
              onSelected: (_) => setState(() => _selectedType = CardType.basic),
            ),
            ChoiceChip(
              label: const Text('Reverse'),
              avatar: const Icon(Icons.swap_horiz, size: 18),
              selected: _selectedType == CardType.reverse,
              onSelected: (_) =>
                  setState(() => _selectedType = CardType.reverse),
            ),
            ChoiceChip(
              label: const Text('Cloze'),
              avatar: const Icon(Icons.text_format_outlined, size: 18),
              selected: _selectedType == CardType.cloze,
              onSelected: (_) => setState(() => _selectedType = CardType.cloze),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Media section
  // ---------------------------------------------------------------------------

  Widget _buildMediaSection() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Medya (isteğe bağlı)', style: theme.textTheme.titleSmall),
        const SizedBox(height: 10),
        Row(
          children: [
            // Image button
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: const Text('Resim ekle'),
              ),
            ),
            const SizedBox(width: 12),
            // Audio button
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickAudio,
                icon: const Icon(Icons.audiotrack_outlined, size: 18),
                label: const Text('Ses ekle'),
              ),
            ),
          ],
        ),
        // Show attached media previews
        if (_imagePath != null || _audioPath != null) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_imagePath != null)
                _MediaChip(
                  label: _fileName(_imagePath!),
                  icon: Icons.image,
                  onRemove: () => setState(() => _imagePath = null),
                ),
              if (_audioPath != null)
                _MediaChip(
                  label: _fileName(_audioPath!),
                  icon: Icons.audiotrack,
                  onRemove: () => setState(() => _audioPath = null),
                ),
            ],
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Media pickers
  // ---------------------------------------------------------------------------

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Kameradan çek'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeriden seç'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final file = await _picker.pickImage(source: source);
    if (file != null && mounted) {
      setState(() => _imagePath = file.path);
    }
  }

  Future<void> _pickAudio() async {
    // Use image_picker's general file picking via gallery for audio.
    // In a production app we'd use file_picker; for now we pick from gallery
    // which also allows audio selection on most devices.
    final file = await _picker.pickMedia();
    if (file != null && mounted) {
      setState(() => _audioPath = file.path);
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  String _fileName(String path) {
    final parts = path.split('/');
    return parts.isNotEmpty ? parts.last : path;
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Bu alan boş bırakılamaz.' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = _deckController;
    final card = _existingCard;

    // Determine the back text: for cloze, auto-generate if left empty.
    var backText = _back.text;
    if (_isCloze && backText.trim().isEmpty) {
      // Build "Cevap: {{1::answer1}}, {{2::answer2}}" from front
      final parsed = _front.text;
      final regex = RegExp(r'\{\{(\d+)::(.+?)\}\}');
      final matches = regex.allMatches(parsed).toList();
      if (matches.isNotEmpty) {
        backText = matches
            .map((m) => 'Cevap: {{${m.group(1)}::${m.group(2)}}}')
            .join('\n');
      } else {
        backText = _front.text; // Fallback — no cloze markers found
      }
    }

    // The coach runs before saving: blocking issues (required-empty) stop the
    // save, while warnings are purely informational and never block.
    final analysis = await _coach.analyzeCard(
      card ??
          AppCard(
            id: '',
            deckId: _deckId!,
            front: _front.text,
            back: backText,
            createdAt: DateTime.now(),
            tags: _tags,
            cardType: _selectedType.value,
            imagePath: _imagePath,
            audioPath: _audioPath,
          ),
      siblings: controller.cards,
    );
    if (analysis.hasBlocking) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kart kaydedilmedi: ön ve arka yüz boş bırakılamaz.'),
          ),
        );
      }
      return;
    }
    try {
      if (card == null) {
        await controller.addCard(
          deckId: _deckId!,
          front: _front.text,
          back: backText,
          tags: _tags,
          cardType: _selectedType.value,
          imagePath: _imagePath,
          audioPath: _audioPath,
        );
      } else {
        await controller.updateCard(
          card,
          front: _front.text,
          back: backText,
          tags: _tags,
          cardType: _selectedType.value,
          imagePath: _imagePath,
          audioPath: _audioPath,
        );
      }
      Get.back<void>();
      Get.snackbar(
        'Kaydedildi',
        card == null ? 'Kart desteye eklendi.' : 'Kart güncellendi.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Kart kaydedilemedi.')));
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Helper widgets
// ---------------------------------------------------------------------------

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppTheme.terracotta.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: AppTheme.terracotta),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.terracotta,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaChip extends StatelessWidget {
  const _MediaChip({
    required this.label,
    required this.icon,
    required this.onRemove,
  });

  final String label;
  final IconData icon;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      avatar: Icon(icon, size: 16),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      deleteIcon: const Icon(Icons.close, size: 16),
      deleteButtonTooltipMessage: 'Medyayı kaldır',
      onDeleted: onRemove,
      visualDensity: VisualDensity.compact,
    );
  }
}
