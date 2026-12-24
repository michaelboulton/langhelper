# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository layout

The repository is one uv workspace. The root `pyproject.toml` lists the members, and the root `uv.lock` holds the versions of both. Each member has its own `pyproject.toml`, `Dockerfile`, `README.md` and `tests/`:

- `web/`: the language-learning web app (uv project `langhelper-web`). The Python package is `tlhelper`, a FastAPI service. The page is the Flutter app in `app/`, with a build step: the app serves the build in `STATIC_DIR` (default `app/build/web`), and the image builds it.
- `tts/`: the text-to-speech service (uv project `omnivoice-server`). The Python package is `omnivoice_server`, a ctypes binding to `libomnivoice.so` behind an OpenAI-shaped speech API.

`README.md` at the root is a short overview. `web/README.md` and `tts/README.md` are the full reference: the API, the environment variables, the data files and the deploy steps. Read the relevant section before a change.

Other documents in `web/`:

- `LANGUAGES.md`: the extra work for a study language with a non-Latin script or no spaces.
- `DART.md`: the plan for a native Android and iOS app from the code of `web/app/`. `README.md`, "The Flutter app", describes the app as it is.
- `scripts/README.md`: admin tools that are not in the image.

To plan an audio course ("a course of 20 lessons of Italian, with flashcards"), follow `.claude/skills/audio-course/SKILL.md`. It writes a `plan.sh` of the commands for the user to run.

"classla" in the code and the docs is the Croatian NLP library (`import classla`, `classla_resources/`), not a folder. `web/example.fly.toml` and the app name `my-deployment-example` in the docs are examples. The real `web/fly.toml` is a copy that git ignores.

## Commands

Run `git lfs pull` and `uv sync --all-packages` at the root one time. The web tests need the LFS files (`accents.db` and the `glosses.db` files, see "Storage"). Without them, each of those files is a pointer of about 130 bytes, and the tests that tag Croatian fail with `sqlite3.DatabaseError: file is not a database`. `uv sync --all-packages` makes one `.venv` at the root for both members. After a change to any `pyproject.toml`, run `uv lock` at the root. The members have no lockfile of their own. The torch index is in the root `pyproject.toml`.

Run the tests from the member folder (`web/` or `tts/`). The members are not installed, so pytest finds the package through `pythonpath = ["."]`.

```bash
uv run pytest                                          # all tests of the member
uv run pytest tests/flashcards/test_store.py           # one file
uv run pytest tests/flashcards/test_store.py::test_x   # one test
uv run pytest -k grade                                 # tests whose name matches
```

Lint and format from the repository root with [prek](https://github.com/j178/prek). It runs `ruff check --fix`, `ruff format`, `ty`, `actionlint`, `zizmor` and `gitleaks`, and, through `web/app/.pre-commit-config.yaml`, `dart format` and `flutter analyze` in `web/app/` (they need Flutter on the `PATH`):

```bash
prek run --all-files
```

Commands for `web/`, from `web/`:

```bash
(cd app && flutter build web --wasm --no-web-resources-cdn --base-href /static/)   # build the page, for a local run and the browser tests
DATA_ROOT=../.data uv run uvicorn tlhelper.app:app --port 8000 --no-access-log   # local run, no login
uv run playwright install --only-shell chromium        # one time, for the browser tests
uv run pytest tests/test_browser_breakdown.py --screenshots=shots   # save a PNG of each browser test
uv run python tests/shot.py "Ovo je rečenica." --translate --out shot.png   # one PNG, no test (--deck NAME, --dark)
uv run pytest tests/test_locales.py                    # check the Fluent catalogs
uv run python -m tlhelper.build_glosses --language de kaikki.org-dictionary-German.jsonl   # rebuild a glosses.db
uv run python -m tlhelper.flashcards.make_toml decks/x.apkg --language hr --name "X"      # write the .toml of a deck
uv run python -m tlhelper.flashcards.inspect_deck notes decks/x.apkg   # the note types, the filled fields, example notes
uv run python -m tlhelper.flashcards.inspect_deck cards decks/x.apkg   # the cards of the import, with the .toml (--direction, --prompt-media, --grep)
```

To look inside a deck package, use `inspect_deck`, not a one-off script. If it lacks a view that you need, add an option or a command to it.

Both Dockerfiles use the repository root as the build context, because they need the root `pyproject.toml` and `uv.lock`. One root `.dockerignore` serves both. From the root:

```bash
docker compose up --build                              # web, llamacpp and tts, with the models in .data/ and the keys in .env
docker build -f web/Dockerfile -t langhelper-web .
docker build -f tts/Dockerfile -t omnivoice .
fly deploy . --config web/fly.toml --dockerfile web/Dockerfile --ha=false   # deploy web to Fly.io
```

Tests that need resources skip when the resources are missing:

- `test_real_models` needs the classla and Stanza models in `.data/` at the repository root. The heavy Italian tests need the Stanza models.
- The browser tests need the Flutter build in `STATIC_DIR` (default `web/app/build/web`) and the Playwright Chromium. The tests of `test_app.py` and `test_auth.py` that read the page need the build too. Their browser has no network. They find the widgets through the semantics tree with `get_by_role` and `get_by_label`, because Flutter draws on a canvas. `web/README.md`, "The browser tests", has the details. A Claude Code cloud container has a Chromium in `/opt/pw-browsers`, but it can be an older build than the version that `uv.lock` pins. Then each browser test skips with `Executable doesn't exist at /opt/pw-browsers/chromium_headless_shell-<N>`. Do not run `playwright install`. Instead, link the build that is there under the name that Playwright wants, in a folder of your own, and set `PLAYWRIGHT_BROWSERS_PATH` to that folder. For example: `ln -s /opt/pw-browsers/chromium_headless_shell-1243 <dir>/chromium_headless_shell-1248`, then `PLAYWRIGHT_BROWSERS_PATH=<dir> uv run pytest ...`.
- DeepL and the AI service are fakes in the tests, so the tests need no key.
- The `tts/` tests use a fake model and need no build of `libomnivoice.so`.
- The heavy German tests need `de_dep_news_trf`.
- `test_the_clips_of_the_repo` needs the voice clips in `tts/omnivoice_server/voices/`.

CI (`.github/workflows/tests.yml`) runs prek, then the tests of both members. The `dart` job runs `flutter test` and the web build in `web/app/`. The tests job downloads that build and installs the Playwright Chromium, so the browser tests run. It installs the heavy German model and caches the classla and Stanza models in `.data/`, so `test_real_models` and the heavy Italian tests run. The `images` job builds both Dockerfiles and pushes nothing. The ruleset of `main` requires only the `ci` job, so add each new job to the `needs` of `ci`.

## web architecture

### Languages and the model slot

Each study language is a class in `tlhelper/languages/<name>/` that implements the `Language` protocol of `languages/base.py`. `LANGUAGES` in `languages/__init__.py` is the registry. The page builds its language list from `GET /api/v1/languages`, so a new language needs no change to the app. `web/README.md`, section "Add a language", has the steps.

A language has a `"light"` variant (a spaCy model) and an optional `"heavy"` variant (classla for Croatian, a transformer for German, Stanza for Italian). `StudySlot` in `languages/base.py` holds only one study model in memory at a time. A request for another language or variant drops the loaded model first. The English model stays outside the slot and is always loaded. Code that needs tags of a study language must go through the slot.

The grammar checks are in `checks.py` or `grammar.py` of each language. They only see the tags, so each check documents its limits in the README. A check adds an English sentence to `problems` and a Fluent key with its parameters to `problem_messages`.

### Pluggable backends

Three packages have the same shape: an interface in `base.py`, an implementation, a `routes.py` (except `translators/`), and a package docstring with the steps to add a backend.

| Package | Interface | Selected by |
| ------- | --------- | ----------- |
| `tlhelper/translators/` | `Translator` (DeepL) | `TRANSLATOR` |
| `tlhelper/explain/` | `Backend` (OpenAI SDK, `claude -p`) | `TLHELPER_AI_BACKEND` |
| `tlhelper/speech/` | `Synthesizer` (OpenAI speech API, ElevenLabs, Amazon Polly) | `TLHELPER_VOICE_BACKEND` |

The page hides the AI buttons when no AI key is set, and it hides the Listen buttons when `TLHELPER_VOICE_URL` is not set. The explain prompts are templates in `explain/questions.py`. The page sends only the id of a question and the text of the user, and the server fills in the rest from the review or the card.

### API schemas

`tlhelper/schemas.py` has a Pydantic model for each response, and the routes use it as `response_model`. FastAPI drops a key that the model does not have. When a route returns a new key, add the key to its model.

### Storage

All persistent state is under `DATA_ROOT` (`/data` on Fly, `.data/` at the repository root for a local run):

- `lemmas.db`: the lemma counts and the translation cache (`translator_cache`).
- `flashcards.db`: the imported decks and cards, the FSRS state of each user, the review log, and the cache of AI answers (`explanation`).
- `classla_resources/`: the heavy Croatian models, downloaded on first use.
- `stanza_resources/`: the heavy Italian models (Stanza), downloaded on first use.
- `decks/`: more flashcard decks. A deck in this folder wins over a deck with the same stem in `web/decks/`.

The app migrates rows from older table names at startup and leaves the old tables unchanged. The deck import runs at startup and skips an unchanged deck. Increase `IMPORT_VERSION` in `flashcards/decks.py` when a change to the import must read every deck again.

`accents.db` and the `glosses.db` files in `tlhelper/languages/*/` are generated from Wiktionary by `build_glosses.py`. They are in git LFS, and the image includes them.

### Login

`auth.py` turns on the OIDC login only for a hostname that ends in `AUTH_HOST_SUFFIX` (default `.fly.dev`). A local run has no login, and all flashcard progress belongs to the user `local`. A static file that the browser fetches with no cookie (the manifest, the icons) must be in `OPEN_PATHS` in `auth.py`.

### Text of the page

The UI text is in a Fluent file `ui.ftl` in each language folder. `english/ui.ftl` is the complete catalog. `app/assets/i18n/ui.ftl` is a copy of the English catalog for the app, and `app/test/i18n/catalogs_test.dart` checks that it is equal. The app formats only the value of a message, so the catalogs must not use Fluent attributes. `tests/test_locales.py` checks this.

### A slow page

Find the cause in a profile, not in the code. Record a Performance trace in Chrome DevTools, in a window with no extensions: a password manager scans the whole DOM after each change. Query the trace with SQL in Perfetto's `trace_processor_shell`. The release build strips the names of the wasm functions, so a profile shows only `wasm-function[N]`. Always build with names and a source map, into a folder of your own: `flutter build web --wasm --no-web-resources-cdn --base-href /static/ --source-maps --no-strip-wasm -o <dir>`. Serve that folder with `STATIC_DIR=<dir>` and record again, and DevTools shows the Dart names. The code of the wasm is the same as in the stripped build, so `main.dart.wasm.map` also resolves an old profile: the `columnNumber` of a wasm frame is its byte offset. Look for `UpdateLayoutTree` and `Layout` events with a JS stack. They are layouts that a read such as `scrollTop` forces. The app leaves the semantics tree off, because an update of the tree on each frame makes a scroll slow (`web/README.md`, "The browser tests").

## tts architecture

`native.py` mirrors the structs of `omnivoice.h` at the commit that `tts/Dockerfile` pins (`OMNIVOICE_CPP_COMMIT`). When you change that commit, compare the structs and update `ABI_VERSION`. The reference clips in `omnivoice_server/voices/` are not in git. Without clips, each language gets the voice of `OMNIVOICE_INSTRUCT`. `languages.py` is generated and is not for manual edits.

## Documentation style

The READMEs use a controlled, simplified English: short sentences, active voice, simple tenses and one topic for each paragraph. Keep that style in documentation changes. Put explanations in the README of the project, not in long code comments. Each environment variable is listed in the README of its project, so a new variable needs an entry there.

## Pull requests

A PR that changes what the page shows (`web/app/`, `ui.ftl`, or a route that the page reads) must have a screenshot in its description. Show the changed part at phone width (390px) and at desktop width. To take a screenshot, run the app and use `uv run playwright screenshot --viewport-size "390, 700" --wait-for-timeout 5000 <url> <file>.png` from `web/`.

The GitHub API cannot upload an image to a PR description. So commit the PNG files in `pr-screenshots/` on the PR branch, and delete them in the next commit. In the description, link each image by the SHA of the commit that adds it: `![phone](https://github.com/michaelboulton/langhelper/raw/<sha>/pr-screenshots/<file>.png)`. The ref `refs/pull/<N>/head` keeps that commit, so the link works after the merge, and the PNG files do not reach `main` in a squash merge.
