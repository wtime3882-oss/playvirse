import 'package:flutter/material.dart';
import '../models/playvirse_models.dart';

class AvatarBadge extends StatelessWidget {
  final AvatarStyle style;
  final double radius;

  const AvatarBadge({
    super.key,
    required this.style,
    this.radius = 26,
  });

  @override
  Widget build(BuildContext context) {
    final skin = AvatarStyle.skinTones[style.skinIndex % AvatarStyle.skinTones.length];
    final hair = AvatarStyle.hairColors[style.hairIndex % AvatarStyle.hairColors.length];
    final accessory = AvatarStyle.accessories[style.accessoryIndex % AvatarStyle.accessories.length];
    final frame = AvatarStyle.frameColors[style.frameColorIndex % AvatarStyle.frameColors.length];

    return Container(
      width: radius * 2 + 6,
      height: radius * 2 + 6,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [frame, const Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: skin,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: radius * 1.15,
                  height: radius * 0.42,
                  decoration: BoxDecoration(
                    color: hair,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(radius * 0.5),
                      bottom: Radius.circular(radius * 0.14),
                    ),
                  ),
                ),
                SizedBox(height: radius * 0.14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(radius: radius * 0.085, backgroundColor: const Color(0xFF1F1A24)),
                    SizedBox(width: radius * 0.28),
                    CircleAvatar(radius: radius * 0.085, backgroundColor: const Color(0xFF1F1A24)),
                  ],
                ),
                SizedBox(height: radius * 0.14),
                Container(
                  width: radius * 0.34,
                  height: radius * 0.09,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9F1239),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: EdgeInsets.all(radius * 0.14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E163B),
                shape: BoxShape.circle,
                border: Border.all(color: frame, width: 1.4),
              ),
              child: Icon(accessory, size: radius * 0.38, color: frame),
            ),
          ),
        ],
      ),
    );
  }
}

Future<AvatarStyle?> showAvatarCustomizerDialog(
  BuildContext context,
  AvatarStyle current,
) {
  var draft = current;
  return showDialog<AvatarStyle>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        backgroundColor: const Color(0xFF1E163B),
        title: const Text('Avatar Style Badlein'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AvatarBadge(style: draft, radius: 38),
            const SizedBox(height: 16),
            _ColorPickerRow(
              label: 'Skin',
              colors: AvatarStyle.skinTones,
              selectedIndex: draft.skinIndex,
              onSelect: (i) => setDialogState(() => draft = draft.copyWith(skinIndex: i)),
            ),
            const SizedBox(height: 10),
            _ColorPickerRow(
              label: 'Hair',
              colors: AvatarStyle.hairColors,
              selectedIndex: draft.hairIndex,
              onSelect: (i) => setDialogState(() => draft = draft.copyWith(hairIndex: i)),
            ),
            const SizedBox(height: 10),
            _ColorPickerRow(
              label: 'Frame',
              colors: AvatarStyle.frameColors,
              selectedIndex: draft.frameColorIndex,
              onSelect: (i) => setDialogState(() => draft = draft.copyWith(frameColorIndex: i)),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const SizedBox(width: 56, child: Text('Badge', style: TextStyle(fontSize: 12))),
                for (var i = 0; i < AvatarStyle.accessories.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => setDialogState(() => draft = draft.copyWith(accessoryIndex: i)),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: draft.accessoryIndex == i ? const Color(0xFF7C3AED) : Colors.white10,
                        ),
                        child: Icon(AvatarStyle.accessories[i], size: 18, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, draft), child: const Text('Save')),
        ],
      ),
    ),
  );
}

class _ColorPickerRow extends StatelessWidget {
  final String label;
  final List<Color> colors;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _ColorPickerRow({
    required this.label,
    required this.colors,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 56, child: Text(label, style: const TextStyle(fontSize: 12))),
        for (var i = 0; i < colors.length; i++)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelect(i),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: colors[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selectedIndex == i ? Colors.white : Colors.transparent,
                    width: 2.2,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
