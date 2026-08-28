import 'package:flutter/material.dart';

import '../../../../core/utils/tag_utils.dart';

/// Chip-based tag entry used by the card and learning-goal forms.
///
/// Tags are added with Enter or by typing a comma/semicolon, normalized with
/// [normalizeTags] (`#` removed, trimmed, lowercased, de-duplicated) and shown
/// as removable chips. The parent is notified through [onChanged] whenever the
/// list changes, so it never needs to parse the text field itself.
class TagInputField extends StatefulWidget {
  const TagInputField({
    super.key,
    required this.initialTags,
    required this.onChanged,
    this.labelText = 'Etiketler (isteğe bağlı)',
    this.hintText = 'yazıp virgül veya Enter ile ekleyin',
  });

  final List<String> initialTags;
  final ValueChanged<List<String>> onChanged;
  final String labelText;
  final String hintText;

  @override
  State<TagInputField> createState() => _TagInputFieldState();
}

class _TagInputFieldState extends State<TagInputField> {
  late final TextEditingController _controller = TextEditingController();
  late List<String> _tags = List<String>.of(widget.initialTags);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final normalized = normalizeTags([_controller.text]);
    _controller.clear();
    if (normalized.isEmpty) return;
    setState(() {
      for (final tag in normalized) {
        if (!_tags.contains(tag)) _tags.add(tag);
      }
    });
    widget.onChanged(List<String>.unmodifiable(_tags));
  }

  void _remove(String tag) {
    setState(() {
      _tags = _tags.where((item) => item != tag).toList();
    });
    widget.onChanged(List<String>.unmodifiable(_tags));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_tags.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in _tags)
                InputChip(
                  label: Text('#$tag'),
                  onDeleted: () => _remove(tag),
                  deleteButtonTooltipMessage: '"$tag" etiketini kaldır',
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          controller: _controller,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          onChanged: (value) {
            if (value.contains(',') || value.contains(';')) _submit();
          },
          decoration: InputDecoration(
            labelText: widget.labelText,
            hintText: widget.hintText,
            helperText:
                'Etiketler küçük harfe çevrilir; # işaretine gerek yok.',
            helperStyle: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
