# langhelper

A web page that helps you learn a language. You enter a sentence in Croatian,
German, French or Italian. The page shows each word with its part of speech,
its base form and its grammar, and it marks grammar errors. It can also do
these things:

- Translate the sentence to English or from English, with a line from each
  word to its English word.
- Ask you flashcards from Anki decks, grade your typed answer, and schedule
  the next review.
- Explain a sentence or an answer with an AI model.
- Read a sentence aloud.

![A Croatian sentence with a color for each part of speech, its English
translation under it, and a line from each Croatian word to its English
word. The wrong form "malog" has a red wavy line, and its card gives the
three grammar problems](docs/breakdown.png)

## TODO

- Other languages with rtl text, different orthographies, etc. as described in [LANGUAGES.md](web/LANGUAGES.md)
- Easier switching of heavy/light models for other languages too
- A native app instead of a web app as in [DART.md](web/DART.md). Not that important, because you still need to run the server anyway!
- Allow replacing Deepl more easily. I chose this as a basic free tier but it gets a lot of things wrong compared to Google translate

## Folders

| Folder or file | Contents |
| -------------- | -------- |
| `web/` | The FastAPI app (`tlhelper`) and the page, a Flutter app in `web/app/` with a build step. See [web/README.md](web/README.md) |
| `tts/` | The text-to-speech service for the "Listen" buttons, with OmniVoice. See [tts/README.md](tts/README.md) |
| `pyproject.toml`, `uv.lock` | The uv workspace of the two folders, with one set of locked versions |
| `docker-compose.yml` | A local run of `web`, `tts` and a llama.cpp server for the AI buttons |
| `.data/` | The downloaded models and the databases of a local run. Not in git |
| `docs/` | The pictures of this README |

## How the parts connect

```text
browser ──> web ──> DeepL                 (translation)
             ├────> llama.cpp or an API   (explain with AI)
             └────> tts                   (Listen)
```

Fly.io runs only `web`, with a Pocket ID login. On Fly, the page has no
"Listen" buttons, and it has AI buttons only with an API key. The compose file
runs all three services on one machine and needs no login.

## Quick start

You need [uv](https://docs.astral.sh/uv/), [Git LFS](https://git-lfs.com/),
and [Flutter](https://docs.flutter.dev/get-started/install) for the page. For
the containers, you need Git LFS and Docker with the compose plugin, and no
Flutter: the image builds the page.

1. Download the data files of the languages, then install the dependencies of
   both folders into one `.venv` at the root. Without the data files, a
   Croatian sentence fails with `file is not a database`:

   ```bash
   git lfs pull
   uv sync --all-packages
   ```

2. Run the tests. Run them in each folder:

   ```bash
   (cd web && uv run pytest)
   (cd tts && uv run pytest)
   ```

   GitHub Actions runs prek and then these tests on `main` and on each pull
   request, with the heavy models. It also builds the two images.

3. Build the page, then start it at <http://localhost:8000/>, with no login.
   "Running locally" in `web/README.md` has the Flutter version:

   ```bash
   (cd web/app && flutter build web --wasm --no-web-resources-cdn --base-href /static/)
   (cd web && DATA_ROOT=../.data uv run uvicorn tlhelper.app:app --port 8000 --no-access-log)
   ```

4. Or start all the services from the root. Read "Running locally" in
   `web/README.md` first, for the keys in `.env`:

   ```bash
   cp example.env .env
   docker compose up --build
   ```

   To use with podman, use
   `podman-compose -f podman-compose.yaml up --build --force-recreate`.
   See "With podman" in `web/README.md`.

5. Lint and format with [prek](https://github.com/j178/prek):

   ```bash
   prek run --all-files
   ```

The two Dockerfiles use the root as the build context, because they need the
root `pyproject.toml` and `uv.lock`. To deploy `web` to Fly.io, copy
`web/example.fly.toml` to `web/fly.toml` and set your own app name. Then run
this from the root:

```bash
fly deploy . --config web/fly.toml --dockerfile web/Dockerfile --ha=false
```

A plain `fly deploy` in `web/` fails with `"/web/app": not found`, because
it uses `web/` as the build context.

After a change to a `pyproject.toml`, run `uv lock` at the root.
