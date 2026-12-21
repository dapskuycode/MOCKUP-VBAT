import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

/// Photo of the signed-in user, or [initials] when there is none to show.
/// Place it in a clipped box of a fixed size.
class UserPhoto extends StatelessWidget {
  final Widget initials;
  const UserPhoto({super.key, required this.initials});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: SessionManager.avatarUrlNotifier,
      builder: (context, raw, _) {
        final url = resolveMediaUrl(raw);
        if (!url.startsWith('http')) return initials;
        return SizedBox.expand(
          child: Image.network(
            url,
            fit: BoxFit.cover,
            cacheWidth: 256,
            frameBuilder: (_, child, frame, _) =>
                frame == null ? Center(child: initials) : child,
            errorBuilder: (_, _, _) => Center(child: initials),
          ),
        );
      },
    );
  }
}
