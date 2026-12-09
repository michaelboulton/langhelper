# Sentence breakdown for Croatian, German, French and Italian on Fly.io

A small FastAPI service around NLP models: [spaCy](https://spacy.io/) models
for each study language, and larger transformer models on request, for example
[classla](https://github.com/clarinsi/classla) for Croatian. You enter a
sentence. The page
shows each word with a color for its part of speech and its base form (lemma).
Select a word to see its MULTEXT-East tag and its grammar features, for example
case, gender, number, tense and person.

The service started with Croatian, and most of this document describes
Croatian. The page has a list of study languages: Croatian, German, French and
Italian. English is always the other side of a translation. The section "Languages"
describes the differences and how to add a language.

On the fly.dev deployment, the page and the API need a login through Pocket
ID. The section "3. Turn on the login" below describes it. A local run has no
login. The API refuses texts over `MAX_TEXT_CHARS`.

## Files

| File             | Purpose                                                                 |
| ---------------- | ----------------------------------------------------------------------- |
| `tlhelper/app.py` | The FastAPI app: routes, the translation cache, the SQLite lemma counts |
| `tlhelper/translators/` | The machine translators: the `Translator` interface and DeepL. Its docstring says how to add one |
| `tlhelper/explain/` | The "explain with AI" buttons: the `Backend` interface, the OpenAI SDK backend, the Claude Code CLI backend, the questions as prompt templates, and the routes. Its docstring says how to add a backend or a question |
| `tlhelper/speech/` | The "Listen" buttons: the `Synthesizer` interface, the OpenAI-shaped speech API backend (the `tts/` service of this repo), and the routes. Its docstring says how to add a synthesizer |
| `tlhelper/audio_lessons/` | The audio lessons. `script.py` reads and writes the scripts of a course, and `routes.py` serves the courses in `DATA_ROOT/audio/` to the tab |
| `tlhelper/auth.py` | The OIDC login with Authlib. Only active on a fly.dev hostname        |
| `tlhelper/settings.py` | `DATA_ROOT` and `MAX_TEXT_CHARS`, which more than one module reads |
| `tlhelper/schemas.py` | The shapes of the API responses, for the OpenAPI schema |
| `tlhelper/align.py` | Links each word of the study language to its English word in the translation |
| `tlhelper/languages/__init__.py` | The list of languages                                   |
| `tlhelper/languages/base.py` | The `Language` interface, the slot for the one study model in memory, and the checks that all languages share (repeats, spelling) |
| `tlhelper/languages/spacy_words.py` | Tags a text with a spaCy model, for English, German, French, Italian and light Croatian |
| `tlhelper/languages/glosses.py` | Reads the English glosses from a data file               |
| `tlhelper/languages/croatian/` | `light.py` (the spaCy model), `heavy.py` (the classla pipelines), `grammar.py` (grammar checks) and `accents.py` (pitch accent lookup in `accents.db`) |
| `tlhelper/languages/english/` | `checks.py`: the basic checks of an English text that the user enters |
| `tlhelper/languages/german/` | `checks.py`: the grammar checks of a German text            |
| `tlhelper/languages/french/` | `checks.py`: the grammar checks of a French text            |
| `tlhelper/languages/italian/` | `checks.py`: the grammar checks of an Italian text          |
| `tlhelper/flashcards/` | The flashcards. `apkg.py` reads an Anki deck, and `decks.py` imports the decks. `store.py` keeps the progress of each user and the schedule. `grade.py` grades a typed answer, and `routes.py` is the API. `make_deck.py` makes a deck from a text file, `make_toml.py` writes the `.toml` of a deck, and `inspect_deck.py` shows the notes and the cards of a deck |
| `decks/`         | The decks that go in the image. The section "Flashcards" describes the files |
| `scripts/`       | Local tools for the admin, not in the image. `lessons.py` makes a deck of flashcards from the lessons of a course with the AI service. See `scripts/README.md` |
| `tlhelper/build_glosses.py` | Builds the data files below from the kaikki.org export. Not in the image |
| `tlhelper/languages/croatian/accents.db` | Generated SQLite file with the accented word forms and the English glosses from Wiktionary |
| `tlhelper/languages/german/glosses.db` | Generated SQLite file with the English glosses of the German words from Wiktionary |
| `tlhelper/languages/french/glosses.db` | Generated SQLite file with the English glosses of the French words from Wiktionary |
| `tlhelper/languages/italian/glosses.db` | Generated SQLite file with the English glosses of the Italian words from Wiktionary |
| `app/` | The page: a Flutter app. The app serves its build, `app/build/web`, at `/` and under `/static`. See "The Flutter app" |
| `app/lib/main.dart` | The start of the app: the text of the locale, the theme and the router |
| `app/lib/i18n/` | Loads the catalogs of the page text, and has `t()` and `tOr()`. See "The text of the app" |
| `app/assets/i18n/ui.ftl` | A copy of `tlhelper/languages/english/ui.ftl`, for an app that gets no catalog from the server |
| `app/lib/api/` | `models.dart` has the models of `tlhelper/schemas.py` that the page reads, and `client.dart` has the client of the API. `models.g.dart` is generated. See "The Flutter app" |
| `app/test/api/` | A copy of `/openapi.json` and a saved response of each route that the page reads, for the tests of the models |
| `app/web/` | `index.html`, the manifest and the icons of the app. See "Install on Android" |
| `app/assets/fonts/` | Noto Sans, Noto Sans Arabic and Noto Sans Hebrew, with their license `OFL.txt` |
| `pyproject.toml` | Dependencies. Pins `torch` to the CPU-only wheel index of the root `pyproject.toml` |
| `../uv.lock`     | Locked versions of the whole uv workspace. Update with `uv lock --upgrade` |
| `Dockerfile`     | A stage that builds the Flutter app, then `python:3.12-slim` plus `uv sync --frozen` with the build as the page in `/app/static`, runs as uid 1000. Its build context is the repository root |
| `entrypoint.sh`  | Makes sure that `/data` is writable, then execs uvicorn                 |
| `../docker-compose.yml` | Local run with Docker Compose and the models in `.data/` at the repository root, with a llama.cpp service for the AI buttons and the `tts/` service for the "Listen" buttons |
| `../example.env` | The keys for `docker-compose.yml`. Copy it to `.env`, which git ignores |
| `../podman-compose.yaml` | The same local run with rootless podman. See "With podman" |
| `tests/`         | The tests, one file for each module, with the languages in `tests/languages/` and the flashcards in `tests/flashcards/`. Run them with `uv run pytest` |
| `tests/shot.py`  | One picture of the Flutter app, with no test. See "Pictures of the page" |
| `example.fly.toml` | An example Fly app configuration: one shared-cpu-2x 4 GB machine that stops at idle, and a 2 GB volume. Copy it to `fly.toml`, which git ignores |

## API

`POST /api/v1/classify` with a JSON body:

| Field         | Default  | Meaning                                                          |
| ------------- | -------- | ---------------------------------------------------------------- |
| `text`        | required | The text, 1 to `MAX_TEXT_CHARS` characters                       |
| `language`    | `"hr"`   | The study language: `"hr"`, `"de"`, `"fr"` or `"it"`. Another value gets 422 |
| `heavy`       | `false`  | Use the large models of the study language. They are more exact, and the first request waits for their load. The section "Light and heavy models" describes them |
| `nonstandard` | `false`  | Use the models for casual text (slang, missing diacritics). Only Croatian has them, and they are large models |
| `track`       | `true`   | Add the lemmas of this text to the counts                        |
| `translate`   | `false`  | Add an English translation, with the same breakdown              |
| `source`      | `"study"` | The side that the text is in. `"en"` is for an English text     |

```bash
curl -s https://my-deployment-example.fly.dev/api/v1/classify \
  -H 'content-type: application/json' \
  -d '{"text": "Ona je bila kod kuće."}'
```

```json
{"type": "light", "language": "hr", "source": "study", "text": "Ona je bila kod kuće.",
 "sentences": [{"text": "Ona je bila kod kuće.",
   "words": [{"id": 1, "text": "Ona", "lemma": "on", "upos": "PRON", "xpos": "Pp3fsn",
              "feats": {"Case": "Nom", "Gender": "Fem", "Number": "Sing", "Person": "3", "PronType": "Prs"},
              "start_char": 0, "end_char": 3, "seen": 1}]}]}
```

Each Croatian word also has an `accent` key, which the example leaves out. The
"Accents" section describes it. Each Croatian word also has a `problems` list,
which is empty for most words. The "Grammar checks" section describes it.

`seen` is the number of times that lemma was counted, this request included. It
is `null` for punctuation, symbols and numerals, which the service does not
count.

If `translate` is set, the response has one more key:

```json
{"translation": {"text": "She was at home.",
   "sentences": [{"text": "She was at home.",
     "words": [{"id": 1, "text": "She", "lemma": "she", "upos": "PRON", "xpos": "PRP",
                "feats": {"Case": "Nom", "Gender": "Fem", "Number": "Sing", "Person": "3", "PronType": "Prs"},
                "start_char": 0, "end_char": 3}]}]}}
```

The English words have no `seen` key, because the service does not count them.
If the translation fails, the Croatian result still returns, and the key holds
the reason: `{"translation": {"error": "DEEPL_API_KEY is not set"}}`.

If `source` is `"en"`, the text is English, and the service translates it to
the study language. The response has the same shape. `text` and `sentences` are
the translation and its breakdown. `translation` is the English text that
you entered, and each of its words has a `problems` list. The section "English
to Croatian" describes it. `translate` and `nonstandard` have no effect. If the
translation fails, `sentences` is empty, and `translation` has the English
breakdown and an `error` key.

`GET /api/v1/lemmas?limit=50&language=hr` returns the most-seen lemmas of one
language. `GET /api/v1/languages` returns the study languages and English, each
with its name, its tag set name, its placeholder text and its dictionary links.
The page builds its list of languages from that. `GET /api/v1/status` returns
the models that are in memory and the model that loads now, as
`{"loading": "Croatian heavy", "loaded": ["English light"]}`. The page asks for
it while it shows the note about the load.

`GET /openapi.json` returns the OpenAPI schema of the API, and `GET /docs`
shows it as a page. The schema has the shape of each request and each response,
with a description of each attribute. The models are in `tlhelper/schemas.py`,
and the docstring under an attribute is its description. If a route returns a
new key, add the key to its model. The app refuses a response that does not fit
the model, and it drops a key that the model does not have.

On the fly.dev deployment, an API call without the login cookie gets 401. The
section "3. Turn on the login" below describes the login. The `curl` examples
work against a local run.

## The volume

The volume at `/data` holds these things:

- `classla_resources/`, the downloaded classla models, which are the heavy
  models of Croatian. The standard models download on the first request that
  sets `heavy`. The nonstandard models download on the first request that sets
  `nonstandard`. The spaCy models are in the image and not on the volume.
- `stanza_resources/`, the downloaded Stanza models, which are the heavy
  models of Italian. They download from Hugging Face on the first Italian
  request that sets `heavy`.
- `lemmas.db`, a SQLite file with one row for each language, lemma and part of
  speech: `language_lemma_counts(language, lemma, upos, count, last_seen)`. A
  file from before German has the table `lemma_counts`. The app copies its rows
  one time, as Croatian, and does not change the old table.
- `decks/`, the flashcard decks that the admin adds after the deploy.
- `flashcards.db`, a SQLite file with the imported cards and the flashcard
  progress of each user. The section "Flashcards" describes both.
- `audio/`, the courses of the audio lessons tab. The section "Audio lessons"
  describes them.

The two sets of models take 1.1 GB on disk:

| File                       | Size   |
| -------------------------- | ------ |
| `hr/lemma/standard.pt`     | 402 MB |
| `hr/lemma/nonstandard.pt`  | 403 MB |
| `hr/pos/standard.pt`       | 77 MB  |
| `hr/pos/nonstandard.pt`    | 81 MB  |
| `hr/pretrain/standard.pt`  | 151 MB |

One loaded pipeline uses about 2.5 GB of memory, mostly for the lemma
dictionary. The section "Light and heavy models" describes how the app keeps
one model in memory at a time.

## Accents

Croatian has a pitch accent: one syllable of a word has the stress, with a
rising or a falling tone, and vowels are short or long. Normal text does not
show this. The service adds it from a dictionary, as the HJP dictionary shows
it:

| Mark | Meaning                     |
| ---- | --------------------------- |
| `ȁ`  | Short falling accent        |
| `ȃ`  | Long falling accent         |
| `à`  | Short rising accent         |
| `á`  | Long rising accent          |
| `ā`  | Long vowel with no stress   |

The data comes from the Serbo-Croatian entries of the English Wiktionary,
through the [kaikki.org](https://kaikki.org/dictionary/Serbo-Croatian/) export.
The text of Wiktionary has the CC BY-SA 4.0 license, and `accents.db` has the
same license. HJP has no download, and its text is not free, so the service
cannot use it.

The detail card of a word has two links. The first one searches the
English-Croatian dictionary [dict.cc](https://enhr.dict.cc/) for the lemma, for
example `https://enhr.dict.cc/?s=zvati`. The second one opens the front page of
[HJP](https://hjp.znanje.hr/). HJP ignores a word in the address, so you enter
the lemma there.

The accent of a word can change with its form. `kuće` is `kȕćē` as the genitive
singular and `kȕće` as the nominative plural. The lookup uses the lemma, the
case and the number from classla to select the form. The `accent` key of a word
has one of these values:

| Value                                              | Meaning                                                     |
| -------------------------------------------------- | ----------------------------------------------------------- |
| `{"form": "kȕćē", "exact": true}`                  | Wiktionary has this form of the word with its accent        |
| `{"form": "grȃd / grȁd", "exact": true, "ambiguous": true}` | Several readings, and the grammar does not decide  |
| `{"form": "ráditi", "exact": false}`               | Only the dictionary form has an accent in the data          |
| `{"form": "je", "exact": true, "clitic": true}`    | A clitic, a short word with no accent of its own            |
| `null`                                             | No data, or punctuation, a symbol or a numeral              |

Wiktionary gives the accent of each case form for some nouns, for example
`kuća`. For many other nouns, for example `knjiga`, it gives only a few. For most verbs and adjectives it
gives the accent of the dictionary form only. In five test sentences, 14 words
got their exact form, 15 got the dictionary form, 5 were clitics, and 5 had no
data. The page shows a dictionary form in parentheses, because the accent can move: the dictionary form is
`ráditi`, but "I work" is `rȃdīm`.

The lookup does not know two things. It does not move the accent onto a
preposition (`ȕ grād`). It does not select between two words with the same
spelling, for example `grȃd` (city) and `grȁd` (hail).

`accents.db` has 36,551 accented dictionary forms and 242,415 accented word
forms, in 15 MB. To build it again from newer data:

```bash
curl -LO https://kaikki.org/dictionary/Serbo-Croatian/kaikki.org-dictionary-SerboCroatian.jsonl
uv run python -m tlhelper.build_glosses kaikki.org-dictionary-SerboCroatian.jsonl
```

kaikki.org marks that file as deprecated. The script also accepts the full raw
dump from <https://kaikki.org/dictionary/rawdata.html>, because it reads only
the lines with `"lang_code": "sh"`. You can query the file directly:

```bash
sqlite3 tlhelper/languages/croatian/accents.db "SELECT form, gcase, number FROM forms WHERE key = 'kuća|NOUN'"
```

## Grammar checks

classla tags a wrong word by its form, not by what the sentence needs. In
"Pijem kava." it says that `kava` is nominative. An error then shows as two tags
that do not fit together. `languages/croatian/grammar.py` has these checks:

| Check       | Example                   | Rule                                                        |
| ----------- | ------------------------- | ----------------------------------------------------------- |
| Spelling    | `lebdići čamac`           | The lexicon of classla (hrLex, 1.7 million forms) does not have the word |
| Repeat      | `pun je pun je`           | A word or a phrase of up to four words, directly after itself |
| Preposition | `Razgovaram s prijatelj.` | The words after a preposition must have the case it takes    |
| Agreement   | `Vidim lijepa kuću.`      | An adjective must have the case, gender, and number of its noun |
| Genitive    | `Čamac je pun kavu.`      | `pun`, `sit`, `željan`, `gladan`, `žedan`, `svjestan`, and `vrijedan` take a genitive noun |
| Object      | `Pijem kava.`             | A verb in the first or second person holds its subject, so a nominative noun is wrong |

The lexicon is inside the lemma model, so it costs no more memory. The spelling
check skips names, numbers, and foreign words. Many forms have more than one
reading, and the tagger picks one. `jegulja` is the nominative singular and also
the genitive plural. So before a case check flags a noun, it asks the lexicon
about the other readings of the form. If one reading has the correct case, the
noun passes.

A word that fails a check has a reason in its `problems` list:

```json
{"text": "kava", "problems": ["The subject is already in the verb 'Pijem', so this noun is not the subject. An object is usually accusative, but this form is nominative."]}
```

The page shows a red wavy line under that word, and the detail card shows the
reasons.

The checks only see tags, so they have limits:

- They miss an error that is a valid form in that place. "Živim u Zagreb." reads
  as `u` plus the accusative, which is correct grammar with a verb of motion.
- The object check only runs on a sentence with one finite verb, because tags do
  not show the clauses. It skips a third person verb ("Ana pije kava.").
- The object check skips `biti`, `postati`, `ostati`, `zvati`, `kao`, and
  `nego`, which take a nominative.
- "Čamac je pun kava." passes, because `kava` is also the genitive plural: full
  of coffees.
- The agreement check can flag a correct adjective that has its own object, if
  the adjective is not in the genitive list.
- The models learned from correct text, so they sometimes bend a tag to fit. In
  "Imam dva brat." classla says that `brat` is accusative.

## Translation

[DeepL](https://www.deepl.com/pro-api) supplies the English text through its API.

Since July 2026, the free "Developer" plan gives 1 million characters one time.
DeepL does not renew them. The older "API Free" plan, with 500,000
characters each month, is closed to new customers. After the characters are
used up, DeepL refuses the request, and the page shows the reason.

1. Create a DeepL API "Developer" account and copy the key from the account page.
2. Set the key as a secret: `fly secrets set DEEPL_API_KEY=...`

The app keeps each translation in the `translator_cache` table of `lemmas.db`,
with the name of the translator and the codes of the two languages. It sends a
text to DeepL one time only, because the page sends the same text again after
each pause in the typing. An older file has the tables `translation_cache`,
`translations` and `croatian_translations`. The app copies their rows one time
and does not change the old tables.

DeepL is the only machine translator now. The code of each translator is in
`tlhelper/translators/`, behind the `Translator` interface of `base.py`. The
variable `TRANSLATOR` selects one by its name. The docstring of
`tlhelper/translators/__init__.py` gives the steps to add a translator, with
notes for Amazon Translate and Google Cloud Translation.

[spaCy](https://spacy.io/) breaks down the English text with its
`en_core_web_sm` model. The model is a 12 MB Python package in the image, so it
needs no download and no space on the volume. It uses about 50 MB of memory
and stays loaded next to the classla pipeline. Its `xpos` values are Penn
Treebank tags, not MULTEXT-East tags.

### English to Croatian

The page has a selector for the language of the text. If you select English,
DeepL translates the text to Croatian. The page shows the English words first
and the breakdown of the Croatian translation under them. An explicit submit
counts the Croatian lemmas of the translation. German works the same way.

The Croatian grammar checks also run on the translation.
`languages/english/checks.py` checks the English text before the translation. It assumes that you are fluent in
English, so it only looks for a slip that can give a bad translation:

| Check     | Example                  | What it does                                          |
| --------- | ------------------------ | ----------------------------------------------------- |
| Spelling  | `I recieve the mesage.`  | The word list of [pyspellchecker](https://github.com/barrust/pyspellchecker) does not have the word. The reason has a suggestion |
| Repeat    | `My boat is is full.`    | A word or a phrase of up to 4 words directly after itself. "that that" and "had had" pass |
| Agreement | `i is not happy`         | The verb does not agree with its subject, from the parse of spaCy |

The agreement check knows the pronouns, "this", "that", "these", "those", and
common nouns. Two subjects with "and" are plural. It does not check a name, a
noun before "of" ("a lot of people are"), or a noun such as "police" or "team".
A singular subject with "were" passes, because "if he were" is correct.

The spelling check does not look at a name, a number, or the parts of a word
such as `can't` and `gonna`. A long word with no entry gets no suggestion,
because the search for one is slow.

### Links between the words

The page draws a curve from each Croatian word to the English word with the
same meaning. DeepL does not say which word became which, so `align.py` finds
the pairs. The `translation` key has two more lists for them:

```json
{"links": [[0, 0], [2, 2]], "guesses": [[1, 1]]}
```

Each pair is a Croatian word index and an English word index. The indexes count
over the words of all sentences in order, from 0.

- `links` come from the dictionary. The `glosses` table of `accents.db` has the
  English words of each Croatian lemma, from the same Wiktionary export as the
  accents. `kuća` links to the English word whose lemma is `house`. If a word
  matches in several places, the closest place in the sentence wins.
- `guesses` fill a gap. Wiktionary has no entry for `plutajući`. But `moj` links
  to "My", so the English word for `plutajući` is about one word after "My". A
  free English word with the same part of speech near that place is a pair. The
  page draws a guess as a dashed line.

A word with no counterpart gets no curve. That is correct for a word that only
exists for the grammar of one language: `se`, or the English "the", "do", and
the "to" of an infinitive. An English preposition only links to a Croatian
preposition, because a Croatian case often does its work (`vlakom`, by train).

Two words can want the same English word. `morati` is "must" and also "have
to", so in `morate imati` both words match "have". The matching then gives
"must" to `morate`, so that `imati` gets "have".

If both sides have the same number of sentences, a word only links inside its
own sentence. The page then puts each English sentence under its Croatian
sentence. The curves are behind the word chips. Select a word to make its curve
thick.

German has the same links. Its glosses are in
`tlhelper/languages/german/glosses.db`.

## Flashcards

The page has a second tab, "Flashcards". A card shows an English text with its
breakdown, and you enter the text in the study language. The page then shows
three rows. Your answer is on top, with its grammar problems. The English text
is in the middle. The correct answer is at the bottom. Curves link the words of
both answers to the English words. No DeepL call is necessary, because the deck
has both texts.

### Decks

The admin supplies the decks. A deck is two files with the same stem: an Anki
export (`.apkg`) and a `.toml` file that describes it. The app reads two
folders:

- `decks/` in the repository, which goes in the image as `/app/decks`.
- `/data/decks` on the volume. For the same stem, the volume wins.

To add a deck on the volume, copy both files there and restart the machine:

```bash
fly ssh sftp shell
put mydeck.apkg /data/decks/mydeck.apkg
put mydeck.toml /data/decks/mydeck.toml
```

The app imports the decks at the start. If the size and the time of both files
of a deck are the same as before, the app does not read that deck again. A
release that changes the import has a larger `IMPORT_VERSION` in `decks.py`.
The app then reads each deck again one time, and the progress stays.

To remove a deck, delete both files from both folders and restart the app. The
deck leaves the page at the next start. Its rows stay in the database for the
review log. If the files come back, the progress comes back with them.

| Key in the `.toml` | Default        | Meaning                                         |
| ------------------ | -------------- | ----------------------------------------------- |
| `name`             | required       | The name on the page                            |
| `language`         | required       | The study language: `"hr"` or `"de"`            |
| `english_field`    | required       | The name of the note field with the English     |
| `answer_field`     | required       | The name of the note field with the answer      |
| `notetype`         | all note types | Only read these Anki note types (one, or a list) |
| `reverse`          | `false`        | Also make a card that asks for the English      |
| `separators`       | `[" / ", ";"]` | They split a field into several accepted answers |
| `media_fields`     | `[]`           | More note fields with images or sound clips     |
| `new_per_day`      | `10`           | The most new cards for one user in one day      |
| `reviews_per_day`  | `100`          | The most cards that come back in one day        |
| `subdecks`         | `false`        | Make one deck for each Anki deck of the package that has cards |
| `to_english_notetypes` | `[]`       | A note of these note types only gets a card that asks for the English |
| `listen`           | `false`        | Also make a card that plays the clip of the answer field and asks for the English |
| `dictation`        | `false`        | Also make a card that plays the clip of the answer field and asks for the answer |

An Anki package can hold a tree of decks. Two examples are
`Sentences::Read Training::2` and `Sentences::Speak Training::2`. With `subdecks`, each Anki
deck that has cards becomes its own deck, with its own queue and its own
limits for a day. The page shows these decks as a tree under the `name` of the
package, and you select one of them. The page leaves out the parts that all the
Anki names start with. If a later export has other decks next to a subdeck, the
subdeck keeps its progress.

Some packages put each accepted answer on its own line of the card. For such a
package, set `separators = ["\n"]`. In all other packages, a line break of a
field is a space.

A shared package can have some notes with the two fields the other way round.
The import looks for common English words in the two fields of each note. If
only the answer field has such words, the import swaps the two fields.

To write the `.toml` of a package, use this script:

```bash
uv run python -m tlhelper.flashcards.make_toml decks/mydeck.apkg --language hr --name "My deck"
```

The script prints the note types and the fields of the package, and some of the
cards. It guesses the two fields and the note types from the text of the notes.
If a guess is wrong, give `--english-field`, `--answer-field` or `--notetype`.
If the `.toml` is there already, the script stops, and `--force` replaces it.
If the package has more than one Anki deck, the script also prints the tree.
`--subdecks`, `--to-english-notetype` and `--lines` set the keys for such a
package.

To look inside a package before and after you write its `.toml`, use this
script:

```bash
uv run python -m tlhelper.flashcards.inspect_deck notes decks/mydeck.apkg   # the note types, the filled fields, example notes
uv run python -m tlhelper.flashcards.inspect_deck cards decks/mydeck.apkg   # the cards of the import, with the .toml
```

`notes` takes `--notetype`, `--grep` and `--width`. `cards` takes
`--direction`, `--prompt-media` and `--grep`. Both take `--limit`, and
`--limit 0` prints all.

In Anki, the field names are under "Browse", then "Fields". The export type is
"Anki Deck Package (.apkg)". The app reads the new format of Anki (compressed
with zstd) and the format of the option "Support older Anki versions". Select
"Include media" in the export. The app removes the HTML of a field, and it does
not read the schedule of Anki.

A card shows the images and plays the sound clips of its two fields. The media
of the prompt come with the prompt. The media of the answer, and of each field
in `media_fields`, come after the answer. If the English field of a note is
only a picture, the picture is the prompt. Such a note gets no card that asks
for the English. The file types are jpg, png, gif, webp, mp3, ogg, wav and m4a.
The app does not copy the files. For each request of the page, it reads the
file from the package, so the package must stay in the folder.

With `listen` or `dictation`, each note with a sound clip in its answer field
gets one more card for each key. The clip is the whole prompt, and the page
shows no text before the answer. A `listen` card asks for the English. After
the answer, it shows the text of the clip, with its links to the answer. A
`dictation` card asks for the text in the study language, with the grades of
the study language. A note with no clip gets neither card. An Anki package
with clips needs no new export: add the keys to its `.toml`.

A note keeps its `guid` in each Anki export. The app uses it as the key of a
card, so a new export keeps the progress of all users. A note that is not in
the new export leaves the queue, and its answers stay in the log.

With no Anki at hand, make a deck from a text file with one
"English, tab, answer" pair on each line:

```bash
uv run python -m tlhelper.flashcards.make_deck decks/mydeck.tsv
```

To make a deck from the lessons of a course, with the AI service writing 10 to
20 cards for each lesson and a subdeck for each lesson, see `scripts/README.md`.

### Grades and the schedule

The app grades the answer by itself. Case, punctuation and extra spaces never
count.

| Answer                                                        | Rating |
| ------------------------------------------------------------- | ------ |
| The same as one accepted answer                               | Good   |
| Only the diacritics are missing (`kuca`, `strasse`, `Maedchen`) | Hard |
| One wrong letter (a slip of the finger)                       | Hard   |
| All other answers, and "I do not know"                        | Again  |

The language of the answer sets the details, in `info.grading` of its class
(`Grading` in `languages/base.py`). The first detail is the letters that people type in another way. `dj` for `đ`
is only Croatian, and `ss` for `ß` is only German. The second detail is how
many wrong letters are a slip. A script with no spaces can also make
punctuation count as nothing, and keep its combining marks. A script with
vowel marks that nobody types can make those marks count as nothing.

A translation can be right in a way that the deck does not know. For that, the
four buttons under the answer change the rating. The keys 1 to 4 do the same.
"Easy" is only available this way. After a change, the app calculates the
schedule again from the card as it was before the answer.

The schedule is FSRS, the default of Anki, from the
[fsrs](https://github.com/open-spaced-repetition/py-fsrs) package with its
default parameters. A new card comes back after 1 minute and after 10 minutes.
After that, the interval grows with each right answer. The queue of a deck has
this order:

1. A card in the learning steps that is due.
2. A card that is due for review, up to `reviews_per_day`.
3. A new card in the order of the deck, up to `new_per_day`.

The app does not show both directions of a note on the same day. A day starts
at 00:00 UTC.

### The progress of each user

`flashcards.db` on the volume has five tables. `deck` and `card` hold the
imported decks. `user_card` holds the FSRS state and the due time of one card
for one user. `review` is the log: one row for each answer, with the typed text,
both ratings and the time that the user needed. Anki has the same split, in
its tables `cards` and `revlog`. `user` holds the name of each login. The
same file has the table `explanation` (section "Explain with AI") and the
table `audio_progress` (section "Audio lessons").

The user is the `sub` claim of the Pocket ID login, which never changes. A
local run has no login, so all progress belongs to the user `local`.

The "Progress" tab shows the numbers of the user: the answers, the share that
was not "Again", and the days in a row. One bar chart shows the answers of each
of the last 90 days. A second bar chart shows the share that was not "Again" on
each of these days.

An admin can select another user in the "Progress" tab. An admin is a user
whose login has the custom claim `pocketid_user_group` with the value `admin`.
To set it, open the user in the admin pages of Pocket ID and add the custom
claim there. The claim goes into the session at the login, so log out
(`/auth/logout`) and log in again after a change. The list shows the `name`
claim of each user, saved at each login. A user with no login since this
feature shows as the `sub`. All other users see only the entry "My cards".

"Read it aloud" uses the speech synthesis of the browser. The quality depends
on the device, and some devices have no Croatian voice.

### Match the phrases

The "Match" tab shows two columns of five phrases from the decks of one
language: the study language in one column and the English in the other. You
select a phrase, then its translation, and a curve joins the two. The result
shows after the last pair, or with Check before that. The two cards of each
pair then have the same colour and number, a dashed curve marks a wrong pair,
and a phrase with no partner is not right. The first column changes with each
round.

A match is not a review. It does not change the schedule of a card.

The phrases of a round come from each deck of the language. A deck gives its
phrases up to the last one that you saw as a card, and the next 10
(`MATCH_EXTRA` in `store.py`). A deck that you did not start gives its first 10. A
note is a phrase if its text in the study language has two words or more, and
it has one accepted answer and no `/`. So a single word and a note with
alternatives such as "Elle a/egli a" are never in a round. No two pairs of a
round have a text in common.

The switch "Words" gives rounds of single words in place of phrases, with the
same rule for each deck. The light model of the study language tags each word
of a round, and a function word is not in the round: a preposition, a pronoun,
a determiner, a conjunction or a particle (`FUNCTION_UPOS` in
`flashcards/routes.py`), such as "na" in Croatian and "e" in Italian. This
has two limits:

- A model tags a word with no sentence less well. So a function word can be
  in a round, and a content word can be absent.
- The first round of words of a language waits for the light model. If a
  heavy model is in memory, the load of the light model drops it (see "Light
  and heavy models").

### Flashcard API

| Route | Purpose |
| ----- | ------- |
| `GET /api/v1/decks` | The decks, each with the card counts of the user. A subdeck has a `path`: the name of its package, then the parts of its Anki name |
| `GET /api/v1/decks/{id}/next?heavy=false` | The next card with the breakdown of its prompt, or `{"done": true, "next_due": ...}`. The accepted answers are not in it. `direction` is `to_study`, `to_english`, `listen` or `dictation`. A `listen` card has an empty `prompt` |
| `POST /api/v1/cards/{id}/answer` | The body is `{"typed": "...", "heavy": false, "elapsed_ms": 4000}`. Grades the answer and schedules the card. Returns `rating`, `diff`, `answers`, `next_due`, `review_id`, the `prompt` with its breakdown `prompt_sentences`, and the breakdowns `typed` and `correct` with their links |
| `POST /api/v1/reviews/{id}/rating` | The body is `{"rating": 1}` to `{"rating": 4}`. Changes the rating of the last answer to a card |
| `GET /api/v1/flashcards/stats?deck=1&of=sub` | The numbers of the user, for one deck or for all. `of` is the `sub` of another user. If the user is not an admin, `of` gives 403 |
| `GET /api/v1/flashcards/users` | The users whose numbers the user can see, as `{"me": ..., "admin": false, "users": [{"id": ..., "name": ...}]}`. The first entry is the user |
| `GET /api/v1/flashcards/match?language=hr&kind=phrases` | The pairs of one round of the Match tab, in a random order, as `{"pairs": [{"study": ..., "english": ...}]}`. `kind` is `phrases` (the default) or `words`. Empty if the decks of the language have no card of this kind |
| `GET /api/v1/decks/{id}/media/{name}` | An image or a sound clip of a card of the deck. `next` and `answer` give these addresses in `media`, as `{"kind": "image", "url": ...}` |

Not done yet: a hint, "skip", "suspend this card", and the automatic suspend of
a card that fails often. A `TODO` in `store.py` describes where they go.

## Explain with AI

A translation does not say how people use a sentence, or why an answer to a
flashcard is wrong. If the server has a key for an AI service, the page shows
a row of questions for that. The breakdown tab has the questions about a
sentence. A flashcard has them after the answer, together with the questions
about the answer.

| Question | About | What the AI does |
| -------- | ----- | ---------------- |
| What does this mean? | a sentence | Gives the rough meaning of the sentence and its usual use |
| Explain the grammar | a sentence | Says why the important words have their form |
| Is this colloquial? | a sentence | Gives the register of the sentence: formal, neutral, colloquial, or an idiom |
| Why is my answer wrong? | an answer | Gives the rule behind the correct answer |
| Is my answer also correct? | an answer | Starts with Yes or No. You can then change the rating |
| What is the difference? | an answer | Compares the words of the two answers |

The user can add a short text to the question, for example "why this verb?".

The server writes the prompt. A question is a template in
`tlhelper/explain/questions.py` with names such as `{flashcard_input}`,
`{user_input}`, `{correct_answer}`, and `{user_context}`. For a flashcard, the
server reads the values from the review and its card. The page sends only the
id of the question and the text of the user. Nobody can thus use the route as
a free door to the AI service. A review exists only after an answer, so the
route cannot show the answer of a card early.

The prompt also has the notes of the tagger, which help a small model. For each
word, the notes give the lemma, the part of speech, and each feature with its
name. They also give the relation to another word, for example
`kavu (kava: NOUN Case=Acc Gender=Fem Number=Sing; object of Pijem)`. The
system text tells the model that a tagger can be wrong.

The notes come from the model of the language that is in memory, light or
heavy. The server holds only one model of a study language, so a question never
asks for another one. If no model of the language is in memory, the light model
loads. classla has no parser, so the notes of a heavy Croatian model have no
relations.

The text goes to the AI service, so the page makes a request only after a
click. The page shows the answer as plain text, with the name of the model and
a note that it can be wrong.

### Set up the AI service

The backend is the OpenAI SDK, which can call each service that has the chat
completions API of OpenAI. A Claude or a Gemini subscription gives no API
access. The key must be an API key with credit.

Each variable has the prefix `TLHELPER_AI_`. The app gives the key and the
address to the SDK, and does not use the `OPENAI_API_KEY` of another tool.

1. Set the key as a secret: `fly secrets set TLHELPER_AI_API_KEY=...`
2. Set `TLHELPER_AI_MODEL` to a model of the service. A small model is enough.
3. If the service is not OpenAI, set `TLHELPER_AI_API_BASE`.

| Service | `TLHELPER_AI_API_BASE` |
| ------- | ------------- |
| OpenAI | empty |
| Anthropic | `https://api.anthropic.com/v1/` |
| Gemini | `https://generativelanguage.googleapis.com/v1beta/openai/` |
| OpenRouter | `https://openrouter.ai/api/v1` |
| Ollama | `http://localhost:11434/v1`, and the key can be any text |
| llama.cpp | `http://localhost:8080/v1`, and the key can be any text |

`docker-compose.yml` at the repository root has a `llamacpp` service on port
9931, and the `web` service there uses it. The local run therefore needs no key and sends no text to a third
party.

The second backend is Claude Code: `TLHELPER_AI_BACKEND=claude` runs one
`claude -p` process for each request, with no tools and no session file. The
login of the CLI is the credential, so it needs no key. It is for a local run
and for `scripts/` (the image has no CLI). `TLHELPER_AI_MODEL` then goes to
`claude --model`, as an alias such as `sonnet` or a full model name.

Three things limit the cost. `TLHELPER_AI_MAX_TOKENS` limits one answer.
`TLHELPER_AI_PER_DAY`
limits the requests of one user in a day. The table `explanation` in
`flashcards.db` keeps each answer, so the same question about the same text
makes no second request.

### Explain API

| Route | Purpose |
| ----- | ------- |
| `GET /api/v1/explain/questions` | The questions, and `available`. With no key on the server, `available` is false |
| `POST /api/v1/explain` | The body is `{"text": "...", "language": "hr", "question": "meaning", "user_context": ""}`. Only a question about a sentence |
| `POST /api/v1/reviews/{id}/explain` | The body is `{"question": "why_wrong", "user_context": ""}`. Each question, about a review of the user |

Both `POST` routes return `{"text": ..., "model": ..., "cached": false}`. The
errors are 503 for no key, 502 for a failure of the AI service, and 429 for
the limit of a day.

## Listen

A learner wants to hear a sentence, and the voices of a browser are of mixed
quality (see "Read it aloud" above). If the server has the address of a voice
service, the breakdown tab shows a row "Listen:" under the breakdown, with
one button for each side: the text in the study language, and its English
translation when there is one. A click sends that text to the service, and
the page plays the mp3 in an audio element. The row names the voice model.

The voice service is [`tts/`](../tts/) in this repo: a small
server around omnivoice.cpp, the ggml port of OmniVoice, a text-to-speech
model for 600 languages that runs on the CPU. `docker-compose.yml` runs it as the `voice` service next to the
page. The Fly app has no voice service by default, so the page there has no
such row, as it has no AI buttons without a key. A paid service, ElevenLabs
or Amazon Polly, gives it one: see "Set up ElevenLabs" and "Set up Amazon
Polly".

The text goes to the voice service, so the page makes a request only after a
click. The server keeps no sound. The mp3 is a `GET` with the text and the
language in the address, and the answer has `Cache-Control: private,
max-age=86400`, so the browser keeps it for a day: a click on the same text
plays the kept mp3, and no request goes out. A `POST` could not do that,
because browsers do not keep the answer of a `POST`. The `omnivoice` service
keeps its last mp3s too, so another browser that asks for the same text gets
it without a new generation.

### Set up the voice service

The backend talks to each service with the speech API of OpenAI:
`GET /v1/models` and `POST /v1/audio/speech`. A model entry of the list with
a `languages` field limits the buttons to those languages; the `omnivoice`
service sends one. An entry with no such field (OpenAI itself) is taken to
read every language of the page.

1. Set `TLHELPER_VOICE_URL` to the address of the service, with no path.
   The compose file sets `http://voice:8002`, the name of the `voice`
   service.
2. `TLHELPER_VOICE_MODEL` names the model. Default: the first one in the
   list of the service.
3. `TLHELPER_VOICE_API_KEY` goes in the `Authorization` header, for a paid
   service. The `omnivoice` service wants none.
4. `TLHELPER_VOICE_TIMEOUT` (default 180) is the most seconds for one
   request. A CPU reads a long text slowly.

### Set up ElevenLabs

ElevenLabs is a paid service with its own API. The text of the user goes to
ElevenLabs, and each click on a new text costs characters of the account.
The app has no limit on the clicks of one user.

1. Set `TLHELPER_VOICE_BACKEND` to `elevenlabs`.
2. Set the key as a secret: `fly secrets set TLHELPER_VOICE_API_KEY=...`
3. Set `TLHELPER_VOICE_ID` to the id of a voice of the account. With no key
   or no id, the page has no buttons.
4. `TLHELPER_VOICE_MODEL` names the model. Default: `eleven_multilingual_v2`.
   For another model, such as `eleven_flash_v2_5`, the request also carries
   the language code.

`TLHELPER_VOICE_URL` has no effect with this backend.

### Set up Amazon Polly

Amazon Polly is a paid service of AWS. The text of the user goes to AWS, and
each click on a new text costs characters of the account. Polly has no
Croatian voice, so the page has "Listen" buttons only for German, French,
Italian and English. The voices are Vicki, Lea, Bianca and Joanna.

1. Set `TLHELPER_VOICE_BACKEND` to `polly`.
2. Set `AWS_REGION` to a region that has the engine, such as `eu-central-1`.
3. Give the app its AWS credentials. See "Limit a leaked voice credential"
   for the role and the policy. With no region or no credentials, the page
   has no buttons.
4. `TLHELPER_VOICE_MODEL` names the engine: `standard`, `neural` (the
   default), `long-form` or `generative`. The four voices have the `neural`
   and the `generative` engine.

`TLHELPER_VOICE_URL` and `TLHELPER_VOICE_API_KEY` have no effect with this
backend. The app uses `botocore`, the part of the AWS SDK that finds the
credentials and signs the request.

### Limit a leaked voice credential

A credential of a paid voice service is in the environment of the app. Give
it only the permission to read a text aloud, so that a person who finds it
can do nothing else.

For AWS, make a principal for this app only, with no console login, and
attach only this policy. Use the region of `AWS_REGION`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "polly:SynthesizeSpeech",
      "Resource": "*",
      "Condition": {
        "StringEquals": { "aws:RequestedRegion": "eu-central-1" }
      }
    }
  ]
}
```

Polly has no condition key for the engine or the voice, and IAM has no limit
on the cost. So a leaked credential can still call the `generative` engine,
which costs the most. Make an AWS Budgets alert for Polly, to learn of this
early.

On Fly, use a role, not an access key. A role gives credentials that stop
after a short time, so the app holds no long-lived key:

1. In IAM, add an OpenID Connect provider with the URL
   `https://oidc.fly.io/<org-slug>` and the audience `sts.amazonaws.com`.
2. Make a role with the policy above. Its trust policy lets only the
   Machines of this app take the role:

   ```json
   {
     "Version": "2012-10-17",
     "Statement": [
       {
         "Effect": "Allow",
         "Principal": {
           "Federated": "arn:aws:iam::<account>:oidc-provider/oidc.fly.io/<org-slug>"
         },
         "Action": "sts:AssumeRoleWithWebIdentity",
         "Condition": {
           "StringEquals": {
             "oidc.fly.io/<org-slug>:aud": "sts.amazonaws.com"
           },
           "StringLike": {
             "oidc.fly.io/<org-slug>:sub": "<org-slug>:<app>:*"
           }
         }
       }
     ]
   }
   ```

3. Set `AWS_ROLE_ARN` to the ARN of the role, under `[env]` in `fly.toml`.
   Fly then gives each Machine a token, and `botocore` exchanges it for the
   credentials.

Where no role is possible (podman, a local run), make an IAM user with the
policy above and one access key:

- Give the key as `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`. With
  podman, put both in a credentials file, make the file a podman secret, and
  set `AWS_SHARED_CREDENTIALS_FILE` to its path under `/run/secrets/`.
- If the server has a fixed address, add the condition
  `"IpAddress": { "aws:SourceIp": "<address>/32" }` to the policy. The key
  then works only from that server.
- Replace the key at regular intervals, and delete the old one.

For ElevenLabs, make an API key for this app only, with these restrictions:

- Only the permission for text to speech (`text_to_speech` in the API).
- A credit quota (`character_limit` in the API): the most characters for
  each month. Requests fail after that number.
- An IP allowlist, if the server has a fixed address.

### Speech API

| Route | Purpose |
| ----- | ------- |
| `GET /api/v1/speech` | `{"available": true, "model": "Serveurperso/OmniVoice-GGUF", "languages": ["hr", "en"]}`. With no service on the server, `available` is false |
| `GET /api/v1/speech/audio?text=Dobar%20dan.&language=hr` | `language` is a study language or `en`. Returns the mp3 as `audio/mpeg`, with the model in the `X-Voice-Model` header, and `Cache-Control: private, max-age=86400` |

The errors are 503 for no service, 422 with the code `voice-language` for a
language that the service does not read, and 502 for a failure of the
service.

## Audio lessons

The tab "Audio lessons" plays spoken courses. A course is a list of lessons.
In each lesson, two actors have a short dialogue, and a narrator then asks
for its phrases, with a pause to say each one aloud. The tab shows the
courses and their lessons. A click on a lesson shows a player for its mp3 and
the script under it. The tab only plays the lessons.
`scripts/audio_lessons.py` writes the scripts and the mp3s
(`scripts/README.md`, "audio_lessons.py").

The courses are the folders of `DATA_ROOT/audio/`, one folder for each
course, in the layout of `scripts/README.md`, "The course folder". The app
reads `course.toml`, the scripts `NN.txt` and the mp3s `NN.mp3`. It does not
need the clip folders `NN/`. A course with no `course.toml` is not listed.
A course or a lesson that does not parse is not listed, and the log has the
error.

A lesson with no mp3 has no player. If the script is newer than the mp3, the
tab says that the sound can differ from the text. Run the script with
`--voice` again to make the mp3 new.

For a local run, `DATA_ROOT` is `.data/` at the repository root, so a course
in `../.data/audio/it-course` shows with no copy. To add a course to Fly,
pack it without the clip folders, copy the file to the volume, and unpack it
there:

```bash
tar -czf it-course.tgz --exclude='it-course/[0-9][0-9]' -C ../.data/audio it-course
fly ssh sftp shell
put it-course.tgz /data/it-course.tgz
fly ssh console -C "sh -c 'mkdir -p /data/audio && tar -xzf /data/it-course.tgz -C /data/audio && rm /data/it-course.tgz'"
```

The app reads the folder on each request, so a new or changed course needs
no restart.

### Audio lessons API

| Route | Purpose |
| ----- | ------- |
| `GET /api/v1/audio-lessons` | The courses, with the number, the title and the audio state of each lesson: `ready`, `stale` (the script is newer than the mp3) or `none`. Each lesson also has the progress of the user: `position`, `duration` and `finished` |
| `GET /api/v1/audio-lessons/{course}/{lesson}` | The parsed script: the title, the summary, the grammar step and the lines. A pause is a line with the speaker `pause` |
| `GET /api/v1/audio-lessons/{course}/{lesson}.mp3` | The mp3 as `audio/mpeg`. It answers a `Range` request, so the player can jump |
| `PUT /api/v1/audio-lessons/{course}/{lesson}/progress` | Saves `{"position": 30.5, "duration": 120.0}` for the user, and returns `position`, `duration` and `finished` |

`{course}` is the name of the folder, and `{lesson}` is the number of the
lesson. A course name that leads out of `DATA_ROOT/audio/`, such as `..`,
gets 404. The routes need the login, as the other routes.

### The progress in a lesson

The server keeps how far each user is through each lesson, so the progress
follows the user to another device. The table
`audio_progress(user_id, course, lesson, position, duration, finished_at)`
in `flashcards.db` holds one row for each user and lesson. The user is the
user of the flashcards: the `sub` of the login, or `local` for a local run.
`course` is the name of the folder.

The times are in seconds. `duration` is the length of the mp3, as the player
of the user sees it. A lesson is finished the first time that the position is
5 seconds or less from the end (`FINISHED_WITHIN` in `flashcards/store.py`).
It stays finished when the user listens again from the start. A position
after the end counts as the end. A lesson that the user never played has the
position 0, the duration 0, and is not finished.

`PUT .../progress` gets 404 for a course or a lesson that does not exist, and
422 for a negative position or a duration that is not more than 0.

## Languages

The page has a list of study languages. English is always the other side, so
each language only needs glosses to English.

| Language | Light model             | Heavy models                              | Tag set       | Extras                       |
| -------- | ----------------------- | ----------------------------------------- | ------------- | ---------------------------- |
| Croatian | spaCy `hr_core_news_md` | classla, standard and nonstandard         | MULTEXT-East  | Pitch accents, `accents.db`  |
| German   | spaCy `de_core_news_md` | spaCy `de_dep_news_trf`                   | STTS          | `glosses.db`                 |
| French   | spaCy `fr_core_news_md` | None                                      | None          | `glosses.db`                 |
| Italian  | spaCy `it_core_news_md` | Stanza, the combined UD treebanks         | ISDT          | `glosses.db`                 |
| English  | spaCy `en_core_web_sm`  | None                                      | Penn Treebank | Only as the other side       |

classla only has models for South Slavic languages, so German, French and
Italian use spaCy for the light models. spaCy has no Italian transformer
model, so the heavy Italian model is Stanza, the project that classla forks.

### Light and heavy models

The app starts with the light models, so it answers a few seconds after a
boot. A request with `heavy` (the "Large models" checkbox on the page) loads
the heavy models of that language, and waits for that load.

The breakdown tab and the flashcard tab share one "Large models" checkbox
value, which the browser keeps in localStorage. If the user did not make a
choice, the page ticks the box only when `TLHELPER_ALWAYS_LARGE` is `1`. The
compose file sets it. The `large_by_default` key of `GET /api/v1/languages`
gives the value to the page.

| Model                 | In the image | On the volume | Memory  | Load   |
| --------------------- | ------------ | ------------- | ------- | ------ |
| Croatian light        | 64 MB        | None          | 80 MB   | 0.3 s  |
| Croatian heavy        | None         | 630 MB        | 2.2 GB  | 9 s    |
| Croatian nonstandard  | None         | 484 MB more   | 2.2 GB  | 9 s    |
| German light          | 42 MB        | None          | 350 MB  | 1.5 s  |
| German heavy          | 391 MB       | None          | 550 MB  | 1.5 s  |
| French light          | 44 MB        | None          | 400 MB  | 2.7 s  |
| Italian light         | 52 MB        | None          | 250 MB  | 0.7 s  |
| Italian heavy         | None         | 326 MB        | 600 MB  | 2.7 s  |
| English               | 12 MB        | None          | 70 MB   | 0.5 s  |

The memory and the load times are from a laptop, and the Fly machine has
slower CPUs. The whole process uses about 410 MB with Croatian light and
English, and about 2.6 GB with Croatian heavy. The load of German heavy needs
about 1.6 GB more than the table says for a moment.

`StudySlot` in `languages/base.py` holds the one model of a study language that
is in memory. A request for another model (another language, or the other
weight) drops the loaded one first and then loads the new one. The English
model is not in the slot and always stays loaded. After a drop, the app calls
`malloc_trim`, so glibc gives the freed memory back to the system.

The light Croatian model comes from the same corpus as the classla models
(hr500k), so its tags are the same. It is less exact. spaCy reports about 92
correct lemmas and cases of 100 for it. It reads the case of a wrong word from
the context more than classla does. So it misses "Pijem kava" and "Vidim
lijepa kuću", and the heavy models flag both. It has no spelling check, because
that check uses the lexicon inside the classla lemma model. For a noun form
with several readings, it asks the noun forms of `accents.db` in place of that
lexicon. A noun that has no forms there passes.

The heavy German model is a BERT model. spaCy reports 97 correct cases and
genders of 100 for it, and 92 for the light one. Both have the same tags and
parse labels, so the checks are the same. It needs torch, which classla
already brings.

`languages/german/checks.py` has these checks:

| Check       | Example              | What it does                                              |
| ----------- | -------------------- | --------------------------------------------------------- |
| Spelling    | `Ich habe Hungr.`    | The German word list of pyspellchecker does not have the word. A compound of known words passes (`Luftkissenfahrzeug`) |
| Repeat      | `Ich habe habe Zeit.` | The same check as for the other languages. "die die" and "der der" pass, because a relative pronoun can stand before an article |
| Agreement   | `mit der Hund`       | An article or an adjective does not have the gender or the number of its noun |
| Ending      | `ein kleine Hund`    | The adjective ending does not fit the article type, the case, the gender and the number |
| Preposition | `mit den Hund`       | The article, the adjective or the pronoun does not have a case that the preposition takes |

spaCy reads the case of a word from its context, and a German noun mostly has
the same form in each case. So the case checks only trust an article, an
adjective and a pronoun. They miss an error that is a valid form in that place:
"Ich wohne in die Stadt" reads as `in` with the accusative.

To build `glosses.db` again from newer data (the download is 1 GB):

```bash
curl -LO https://kaikki.org/dictionary/German/kaikki.org-dictionary-German.jsonl
uv run python -m tlhelper.build_glosses --language de kaikki.org-dictionary-German.jsonl
```

French has only a light model. It has no tag set of its own: its tag is the
UPOS, so the page shows no tag row. Its parse labels are Universal
Dependencies.

`languages/french/checks.py` has these checks:

| Check     | Example                | What it does                                              |
| --------- | ---------------------- | --------------------------------------------------------- |
| Spelling  | `La maizon est belle.` | The French word list of pyspellchecker does not have the word. A word with an apostrophe or a hyphen (`l'`, `peut-être`) is not checked |
| Repeat    | `Je je mange.`         | The same check as for the other languages. "nous nous" and "vous vous" pass, because a subject can stand before its reflexive pronoun |
| Agreement | `une petit chat`       | An article (`det`) or an adjective (`amod`), before or after the noun, does not have the gender or the number of the noun |

spaCy reads the gender of a noun from its article. So "le maison" passes: the
model reads `maison` as masculine. The check finds the error when another word
shows the gender ("la grand maison", "une petit chat"). An adjective after
`être` ("la maison est grand") is not checked.

The French glosses come from Wiktionary in the same way:

```bash
curl -LO https://kaikki.org/dictionary/French/kaikki.org-dictionary-French.jsonl
uv run python -m tlhelper.build_glosses --language fr kaikki.org-dictionary-French.jsonl
```

The gloss keys have no grave or acute accent (`glosses.py`), so `à` and `a` are
one key. The part of speech in the key keeps most of those words apart
(`a|ADP` for `à`, `avoir|AUX` for `a`).

The tags of both Italian models are the ISDT set of the Italian Stanford
Dependency Treebank (`S` noun, `A` adjective, `RD` definite article, `E`
preposition, `PC` clitic pronoun), and their parse labels are Universal
Dependencies. An elision (`l'`, `un'`, `c'`) is a word of its own.

The light model keeps a preposition with an article (`sul`, `della`) as one
word with the tag `E_RD` and a lemma of two words (`su il`, `di il`). It reads
a capitalized verb at the start of a sentence badly: "Sto mangiando" makes
`Sto` a name, and "Io sto mangiando" does not.

The heavy model is Stanza, with the models of the combined Italian UD
treebanks. It splits `sul` into the words `su` and `il`, and both words have
the characters of `sul`. Stanza reads the gender and the number of a noun from
the noun itself, not from its article.

`languages/italian/checks.py` has these checks:

| Check     | Example                  | What it does                                              |
| --------- | ------------------------ | --------------------------------------------------------- |
| Spelling  | `Vedo la maccina.`       | The Italian word list of pyspellchecker does not have the word. A word with an apostrophe (`l'`, `un'`) is not checked. The list has 120,000 words and misses some loan words (`hovercraft`, `weekend`) |
| Repeat    | `Io io mangio.`          | The same check as for the other languages                 |
| Agreement | `una piccolo gatto`      | An article (`det`) or an adjective (`amod`), before or after the noun, does not have the gender or the number of the noun |

As in French, the light model reads the gender of a noun from its article, so
"il casa" passes, and "il gatti" passes because the model then drops the
number of the noun. The check finds the error when another word shows the
gender or the number ("la piccolo casa", "una macchina rosse"). The heavy model
flags "il casa", "il gatti", and the article inside "della ragazzo". With
either model, an adjective after `essere` ("la casa è grande") is not checked.

The Italian glosses come from Wiktionary in the same way:

```bash
curl -LO https://kaikki.org/dictionary/Italian/kaikki.org-dictionary-Italian.jsonl
uv run python -m tlhelper.build_glosses --language it kaikki.org-dictionary-Italian.jsonl
```

The file is 15 MB, twice the French one, because Italian Wiktionary has an
entry for each verb form. Wiktionary glosses the articles with "the" and "a",
which the build drops as stopwords, so the Italian class has them as
`extra_glosses`, with the two-word lemmas of the prepositions with an article.

### Add a language

The machine translator must support the language, and a tagger must exist that
gives Universal POS tags, lemmas and features. If DeepL has another code for the
language than its ISO 639-1 code in capital letters, add the code to
`tlhelper/translators/deepl.py`.

1. Make a folder `tlhelper/languages/<name>/` with a class that implements
   `Language` from `languages/base.py`: `info`, `extra_glosses`, `warm_up`,
   `status`, `analyze` and `glosses`. For a spaCy model, `SpacyTagger` in
   `spacy_words.py` does the tagging, and the German class is a short example.
   Give each tagger a `slot_key` of the language code and the model type, so
   its model goes in the slot. The first of `info.variants` must be `"light"`,
   a model that loads in a second or two. A `"heavy"` one is optional. If
   people type some letters of the language in another way, set
   `info.grading` for the flashcard answers.
2. Put the grammar checks in the same folder. `base.py` has the repeat check
   and the spelling check for a language that pyspellchecker has.
3. Add the class to `LANGUAGES` in `languages/__init__.py`. The page reads its
   list from the API, so it needs no change.
4. Add the language to `LANGUAGES` in `build_glosses.py`, and build its gloss
   file in the folder of the language. The image gets the file with the code.
5. For a spaCy model, pin its wheel in `pyproject.toml`.

These steps are enough for a language with the Latin script and with spaces
between its words. [LANGUAGES.md](LANGUAGES.md) lists the extra work for
another script, with sections for Japanese, Thai, Arabic, and Hebrew. For a
script that goes from right to left, set `direction="rtl"` in `info`.

### The language of the page

The page has its text in English, Croatian, German, French and Italian. The
study language and the language of the page are separate: a person who reads
German can study Croatian. The page uses the first language of the browser that it has, and
English for another one. The list "Language of the page" changes it. The
choice stays in `localStorage` and in the address (`?locale=hr`).

The text of each language is one Fluent file, `ui.ftl`, in the folder of the
language. [Fluent](https://projectfluent.org/) is a format for messages that
lets a translator select a text by a number or by a grammar value.

| File                                 | Use                                   |
| ------------------------------------ | ------------------------------------- |
| `tlhelper/languages/english/ui.ftl`  | The complete catalog, with the notes on each message |
| `tlhelper/languages/croatian/ui.ftl` | The Croatian text                     |
| `tlhelper/languages/german/ui.ftl`   | The German text                       |
| `tlhelper/languages/french/ui.ftl`   | The French text                       |
| `tlhelper/languages/italian/ui.ftl`  | The Italian text                      |
| `tlhelper/locales.py`                | Finds the files and serves them       |
| `tlhelper/messages.py`               | `Problem` and the errors with a code  |
| `app/lib/i18n/i18n.dart`             | Loads the catalogs, and has `t()`     |

`GET /api/v1/locales` lists the languages, and
`GET /api/v1/locales/{code}/ui.ftl` gives one file. The page gets the English
file and the file of the user. A message that a file does not have shows in
English. A machine wrote the first Croatian, German, French and Italian files,
so a person who speaks the language must read them.

Python does not format the text of the page. A grammar check gives the English
sentence as before, and also the id and the parameters of a message:

```json
{"problems": ["The preposition 'u' takes the locative here, but this form is accusative."],
 "problem_messages": [{"key": "problem-preposition-case",
                       "params": {"word": "u", "want": "Loc", "got": "Acc"}}]}
```

An error with a message has `code` and `params` next to `detail`, and the
message is `error-{code}`. A failed translation has `error_code` and
`error_params` next to `error`. `/api/v1/status` has `loading_model` next to
`loading`. Another client of the API can ignore these keys.

The answers of the AI are in the language of the page. The page sends `locale`
with a question, and the prompt then says "The learner knows German. Answer in
German". The instructions of the prompt stay in English, because a small model
follows English instructions best. The cache has one answer for each language.
If the study language is also the language of the page, the app still works,
but the AI then explains German in German.

The page formats the messages with the Dart package `fluent`, which is part of
the build. It formats only the value of a message, so the catalogs do not use
attributes (`tests/test_locales.py`). "The text of the app" has the details.

To add a language of the page:

1. Set `ui_locale` (a BCP 47 tag) and `native_name` in the `info` of the
   language. For a language that is not a study language, the class still
   needs a folder in `tlhelper/languages/`, and `locales.catalogs()` must
   list it.
2. Copy `english/ui.ftl` to the folder of the language and translate the text
   after each `=`. Keep each `{ $name }` as it is. Use the plural forms of the
   language in each selector, for example `[one]`, `[few]` and `*[other]` for
   Croatian.
3. Add the message `language-name-<code>` to each catalog.
4. Run `uv run pytest tests/test_locales.py`. It makes sure that each file
   parses and that a translation uses only the variables of the English
   message. It gives a warning for each message with no translation.

### Install on Android

Chrome on Android can install the page as an app, with its own icon on the
home screen. Open the page, open the Chrome menu, and select "Add to home
screen" or "Install app". The installed app opens `/` with no address bar.

The page links `/static/manifest.json`, a web app manifest (a JSON file that
gives the name, the start address and the icon of the app). The source of the
manifest and the icons is `app/web/`, and the Flutter build copies them. The
icon is `app/web/icon.svg`: a circle in the blue, white and red of the
Croatian flag. `app/web/icon-maskable.svg` is the same design on the full
square, with no circle. Android cuts it to the icon shape of the phone, so the
icon fills that shape and has no white border.

The PNG files are the same icons at fixed sizes, because Android makes the
installed app from a PNG icon of 192 or 512 pixels. If you change an SVG file,
render the PNG files again at the same sizes, for example:

```bash
rsvg-convert -w 512 -h 512 app/web/icon.svg -o app/web/icon-512.png
```

Chrome fetches the manifest and the icons with no cookie. On the fly.dev host,
`OPEN_PATHS` in `tlhelper/auth.py` lists these files, so they need no login.
A new icon file must also go in that list. Otherwise Chrome gets the redirect
to the login page, and says that the app cannot be installed.

Chrome installs the page only from an HTTPS address or from `localhost`. A
local run on a LAN address over HTTP gets only a bookmark on the home screen.

## If the model download is slow

classla downloads every model from one host, `www.clarin.si`. The
`resources_2.2.json` file in
[clarinsi/classla-resources](https://github.com/clarinsi/classla-resources)
lists no other URL, and Hugging Face has no copy. The speed of that host
changes a lot. On 2026-09-18 it sent about 5 kB/s. On 2026-09-19 it sent
44 MB/s, and the full download took 30 seconds.

If the host is slow on the day of the first deploy, use one of these:

- Copy a local download to the volume. Run the app locally one time, then send
  each file in `.data/classla_resources/hr/` to the same path under
  `/data/classla_resources/hr/` with `fly ssh sftp shell`. classla compares
  each file with the MD5 hash from `resources.json`, and it keeps a file that
  matches.
- Set `MODEL_URL` to a mirror that you control. The mirror must serve the same
  paths as clarin.si, for example `<MODEL_URL>/11356/1829/baseline_lemma_lemmatizer.zip`.
  The `link` values in `resources_2.2.json` list the paths. classla asks for
  the path with `.zip` added first, then for the plain path.

## 1. Create the app and the volume

From the repository root, because the image builds from the uv workspace
there:

`web/example.fly.toml` is an example. Copy it to `web/fly.toml`, which git
ignores. Then change `app` and the OIDC values in the copy to your own:

```bash
cp web/example.fly.toml web/fly.toml           # first time only
fly apps create my-deployment-example          # first time only; use your own name, and put it in fly.toml
fly volumes create model_data -r ord -s 2 --config web/fly.toml   # first time only; the models take 1.5 GB
```

## 2. Deploy

Run these from the repository root too. A plain `fly deploy` in `web/` uses
`web/` as the build context, and the build fails with
`"/web/app": not found` or `"/uv.lock": not found`.

```bash
fly deploy . --config web/fly.toml --dockerfile web/Dockerfile --ha=false   # --ha=false: one machine, not Fly's default of two
fly logs --config web/fly.toml                     # shows "Application startup complete."
curl https://my-deployment-example.fly.dev/healthz   # -> ok
```

The app opens its port first and loads the light models in a background
thread. A classify request that arrives early waits until they are ready.

The first request with `heavy` for Croatian downloads the classla models from
clarin.si to the volume. If that takes more than a few minutes, read "If the
model download is slow" above. The first request with `heavy` for Italian
downloads the Stanza models from Hugging Face. Later requests only load the
models from the volume.

## 3. Turn on the login

On a hostname that ends in `.fly.dev`, every route except `/healthz` needs a
login through [Pocket ID](https://pocket-id.org/), the OIDC provider at
`https://my-pocket-id-example.fly.dev` (`OIDC_ISSUER` in `fly.toml`). A local
run has no login. `auth.py` uses Authlib and the authorization code flow
with PKCE. The client is a public client, so there is no client secret.

1. Add an OIDC client in the admin pages of Pocket ID, with these values:
   - Name: `langhelper`
   - Callback URL: `https://my-deployment-example.fly.dev/auth/callback`
   - Public Client: on
2. Put the client ID into `OIDC_CLIENT_ID` under `[env]` in `fly.toml`. A
   public client has no secret, so the client ID is safe to commit.
3. Create the secret that signs the session cookie:
   `fly secrets set SESSION_SECRET="$(openssl rand -base64 32)"`
4. Deploy again and open the page. Pocket ID asks for the passkey, then sends
   you back to the page.

A session lasts 7 days (`SESSION_MAX_AGE`, in seconds). Open `/auth/logout` to
drop it. If `OIDC_CLIENT_ID` or `SESSION_SECRET` is missing on a fly.dev
hostname, the app answers 503 on every route except `/healthz`. It never falls
back to public.

The browser sends the login cookie with the API calls of the page. A script
cannot log in with a passkey, so point scripts at a local run.

## Cost

When there are no requests, Fly stops the machine (`auto_stop_machines =
'stop'`, `min_machines_running = 0`). The Fly proxy starts it on the next
request. While the machine is idle, you only pay for the rootfs and the 2 GB
volume. The first request after idle waits while the container boots and loads
the light models. On a laptop the app answers 4 seconds after its start. The
time on Fly is not measured yet.

The machine has 4 GB of memory because one classla pipeline uses about 2.5 GB.
The peak during the switches between the heavy models was under 3.5 GB. A
service with only the light models needs about 450 MB.

## Optional environment variables

Set under `[env]` in `fly.toml`:

- `MAX_TEXT_CHARS`: the longest text that the API accepts. Default `1000`.
- `DATA_ROOT`: where the models and `lemmas.db` live. Default `/data`.
- `STATIC_DIR`: the folder with the build of the Flutter app. Default:
  `app/build/web` next to `tlhelper/`. The image sets `/app/static`. See "The
  Flutter app".
- `MODEL_URL`: a mirror for the classla model files. Default: clarin.si.
- `DOWNLOAD_MODELS`: set to `0` to never download the models. Default `1`. The
  app always tries the models on disk first, with no network access.
- `OIDC_ISSUER`: the address of the OIDC provider. Set to the Pocket ID app in
  this repo.
- `OIDC_CLIENT_ID`: the client ID from Pocket ID. See "3. Turn on the login".
- `AUTH_HOST_SUFFIX`: the login applies to a hostname with this ending.
  Default `.fly.dev`. Set to an empty string to turn the login off everywhere.
- `SESSION_MAX_AGE`: how long a login lasts, in seconds. Default `604800`
  (7 days).
- `TRANSLATOR`: the name of the machine translator. Default `deepl`, which is
  the only one now.
- `TLHELPER_AI_MODEL`: the model for the "explain with AI" buttons. Default:
  none, and then the page has no such buttons.
- `TLHELPER_AI_API_BASE`: the address of the AI service. Default: that of
  OpenAI. See "Set up the AI service".
- `TLHELPER_AI_MAX_TOKENS`: the most tokens of one answer of the AI. Default
  `500`. A model that thinks before it answers needs more.
- `TLHELPER_AI_PER_DAY`: the most requests of one user to the AI service in a
  day. Default `50`.
- `TLHELPER_AI_BACKEND`: the name of the AI backend. Default `openai`, which is
  the only one now.
- `TLHELPER_ALWAYS_LARGE`: set to `1` to tick "Large models" on the page until
  the user makes a choice. Default: not set. The compose file sets it.
- `TLHELPER_VOICE_URL`: the address of the voice service for the "Listen"
  buttons. Default: none, and then the page has no such buttons. The compose
  file sets it. See "Set up the voice service".
- `TLHELPER_VOICE_MODEL`: the model of the voice service. Default: the first
  one that the service lists, or `eleven_multilingual_v2` for ElevenLabs. For
  Amazon Polly, it is the engine, default `neural`.
- `TLHELPER_VOICE_ID`: the id of the ElevenLabs voice. Default: none. The
  `elevenlabs` backend needs it.
- `TLHELPER_VOICE_TIMEOUT`: the most seconds for one request to the voice
  service. Default `180`.
- `TLHELPER_VOICE_BACKEND`: the name of the speech backend: `openai` (the
  default), `elevenlabs` or `polly`.
- `AWS_REGION`: the AWS region for the `polly` backend. Default: none, and
  then `AWS_DEFAULT_REGION`. The backend needs one of them.
- `AWS_ROLE_ARN`: the role that the `polly` backend takes on Fly. Default:
  none. See "Limit a leaked voice credential".

Set as a secret:

- `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`: the access key for the
  `polly` backend, where the app has no role. Default: none.

- `TLHELPER_AI_API_KEY`: the key for the AI service. Default: none, and then
  the page has no "explain with AI" buttons.
- `TLHELPER_VOICE_API_KEY`: the key for a paid voice service. Default: none.
  The `omnivoice` service wants none. In a container, `entrypoint.sh` also
  reads it from the file `TLHELPER_VOICE_API_KEY_FILE` (default
  `/run/secrets/tlhelper_voice_api_key`).
- `DEEPL_API_KEY`: the key for the translation. Default: none, and then a
  request with `translate` gets an error in place of the English text.
- `DEEPL_URL`: default `https://api-free.deepl.com/v2/translate`. A paid DeepL
  key needs `https://api.deepl.com/v2/translate`.
- `SESSION_SECRET`: signs the login cookies. See "3. Turn on the login".

## Running locally

With [uv](https://docs.astral.sh/uv/), from this folder (`web/`). First build
the page. Install Flutter 3.50.1, the version of `FLUTTER_VERSION` in
`Dockerfile`, and build the app in `app/`. The build takes about a minute, and
goes to `app/build/web`:

```bash
(cd app && flutter build web --wasm --no-web-resources-cdn --base-href /static/)
```

Build it again after each change in `app/`. Without a build, `/` returns 503
with this step. Then start the app. The models are in `.data/` at the
repository root:

```bash
DATA_ROOT=../.data uv run uvicorn tlhelper.app:app --port 8000 --no-access-log
```

The app writes one line for each request, in the Apache common log format with
the latency at the end. `--no-access-log` turns off the uvicorn line, which has
no latency:

```text
1.2.3.4 - - [19/Sep/2026:09:30:00 +0000] "POST /api/v1/classify HTTP/1.1" 200 512 41.7ms
```

The third field is the name of the user from the login. It is `-` on a local
run. On Fly, the address is the value of the `Fly-Client-IP` header. A request
for `/healthz` gets no line: the health checks of Fly and of
`docker-compose.yml` call it every few seconds.

Run the tests:

```bash
uv run pytest
```

Most tests use a fake pipeline and need no models. `test_real_models` loads the
real models from `.data/` at the repository root. If the models are not there,
pytest skips that test. At its end, it checks the peak memory of the test
process. A peak of 3600 MB or more gives a warning in the pytest summary, not
a failure: the peak moves by about 20 MB from one CI run to the next, and it
is close to that limit since torch 2.14.

The browser tests open the build of the Flutter app. "The browser tests"
under "The Flutter app" has the steps.

### Pictures of the page

To see each browser test, give a folder for the pictures:

```bash
uv run pytest tests/test_browser_breakdown.py --screenshots=shots
```

At the end of each test, each page saves a PNG with the name of the test to
that folder. Some tests also save a picture in the middle, such as
`listen-390.png`. The tests with a `width` parameter run at a phone width
(390 px) and at a desktop width (1280 px). Without the option, the tests save
nothing.

One picture with no test:

```bash
uv run python tests/shot.py "Ovo je rečenica." --translate --out shot.png
uv run python tests/shot.py --deck Basics --dark --width 390 --out card.png
```

`tests/shot.py` starts the server as `conftest.py` does, with new empty
databases, opens the page, types the text and waits for the chips. `--deck
NAME` imports the decks of the deck folders and opens the next card of the
first deck whose name starts with NAME. `--dark` uses the dark theme.

The curves have a golden widget test, which is exact to the pixel. Run
`flutter test` in `app/`. On a failure, the images of the difference are in
`app/test/<folder>/failures/`.

### With Docker Compose

With Docker Compose, from the repository root. The compose file mounts the
models that are already in `.data/` there. The keys are in the file `.env`,
which git ignores. Make it one time from `example.env`, and fill it in:

```bash
cp example.env .env
docker compose up --build
```

`--build` builds a new image from the current code, and Docker Compose then
replaces the container.

`.env` holds:

- `DEEPL_API_KEY`: the key for "Translate to English". Without it, the page
  shows the reason in place of the translation.
- `TLHELPER_AI_API_KEY`: the key of a paid AI service. The compose file uses
  the `llamacpp` service, which needs no key.

The compose file sets `DOWNLOAD_MODELS=0`, so the container never downloads. If
the models are not in `.data/`, `/api/v1/classify` returns 503 with the reason.

Without compose, from the repository root:

```bash
docker build -f web/Dockerfile -t langhelper-web .
docker run --rm -p 8000:8000 -v model_data:/data --env-file .env langhelper-web
```

### With podman

To use rootless podman, use the file `podman-compose.yaml` at the repository
root:

```bash
podman-compose -f podman-compose.yaml up --build --force-recreate
```

`--force-recreate` replaces the container. Without it, podman-compose starts
the existing container again, and that container still uses the old image.

The file differs from `docker-compose.yml` in these ways:

- `userns_mode: keep-id` maps the uid 1000 of the images to your own user, so
  the containers can write to `.data/` and to the Hugging Face cache, and the
  logind ACL on `/dev/dri` lets them open the GPU.
- The log driver `passthrough-tty`, which only podman has, writes the log
  lines of the containers directly to the terminal.
- `x-podman.disable_dns` turns off the DNS server of podman (aardvark-dns) on
  the network. That server resolves no names on a host that has rootless
  podman and a local resolver (`nameserver 127.0.0.1`). The translation then
  fails with "Temporary failure in name resolution". So the services call
  each other at fixed addresses. An existing network keeps its old setting.
  If the network is older than the setting, remove it one time:

  ```bash
  podman-compose -f podman-compose.yaml down
  podman network rm langhelper_default
  ```

- The keys are podman secrets, not `.env`. podman mounts a secret as the
  file `/run/secrets/<name>`, and `entrypoint.sh` reads that file into the
  variable. Create the secret one time, before the first start:

  ```bash
  printf '%s' 'your-deepl-key' | podman secret create deepl_api_key -
  podman secret ls                     # shows the name, never the value
  podman secret rm deepl_api_key       # to replace the key, remove it and create it again
  ```

  To keep the key out of the shell history, read it from a file:
  `podman secret create deepl_api_key ./deepl.key`. If you have no key,
  remove the two `secrets` blocks from `podman-compose.yaml`.

Without compose, `podman build` and `podman run` take the same arguments as
the Docker commands above, with `--userns=keep-id` and
`--secret deepl_api_key` in place of `--env-file .env`.

## The Flutter app

`app/` is the page: a Flutter web app with the Breakdown tab, with the curves
between the words and the Listen panel, the Flashcards tab, the "explain with
AI" panel, the Progress tab, and the Audio lessons tab. The app serves the
build of `app/` from `STATIC_DIR`. "Running locally" has the build command.

### The browser tests

The browser tests open the build in `STATIC_DIR` (default `app/build/web`) in
a headless Chromium, with Playwright. Build the app first, and download the
browser one time:

```bash
uv run playwright install --only-shell chromium
uv run pytest
```

With no build or no browser, pytest skips these tests. With no build, it also
skips the tests of `tests/test_app.py` and `tests/test_auth.py` that read the
page. The `tests` job of CI runs them all against the build of the `dart`
job.

Flutter draws on a canvas, so the tests cannot use CSS selectors or
`get_by_text` on the page. The browser context of the tests clicks the
`flt-semantics-placeholder` of Flutter. This click turns on the semantics
tree, as for a screen reader, and Flutter mirrors the tree into
`flt-semantics` nodes with roles and labels. The app does not turn on the
tree itself: an update of the tree on each frame makes a scroll slow. The tests
find the widgets with `get_by_role` and `get_by_label`, as a screen reader
does. The `note` fixture finds a text of the tree: a node of its own, or a
part of the label of a group. A key widget has a label of its own: a chip is
`chip: <word> <upos>`, the curves are `links: N`, and the buttons of a player
have their names.

The browser context of each test has no network: a request outside the
server fails, and a failed request is an error of the page. At the end of a
test, each page must have no errors in its console.

The browser tests run skwasm on one thread. `new_context` in
`tests/conftest.py` changes `flutter_bootstrap.js` on its way to the
browser, and gives `forceSingleThreadedSkwasm: true` to the loader. On more
than one thread, the headless Chromium of Playwright crashed about one page in
ten: 4 crashes in 38 tests on a local run, and one or two in each CI run, as
"Target crashed" or the wasm trap "operation does not support unaligned
accesses". On one thread, 76 tests in four local runs had no crash. The page
is still cross-origin isolated, and a real browser still runs skwasm on more
than one thread.

| File | What it opens |
| ---- | ------------- |
| `tests/test_browser_app.py` | The app: no request outside the origin, cross-origin isolation, the locale of the address and of the browser, and the dark theme. |
| `tests/test_browser_breakdown.py` | The Breakdown tab with the real light models and a fake translator: the chips in order, the table of a word, the curves of a translation, a grammar problem, the Listen panel with a fake voice service, and "Large models". |
| `tests/flashcards/test_browser.py` | The Flashcards tab: the tabs, the decks and the subdecks, a card with a picture and a clip, a listen card, the ratings and their keys, a right-to-left language, the accent note, "Read it aloud", the questions to a fake AI service, and the Progress tab. |
| `tests/test_browser_audio.py` | The Audio lessons tab: the courses, a lesson with its script and its player, and the progress of each lesson. |

"Pictures of the page" under "Running locally" has the pictures of the
browser tests.

### The widget tests

The widget tests are in `app/test/`. Run them from `app/`. The `dart` job of
CI runs them too:

```bash
flutter test
```

`app/.pre-commit-config.yaml` is a project of the prek workspace, so `prek run --all-files` at the repository root also runs its
hooks in `app/`: `dart format`, `flutter pub get` and `flutter analyze`. They
need `flutter` and `dart` on the `PATH`.

How the parts fit:

- `--base-href /static/`: `/static` serves the build, and `/` returns its
  `index.html`. So `flutter_bootstrap.js`, `main.dart.wasm`, `canvaskit/`,
  the manifest and the icons are under `/static/`. `OPEN_PATHS` in `auth.py`
  lists the manifest and the icons (see "Install on Android").
- `--no-web-resources-cdn`: the app loads CanvasKit and skwasm from the
  server, not from Google.
- The fonts: Flutter fetches a font from fonts.gstatic.com for a letter that
  no bundled font has. The app bundles Noto Sans (the Latin letters with the
  accent marks, such as ȁ and ȃ) and Noto Sans Arabic and Noto Sans Hebrew
  (for the right-to-left languages of `LANGUAGES.md`).
- A middleware in `app.py` sets `Cross-Origin-Opener-Policy: same-origin` and
  `Cross-Origin-Embedder-Policy: credentialless` on each HTML response. The
  page is then cross-origin isolated, and skwasm runs on more than one thread.
  Without the headers, it runs on one thread.

The first stage of the image builds the app, and the second stage copies the
build to `/app/static`, the folder of `STATIC_DIR`. So `docker compose up
--build` and `fly deploy` build the page too.

The addresses of the tabs are `/#/cards`, `/#/progress` and `/#/audio`, in
place of `#cards`, `#progress` and `#audio` of the page before the Flutter
app. Change an older bookmark to the new address.

The first stage of `Dockerfile` downloads the Flutter archive and checks its
SHA-256. The image `ghcr.io/cirruslabs/flutter` has no tag after 3.44.0. To
change the version, take `version` and `sha256` from
[releases_linux.json](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json),
set `FLUTTER_VERSION` and `FLUTTER_SHA256`, and install the same version
locally. The root `.dockerignore` lets `web/app/` in, but not its `build/`,
`.dart_tool/` and `test/goldens/`.

### The API client and the models

`app/lib/api/models.dart` has a Dart class for each model of
`tlhelper/schemas.py` that the page reads, and for each request body.
`json_serializable` generates the JSON code in `models.g.dart`, and git keeps
that file. After a change to `models.dart`, generate it again from `app/`:

```bash
dart run build_runner build
```

The `dart` job of CI runs the same command, and fails if `lib/` then has a
change.

`app/lib/api/client.dart` has one class for each group of routes, on the
origin of the page. Each request has its own `http.Client`, and `close()` of
that client cancels the request: on the Cancel button, on a newer classify,
and on a timeout. The request then fails with `ApiCanceled` and its reason. A
response with an error status is an `ApiException`. Its `message()` is the
Fluent message `error-{code}` if the body has a code and a catalog has the
message, else the `detail` of the body. A 401
loads `/auth/login`, and after the login the browser comes back to the same
address.

Two parts of `app/test/api/` keep the models in step with the server:

- `openapi.json` is a copy of `/openapi.json`. `test/api/openapi_test.dart`
  checks that each model has exactly the fields of its schema, and that each
  schema has a model or is on the list of the schemas that the page does not
  read. `tests/test_dart_api.py` checks that the copy equals the schema of
  the app. So a new key in `schemas.py` fails CI until the copy and the Dart
  model have it. Write the copy again from this folder:

  ```bash
  SAVE_OPENAPI=1 uv run pytest tests/test_dart_api.py
  ```

- `fixtures/` has a saved response of each route that the page reads, from a
  local run with a small deck and course. `test/api/models_test.dart` decodes
  each one, and `tests/test_dart_api.py` checks that each one fits its
  Pydantic model. The speech info and the explain answer are written by hand,
  because they need a voice service and an AI service.

### The text of the app

The app has the text of the page in the Fluent catalogs of the server (see
"The language of the page"). `app/lib/i18n/i18n.dart` formats them with the
Dart package [`fluent`](https://pub.dev/packages/fluent). Before the first
frame, `main()` reads `GET /api/v1/locales` and chooses the locale:
`?locale=` of the address, then the choice that `shared_preferences` keeps
under `langhelper.locale`, then the languages of the browser. The app then
gets the catalog of that locale and the English one. The
`direction` of the locale sets the `Directionality` of the whole app.

A widget gets the text through `I18n.of(context)`. `t(id, args)` gives the
message of the first catalog that has it. `tOr(id, fallback: ...)` gives the
fallback when no catalog has the message, and `t()` then gives the id. The
log names a missing id one time. `I18n.message` fits the `Messages` of the API
client, for the messages of the errors.

If the server gives no English catalog, the app uses its copy in
`app/assets/i18n/ui.ftl`. A change to `tlhelper/languages/english/ui.ftl`
needs the same change in the copy. From this folder:

```bash
cp tlhelper/languages/english/ui.ftl app/assets/i18n/ui.ftl
```

The parser of the Dart package skips a message that it cannot read, with no
error. So `app/test/i18n/catalogs_test.dart`
checks each catalog of `tlhelper/languages/`: the parser must read each
message, and each message must format with no error, once with each
variable as a number and once as a text. It also checks that the copy equals
the English catalog. `tests/test_locales.py` checks that each id in a `t()`
or `tOr()` of `app/lib/` is in the English catalog.

### The Breakdown tab

`app/lib/breakdown/` has the Breakdown tab:

| File | What it has |
| ---- | ----------- |
| `state.dart` | The state of the tab, with `flutter_riverpod`: the form, the requests, the answer and the selected word. `Models` reads `/api/v1/status`. |
| `form.dart` | The language, the two sides, the text, the options, Cancel and Break down. |
| `result.dart` | The chips, the sentences of each side, and the table of the selected word with its dictionary links. |
| `links.dart` | The curves between the linked words of the two sides. |
| `breakdown_tab.dart` | The title, the note of the models that the server loads, the status line, the Listen panel of the texts, and the two legends. |
| `tags.dart` | The colour of each part of speech, the feature note, and the text of a problem. |

How the form sends:

- A change of the form sends `POST /api/v1/classify` 500 ms after the last
  change, with `track: false`. A form that gives the same request as the
  last one sends nothing.
- Ctrl+Enter, Cmd+Enter and the Break down button send at once, with
  `track: true`, so only they count the lemmas.
- A newer request cancels the older one. The Cancel button and the time
  limit cancel the request too.
- While a request with the large models runs, and after a time-out, the tab
  reads `/api/v1/status` each second until the server has loaded the
  models.

The tab keeps the form in `shared_preferences`: `langhelper.entry` has the
side, the language, the text and the two options as JSON, and
`langhelper.heavy` has the choice of the large models. On the web,
`shared_preferences` adds the prefix `flutter.` to each key. The saved text goes into the text field only when
the list of languages loads, and only if the user has typed nothing.

The chips and the table are in a `SelectionArea`, so a drag selects their
text for a copy. A tap on a chip selects the word. Each chip has the
semantics label `chip: <word> <upos>`, for the browser tests and for a
screen reader.

Dart has no `Intl.ListFormat`, so each catalog has the message `list-or` for
the list of the cases of a problem ("the accusative or the locative").

The widget tests are in `app/test/breakdown/`. `app/test/fake_server.dart`
answers with the saved responses of `app/test/api/fixtures/`.

### The link layer

`LinkLayer` in `app/lib/breakdown/links.dart` draws the curves of
"Links between the words". The breakdown uses it, and the Flashcards tab
uses it for the links of an answer.

- `LinkLayer` is a `Stack`: a `CustomPaint` under the sentences. A curve
  goes from the bottom centre of the upper chip to the top centre of the
  lower chip.
- Each chip has the `GlobalKey` of its word (`chipKey`). After a frame, the
  layer reads the place of each linked chip, and it draws again only when a
  place changes.
- The layer measures again after a change of its width, because the chips
  then wrap in another place. It also measures again after the load of a
  font, because the web app loads the fallback fonts after the first frame,
  and the chips then change size.
- A guess is a dashed curve. The curves of the selected word are thick.
- With `axis: Axis.horizontal`, the linked chips are in two columns. A curve
  then goes between the facing sides of the two chips. The Match tab uses
  this for its phrases, and its dashed curve is a wrong pair.
- With one curve or more, the layer has the semantics label `links: N`, the
  number of curves. The browser tests read it.

`app/test/breakdown/links_test.dart` checks the curves of two translated
sentences against the golden image `app/test/breakdown/goldens/links.png`.
After a change of the look, write the image again with
`flutter test --update-goldens test/breakdown/links_test.dart` in `app/`,
and look at it before the commit.

### The Listen panel

`app/lib/listen/` has the Listen panel (see "Listen"). The Breakdown tab shows the panel under the breakdown. The Flashcards tab uses
its player bar for the clips, and its voice service for "Read it aloud".

- The app reads `GET /api/v1/speech` one time. With no voice service, or
  with no text in a language of the service, the panel does not show.
- The panel has one button for each text, with the name of its language:
  the text that the user entered, and its English translation.
- A click gets the mp3 with `GET /api/v1/speech/audio`, so the browser cache
  answers a repeat. The buttons are disabled while the request runs. The
  time limit is 190 s, a little more than the 180 s of
  `TLHELPER_VOICE_TIMEOUT`.
- `just_audio` plays the mp3 from memory, as a `data:` address. Under the
  buttons are a play and pause button and a seek bar from
  `audio_video_progress_bar`. The note names the model of the
  `X-Voice-Model` header.
- A new breakdown with the same texts, such as a second click on Break
  down, keeps the sound on the panel. New texts remove it.

The seek bar is not the `Slider` of Flutter. The `Slider` always shows an
overlay for its value indicator, and on the web that overlay is a node of
the semantics tree over the whole page. Playwright then cannot click the
other buttons.

The seek bar of the player bar is not in the semantics tree. On the web, a
node with increase and decrease actions is an `<input type="range">`. After
the load of a clip, that node takes the focus from a text field of the page
at the next key, and the other keys of the user go nowhere. The answer field
of a card with a clip had that problem. The play button stays in the tree.
The player of an audio lesson has no text field next to it, so its seek bar
stays in the tree.

Each button of a player is a `PlayerButton`: a tooltip, and a `Semantics`
label that is its only name. Without that label, the tooltip of a hovered
button adds its text to the name.

`player.dart` has the `Player` interface. The widget tests in
`app/test/listen/` use the `FakePlayer` of `app/test/fake_server.dart`,
because `just_audio` needs a platform plugin.

### The Flashcards tab

`app/lib/flashcards/` has the Flashcards tab (see "Flashcards"). The address of the tab is `/#/cards`.

| File | What it has |
| ---- | ----------- |
| `state.dart` | The state of the tab, with `flutter_riverpod`: the decks, the card, the answer, the rating and the status line. |
| `decks.dart` | The tree of the decks and subdecks, with the counts of each. |
| `card_view.dart` | The card: the prompt, the answer field, the answer with its links, the ratings, "Read it aloud" and Next card. |
| `diff.dart` | The answer of the user against the correct one. The wrong letters are struck out, and the missing letters are marked. |
| `media.dart` | The pictures and the sound clips of one side of a card. |
| `read_aloud.dart` | The "Read it aloud" button. |
| `voices.dart` | The voices of the browser, through `flutter_tts`, and why they cannot read a text. |
| `browser.dart`, `browser_web.dart` | The parts that need a browser: `Intl.RelativeTimeFormat`, `Intl.NumberFormat` and `speechSynthesis`. `browser.dart` is the version for `flutter test`. |
| `time.dart` | The time of the next card, such as "in 5 minutes". |
| `flashcards_tab.dart` | The title, the note over the decks, the status line, and the two legends. |

How the card works:

- Enter in the answer field sends the answer. In an input method (IME),
  Enter accepts a word. So while the composing range is valid, Enter does
  not send.
- The keys 1 to 4 change the rating, as in Anki. They work only after the
  answer, because then the card has no text field.
- Only the first clip of each side plays on its own. The other clips have a
  play button.
- "Read it aloud" uses the voice service of the server when
  `/api/v1/speech` has the language. Otherwise it uses `flutter_tts`, which
  uses the voices of the browser, for a language with a `speech` tag. If neither
  can read the language, the button does not show. After the sound of the
  voice service loads, the player bar of the Listen panel takes the place of
  the button, so its play button reads the text again.

The widget tests are in `app/test/flashcards/`. They check the diff against
the golden image `app/test/flashcards/goldens/diff.png`. After a change of
the look, write the image again with
`flutter test --update-goldens test/flashcards/flashcards_test.dart` in
`app/`, and look at it before the commit.

### The Match tab

`app/lib/match/` has the Match tab (see "Match the phrases"). The address of
the tab is `/#/match`.

| File | What it has |
| ---- | ----------- |
| `state.dart` | The two columns, the pairs of the user and the result, with `flutter_riverpod`. |
| `match_tab.dart` | The title, the language list, the switch between phrases and words, the columns in a `LinkLayer`, the result and the buttons. |

- The language list has the study languages of the Breakdown tab. The tab
  reads the decks one time, and the first round is of the first language
  that has a deck. A language with no deck shows the note that it has
  nothing to match.
- A tap selects a phrase, and a tap in the other column makes the pair. A
  phrase has one partner, so a new pair replaces an older pair of the two
  phrases.
- The server gives the pairs in a random order, and the app shuffles the
  second column.

The widget tests are in `app/test/match/`.

### The Explain panel

`app/lib/explain/explain_panel.dart` has the "explain with AI" panel (see
"Explain with AI").

- The app reads `GET /api/v1/explain/questions` one time. With no AI key on
  the server, the panel does not show.
- The Breakdown tab shows the panel under the breakdown, with the questions
  about a sentence. A card shows it after the answer, with the questions
  about the answer and about a sentence.
- A click sends the id of the question, the text of the field under the
  buttons, and the locale of the page, so the AI answers in that language.
  The buttons are disabled while the request runs.
- The time limit is 60 s. The server stops the AI service after 30 s, and the
  tagger can load a model first.
- A new breakdown of the same text keeps the answer on the panel. A new text
  or a new card removes it.

The widget tests are in `app/test/explain/`.

### The Progress tab

`app/lib/progress/` has the Progress tab (see "The progress of each user").
The address of the tab is `/#/progress`.

| File | What it has |
| ---- | ----------- |
| `state.dart` | The users, the selected user and the numbers, with `flutter_riverpod`. |
| `progress_tab.dart` | The title, the user selector, the status line and the table. |
| `charts.dart` | The two bar charts of the last 90 days, with `fl_chart`. |

- The tab reads the numbers again each time that it opens, so a new answer
  shows.
- Only an admin gets the user selector. The choice stays while the app is
  open.
- A bar shows the text of its day under the pointer, or after a tap. The
  whole height of a day is the target, so a day with no bar has its text
  too.

The widget tests are in `app/test/progress/`. They check the charts with
fixed numbers against the golden image `app/test/progress/goldens/charts.png`.
After a change of the look, write the image again with
`flutter test --update-goldens test/progress/progress_test.dart` in `app/`,
and look at it before the commit.

### The Audio lessons tab

`app/lib/audio_lessons/` has the Audio lessons tab (see "Audio lessons").
The address of the list is `/#/audio`, and the address of
a lesson is `/#/audio/<course>/<lesson>`, so a lesson has a link of its own.

| File | What it has |
| ---- | ----------- |
| `state.dart` | The list of courses with the progress of the user, the saves of a position, and the script of a lesson, with `flutter_riverpod`. |
| `courses.dart` | The title, the intro, and the courses with their lessons in order, the progress of each lesson and the Continue button. |
| `lesson_view.dart` | The title and the grammar step of a lesson, the note of its audio state, the player and the lines of the script. |
| `script.dart`, `script_web.dart` | The page of a lesson: the header, then the script. `script.dart` is the version for a native app and for `flutter test`: a lazy list of Flutter widgets. `script_web.dart` is the version for a browser: HTML, with the style `.lesson-script` of `app/web/index.html`. |
| `lesson_player.dart` | The buttons and the seek bar of the player, the start at the saved position, and the saves. |

- The app reads the list of courses one time. An error shows at once, with
  no retry, because a missing course does not come back on a retry.
- A lesson with the audio state `none` has no player. A lesson with `stale`
  or `none` shows the note of its state.
- `just_audio` plays the mp3 of `/api/v1/audio-lessons/<course>/<lesson>.mp3`.
  The route answers a `Range` request, so the seek bar of
  `audio_video_progress_bar` can jump.
- The buttons are back 10 s, play and pause, forward 10 s, and the speeds
  0.75×, 1× and 1.25×. Back stops at the start, and forward stops at the
  end. Each button has a tooltip and the same semantics label (see "The
  Listen panel").
- Space plays and pauses, and ← and → go back and forward 10 s. The keys
  work on the whole lesson, also when a button has the focus.
- The script has the name of each speaker and a line for each pause. The
  lines of the narrator have the locale of English, and the lines of the
  actors have the locale and the direction of the study language.
- In a browser, the script is HTML under the header, in an
  `HtmlElementView`. Flutter draws on a canvas, and the browser cannot
  scroll, select or find (Ctrl+F) a text on a canvas. The header stays above
  the script. The HTML changes only when the lines change, so a save of the
  position keeps the selection. The browser tests find the lines with the CSS
  selector `.lesson-script p`.
- The player stops when the user goes back to the list or opens another
  lesson. It keeps playing when the user opens another tab.

The progress of the user comes from the server (see "The progress in a
lesson"):

- In the list, a lesson that the user started has a thin bar and the
  percentage. A finished lesson has a ✓. A started lesson shows at least
  1 %, and never 100 %, because only the server marks a lesson finished.
- Each course has a Continue button. It opens the first lesson, in order,
  that is not finished. When all the lessons are finished, the course has
  no Continue button.
- The player starts at the saved position. A saved position 5 s or less
  from the end (`finishedWithin` in `lesson_player.dart`, the same as
  `FINISHED_WITHIN` of the server) starts the lesson again from the start.
- The player saves the position with `PUT .../progress` every 10 s while it
  plays, on pause, at the end, when the user leaves the lesson, and when the
  browser tab hides. It does not save a position that it saved already.
- Each answer of a save changes the lesson in the list, so the list shows
  the new progress with no new read.

The widget tests are in `app/test/audio_lessons/`. They use the
`FakePlayer` of `app/test/fake_server.dart`.
