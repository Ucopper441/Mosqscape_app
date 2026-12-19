import 'package:flutter/material.dart';
import '../theme/mosqscape_theme.dart';
import '../controllers/saved_places.dart';
import '../models/destination_model.dart';

class BookmarkButton extends StatelessWidget {
  const BookmarkButton(this.destination, {super.key, this.compact = false});
  final DestinationModel destination;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final store = SavedScope.of(context);
    final saved = store.contains(destination);
    final label = saved ? 'Remove from saved places' : 'Save place';
    final icon = Icon(
      saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
    );
    Future<void> toggle() async {
      final messenger = ScaffoldMessenger.of(context);
      final ok = await store.setSaved(destination, !saved);
      if (!messenger.mounted) return;
      messenger.clearSnackBars();
      if (!ok) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Could not update saved places. Check device storage and try again.',
            ),
          ),
        );
      } else if (saved && compact) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Removed ${destination.name}'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                final restored = await store.setSaved(destination, true);
                if (!restored && messenger.mounted)
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Could not restore this place.'),
                    ),
                  );
              },
            ),
          ),
        );
      }
    }

    if (compact)
      return IconButton(
        tooltip: label,
        onPressed: store.busy ? null : toggle,
        icon: icon,
        color: MosqColors.emerald,
      );
    return Tooltip(
      message: label,
      child: FilledButton.icon(
        onPressed: store.busy ? null : toggle,
        style: FilledButton.styleFrom(
          backgroundColor: saved ? MosqColors.emerald : Colors.white,
          foregroundColor: saved ? Colors.white : MosqColors.pine,
          elevation: 2,
          minimumSize: const Size(96, 48),
        ),
        icon: icon,
        label: Text(saved ? 'Saved' : 'Save'),
      ),
    );
  }
}
