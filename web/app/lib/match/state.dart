import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/client.dart';
import '../api/models.dart';
import '../providers.dart';

/// One card of a column. Two phrases with the same [pair] belong together.
class Phrase {
  const Phrase(this.text, this.pair);

  final String text;

  /// The index of the pair in the round.
  final int pair;
}

@immutable
class MatchState {
  const MatchState({
    this.languages,
    this.language,
    this.kind = 'phrases',
    this.first = const [],
    this.second = const [],
    this.picks = const {},
    this.selected,
    this.revealed = false,
    this.loading = false,
    this.error,
  });

  /// The codes of the languages with a deck: the first one is the language
  /// of the first round. Null until the decks load.
  final List<String>? languages;

  /// The language of the round.
  final String? language;

  /// What the round has: 'phrases' or 'words', the `kind` of the API.
  final String kind;

  /// The two columns. The study language is in [first] in each second round.
  final List<Phrase> first;
  final List<Phrase> second;

  /// The pairs of the user: a phrase of [first] to a phrase of [second].
  final Map<Phrase, Phrase> picks;

  /// The phrase that waits for its partner.
  final Phrase? selected;

  /// The round is over, and the tab shows the result.
  final bool revealed;
  final bool loading;
  final Object? error;

  /// The pairs of the user that belong together.
  int get right =>
      picks.entries.where((pick) => pick.key.pair == pick.value.pair).length;
}

final matchProvider = NotifierProvider<Match, MatchState>(Match.new);

/// The round of the Match tab: the two columns and the pairs of the user.
class Match extends Notifier<MatchState> {
  late Api _api;

  /// Changes with each load, so the answer of an older load is dropped.
  int _load = 0;
  bool _studyFirst = false;

  @override
  MatchState build() {
    _api = ref.watch(apiProvider);
    unawaited(Future.microtask(newRound));
    return const MatchState();
  }

  /// New pairs from the server, of [language] and [kind] or of the ones of
  /// now.
  Future<void> newRound({String? language, String? kind}) async {
    final load = ++_load;
    var languages = state.languages;
    var code = language ?? state.language;
    final of = kind ?? state.kind;
    state = MatchState(
      languages: languages,
      language: code,
      kind: of,
      loading: true,
    );
    try {
      languages ??= {
        for (final deck in (await _api.flashcards.decks()).decks) deck.language,
      }.toList();
      code ??= languages.firstOrNull;
      final pairs = code == null
          ? const <MatchPair>[]
          : (await _api.flashcards.match(code, of)).pairs;
      if (!ref.mounted || load != _load) return;
      _studyFirst = !_studyFirst;
      final study = [
        for (final (index, pair) in pairs.indexed) Phrase(pair.study, index),
      ];
      final english = [
        for (final (index, pair) in pairs.indexed) Phrase(pair.english, index),
      ];
      state = MatchState(
        languages: languages,
        language: code,
        kind: of,
        first: _studyFirst ? study : english,
        second: (_studyFirst ? english : study)..shuffle(),
      );
    } on Object catch (error) {
      if (!ref.mounted || load != _load) return;
      state = MatchState(
        languages: languages,
        language: code,
        kind: of,
        error: error,
      );
    }
  }

  MatchState _round({
    Map<Phrase, Phrase>? picks,
    Phrase? selected,
    bool revealed = false,
  }) => MatchState(
    languages: state.languages,
    language: state.language,
    kind: state.kind,
    first: state.first,
    second: state.second,
    picks: picks ?? state.picks,
    selected: selected,
    revealed: revealed,
  );

  /// Select [phrase], or pair it with the selected phrase of the other
  /// column. A phrase has one partner: the new pair replaces an older one.
  /// The last pair shows the result.
  void tap(Phrase phrase) {
    if (state.revealed) return;
    final selected = state.selected;
    final inFirst = state.first.contains(phrase);
    if (selected == null || state.first.contains(selected) == inFirst) {
      state = _round(selected: identical(selected, phrase) ? null : phrase);
      return;
    }
    final (from, to) = inFirst ? (phrase, selected) : (selected, phrase);
    final picks = {
      for (final pick in state.picks.entries)
        if (pick.key != from && pick.value != to) pick.key: pick.value,
      from: to,
    };
    state = _round(picks: picks, revealed: picks.length == state.first.length);
  }

  /// Show the result. A phrase with no partner is not right.
  void check() => state = _round(revealed: true);
}
