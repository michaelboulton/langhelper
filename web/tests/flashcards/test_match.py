"""The phrases of the Match tab."""

from fastapi.testclient import TestClient
from tlhelper import app as service
from tlhelper.flashcards import decks, routes, store
from tlhelper.flashcards.grade import GOOD

TOML = """
name = "{name}"
language = "{language}"
english_field = "Front"
answer_field = "Back"
"""
# Not phrases: one word, a slash, and two accepted answers.
OTHERS = [
    ("guid-house", "house", "kuća"),
    ("guid-slash", "she has", "Elle a/egli a"),
    ("guid-two", "hello there", "bok tamo; zdravo tamo"),
]
PHRASES = [(f"guid-{n}", f"good day {n}", f"dobar dan {n}") for n in range(15)]


def add_deck(deck_dir, make_apkg, stem, notes, language="hr"):
    make_apkg(deck_dir / f"{stem}.apkg", notes)
    (deck_dir / f"{stem}.toml").write_text(
        TOML.format(name=stem, language=language), encoding="utf-8"
    )


def studies(user, language="hr"):
    return sorted(pair["study"] for pair in store.match_pairs(user, language, 100))


def test_the_seen_phrases_and_ten_more(deck_dir, make_apkg, clock):
    add_deck(deck_dir, make_apkg, "basics", OTHERS + PHRASES)
    add_deck(
        deck_dir, make_apkg, "german", [("guid-de", "good day", "guten Tag")], "de"
    )
    decks.import_decks()
    [basics] = [deck for deck in store.decks("user-1") if deck["language"] == "hr"]
    # The three notes that are no phrases, then two phrases.
    for _ in range(5):
        card = store.next_card("user-1", basics["id"])["card"]
        store.answer("user-1", card["id"], GOOD, "", None)

    first = [f"dobar dan {n}" for n in range(12)]
    assert studies("user-1") == sorted(first)
    # A deck that the user did not start gives its first ten.
    assert studies("user-2") == sorted(first[:10])
    assert studies("user-1", "de") == ["guten Tag"]
    assert studies("user-1", "xx") == []
    assert len(store.match_pairs("user-1", "hr")) == store.MATCH_PAIRS


def test_no_two_pairs_of_a_round_share_a_text(deck_dir, make_apkg, clock):
    notes = [
        ("guid-a", "good day", "dobar dan"),
        ("guid-b", "good day", "dobar dan vam"),
    ]
    add_deck(deck_dir, make_apkg, "basics", notes)
    decks.import_decks()
    for _ in range(20):
        assert len(store.match_pairs("user-1", "hr")) == 1


def test_a_round_of_single_words(deck_dir, make_apkg, clock, monkeypatch):
    words = [("guid-on", "on", "na"), ("guid-sea", "sea", "more")]
    add_deck(deck_dir, make_apkg, "basics", OTHERS + PHRASES + words)
    decks.import_decks()
    # Only the notes with one word and no alternatives.
    pairs = store.match_pairs("user-1", "hr", 100, keep=lambda study: True)
    assert sorted(pair["study"] for pair in pairs) == ["kuća", "more", "na"]
    pairs = store.match_pairs("user-1", "hr", 100, keep=lambda study: study != "na")
    assert sorted(pair["study"] for pair in pairs) == ["kuća", "more"]

    tags = {"na": "ADP", "more": "NOUN", "kuća": "NOUN"}

    class Tagger:
        def analyze(self, text, *, variant, check):
            return [{"words": [{"upos": tags[text]}, {"upos": "PUNCT"}]}]

    monkeypatch.setitem(routes.LANGUAGES, "hr", Tagger())
    routes.content_word.cache_clear()
    client = TestClient(service.app)
    for _ in range(5):
        response = client.get(
            "/api/v1/flashcards/match", params={"language": "hr", "kind": "words"}
        )
        studies_ = sorted(pair["study"] for pair in response.json()["pairs"])
        assert studies_ == ["kuća", "more"]
    routes.content_word.cache_clear()


def test_the_route(deck_dir, make_apkg, clock):
    add_deck(deck_dir, make_apkg, "basics", PHRASES[:1])
    decks.import_decks()
    # No `with`: the lifespan (and so the model warm-up) does not run.
    client = TestClient(service.app)
    response = client.get("/api/v1/flashcards/match", params={"language": "hr"})
    assert response.json() == {
        "pairs": [{"study": "dobar dan 0", "english": "good day 0"}]
    }
