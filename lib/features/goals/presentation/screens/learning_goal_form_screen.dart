import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../decks/controllers/deck_controller.dart';
import '../../../decks/presentation/widgets/tag_input_field.dart';
import '../../controllers/learning_goal_controller.dart';
import '../../data/models/learning_goal.dart';

/// Create/edit form for a learning goal: title, exam date, at least one deck
/// and optional tags (chip-based multi-select) which scope the planner.
class LearningGoalFormScreen extends StatefulWidget {
  const LearningGoalFormScreen({super.key});

  @override
  State<LearningGoalFormScreen> createState() => _LearningGoalFormScreenState();
}

class _LearningGoalFormScreenState extends State<LearningGoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  LearningGoal? _goal;
  DateTime? _examDate;
  final Set<String> _selectedDeckIds = {};
  List<String> _tags = [];

  bool get _isEditing => _goal != null;

  @override
  void initState() {
    super.initState();
    final argument = Get.arguments;
    final goalId = argument is String && argument.trim().isNotEmpty
        ? argument
        : null;
    if (goalId != null) {
      _goal = Get.find<LearningGoalController>().goalById(goalId);
    }
    _title = TextEditingController(text: _goal?.title);
    _tags = List<String>.of(_goal?.tags ?? const []);
    _examDate = _goal?.examDate;
    if (_goal != null) {
      _selectedDeckIds.addAll(_goal!.deckIds);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decks = Get.find<DeckController>().decks;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Hedefi düzenle' : 'Yeni öğrenme hedefi'),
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
                    TextFormField(
                      controller: _title,
                      autofocus: true,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Başlık',
                        hintText: 'Örn. İspanyolca sınavı',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Bir başlık girin.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.event_outlined),
                        title: Text(
                          _examDate == null
                              ? 'Sınav tarihi seç'
                              : 'Sınav: ${_formatDate(_examDate!)}',
                        ),
                        trailing: const Icon(Icons.edit_calendar_outlined),
                        onTap: _pickDate,
                      ),
                    ),
                    if (_examDate != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _isPastDate(_examDate!)
                            ? 'Seçtiğin tarih geçmişte; yine de kaydedebilirsin.'
                            : 'Sınava ${_remainingDays(_examDate!)} gün.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      'Desteler',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    const Text('En az bir deste seç.'),
                    const SizedBox(height: 8),
                    if (decks.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Önce Desteler sekmesinden bir deste oluşturmalısın.',
                          ),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: [
                            for (final deck in decks)
                              CheckboxListTile(
                                value: _selectedDeckIds.contains(deck.id),
                                title: Text(deck.name),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                onChanged: (checked) => setState(() {
                                  if (checked == true) {
                                    _selectedDeckIds.add(deck.id);
                                  } else {
                                    _selectedDeckIds.remove(deck.id);
                                  }
                                }),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    TagInputField(
                      key: const ValueKey('goal-tags'),
                      initialTags: _tags,
                      onChanged: (tags) => _tags = tags,
                    ),
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: _save,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text('Kaydet'),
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
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _examDate ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _examDate = picked);
    }
  }

  bool _isPastDate(DateTime date) {
    final today = DateTime.now();
    final d = DateTime(date.year, date.month, date.day);
    final t = DateTime(today.year, today.month, today.day);
    return d.isBefore(t);
  }

  int _remainingDays(DateTime date) {
    final today = DateTime.now();
    final d = DateTime(date.year, date.month, date.day);
    final t = DateTime(today.year, today.month, today.day);
    return d.difference(t).inDays;
  }

  String _formatDate(DateTime date) => '${date.day}.${date.month}.${date.year}';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDeckIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('En az bir deste seçmelisin.')),
      );
      return;
    }
    final examDate = _examDate;
    if (examDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bir sınav tarihi seçmelisin.')),
      );
      return;
    }
    final controller = Get.find<LearningGoalController>();
    final tags = _tags;
    try {
      if (_goal == null) {
        await controller.createGoal(
          title: _title.text,
          examDate: examDate,
          deckIds: _selectedDeckIds.toList(),
          tags: tags,
        );
      } else {
        await controller.updateGoal(
          _goal!,
          title: _title.text,
          examDate: examDate,
          deckIds: _selectedDeckIds.toList(),
          tags: tags,
        );
      }
      Get.back<void>();
      Get.snackbar(
        'Kaydedildi',
        _goal == null
            ? 'Öğrenme hedefi oluşturuldu.'
            : 'Öğrenme hedefi güncellendi.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Hedef kaydedilemedi.')));
      }
    }
  }
}
