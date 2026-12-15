import 'package:flutter/material.dart';
import '../data/agree_rules.dart';
import '../state/app_state.dart';
import 'theme.dart';

/// Terms-style pop-up. Readers agree to the community guidelines during onboarding; authors agree to the author guidelines.
/// Returns true once the person has tapped the agree button and the server has recorded it.
Future<bool> showGuidelinesAgree(BuildContext context, {required bool author}) async {
  final s = AppState.I;
  var text = '${author ? s.cfg['authorGuidelines'] : s.cfg['readerGuidelines']}'.trim();
  if (text.isEmpty || text == 'null') text = author ? authorRules : readerRules;
  var busy = false;
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (d) => PopScope(
      canPop: false,
      child: StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(author ? 'Author guidelines' : 'Community guidelines', style: FrText.display(size: 22)),
          contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          content: SizedBox(
            width: double.maxFinite,
            child: Scrollbar(child: SingleChildScrollView(child: SelectableText(text, style: FrText.body(size: 13, color: FrColors.ink)))),
          ),
          actions: [
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      set(() => busy = true);
                      final r = await s.acceptGuidelines(author: author);
                      if (!d.mounted) return;
                      if (r) {
                        Navigator.pop(d, true);
                      } else {
                        set(() => busy = false);
                        ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Could not save. Check your connection and try again.')));
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: FrColors.plum),
              child: Text(author ? 'I agree' : 'OK, I agree'),
            ),
          ],
        ),
      ),
    ),
  );
  return ok == true;
}
