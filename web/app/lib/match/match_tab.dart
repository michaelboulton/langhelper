import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/models.dart';
import '../breakdown/links.dart';
import '../breakdown/state.dart';
import '../breakdown/tags.dart';
import '../i18n/i18n.dart';
import 'state.dart';

/// The tags whose chip colours mark the pairs of the result.
const _pairColors = ['NOUN', 'VERB', 'ADJ', 'PRON', 'ADP'];

/// The title of the tab. It is also the title of the browser tab.
class MatchTitle extends StatelessWidget {
  const MatchTitle({super.key});

  @override
  Widget build(BuildContext context) {
    final title = I18n.of(context).t('tab-match');
    return Title(
      title: title,
      color: Theme.of(context).primaryColor,
      child: Text(title),
    );
  }
}

/// The Match tab: two columns of phrases, and the user pairs each phrase
/// with its translation.
class MatchTab extends ConsumerWidget {
  const MatchTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i18n = I18n.of(context);
    final state = ref.watch(matchProvider);
    final match = ref.read(matchProvider.notifier);
    final names = ref.watch(
      breakdownProvider.select((state) => state.languages),
    );
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    // The study languages of the Breakdown tab, also one with no deck.
    final study = names?.study.values.toList() ?? const <LanguageInfo>[];
    final error = state.error;
    final playable = state.first.length > 1;
    final status = error != null
        ? i18n.errorText(error)
        : state.loading
        ? i18n.t('status-working')
        : !playable
        ? i18n.t('match-no-cards')
        : state.revealed
        ? i18n.t('match-score', {
            'right': state.right,
            'total': state.first.length,
          })
        : '';
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 64),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(i18n.t('match-intro'), style: TextStyle(color: muted)),
                if (study.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(i18n.t('match-language')),
                      Semantics(
                        label: i18n.t('match-language'),
                        child: DropdownButton<String>(
                          // Null until the first round knows its language.
                          value:
                              names?.study.containsKey(state.language) ?? false
                              ? state.language
                              : null,
                          onChanged: (code) {
                            if (code == null) return;
                            unawaited(match.newRound(language: code));
                          },
                          items: [
                            for (final info in study)
                              DropdownMenuItem(
                                value: info.code,
                                child: Text(i18n.languageName(info)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: [
                      for (final kind in const ['phrases', 'words'])
                        ButtonSegment(
                          value: kind,
                          label: Text(i18n.t('match-kind-$kind')),
                        ),
                    ],
                    selected: {state.kind},
                    onSelectionChanged: (chosen) =>
                        unawaited(match.newRound(kind: chosen.single)),
                  ),
                ),
                const SizedBox(height: 16),
                if (playable)
                  LinkLayer(
                    axis: Axis.horizontal,
                    selected: state.selected,
                    links: [
                      for (final pick in state.picks.entries)
                        (
                          upper: pick.key,
                          lower: pick.value,
                          // After the result, a dashed curve is a wrong pair.
                          guess:
                              state.revealed &&
                              pick.key.pair != pick.value.pair,
                        ),
                    ],
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final column in [state.first, state.second]) ...[
                          // The room for the curves.
                          if (identical(column, state.second))
                            const SizedBox(width: 56),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final phrase in column)
                                  _PhraseCard(phrase: phrase, state: state),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (status.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        status,
                        style: TextStyle(
                          color: error != null
                              ? const Color(0xFFC0392B)
                              : state.revealed
                              ? null
                              : muted,
                        ),
                      ),
                    ),
                  ),
                if (!state.loading)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: playable && !state.revealed
                          ? FilledButton(
                              onPressed: match.check,
                              child: Text(i18n.t('match-check')),
                            )
                          : FilledButton(
                              onPressed: () => unawaited(match.newRound()),
                              child: Text(i18n.t('match-new-round')),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One phrase. After the result, the two phrases of a pair have the same
/// colour and number, and a phrase of the first column shows if the user
/// found its partner.
class _PhraseCard extends ConsumerWidget {
  const _PhraseCard({required this.phrase, required this.state});

  final Phrase phrase;
  final MatchState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i18n = I18n.of(context);
    final scheme = Theme.of(context).colorScheme;
    final selected = identical(state.selected, phrase);
    final revealed = state.revealed;
    final partner = state.picks[phrase];
    final right = partner?.pair == phrase.pair;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        child: Material(
          key: chipKey(phrase),
          color: revealed
              ? uposColor(_pairColors[phrase.pair % _pairColors.length])
              : selected
              ? scheme.primaryContainer
              : scheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: revealed
                ? null
                : () => ref.read(matchProvider.notifier).tap(phrase),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        revealed
                            ? '${phrase.pair + 1}. ${phrase.text}'
                            : phrase.text,
                        style: revealed
                            ? const TextStyle(color: chipText)
                            : null,
                      ),
                    ),
                    if (revealed && state.first.contains(phrase))
                      Icon(
                        right ? Icons.check : Icons.close,
                        semanticLabel: i18n.t(
                          right ? 'match-right' : 'match-wrong',
                        ),
                        color: chipText,
                        size: 20,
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
}
