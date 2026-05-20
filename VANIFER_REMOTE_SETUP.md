# Vanifer — Remote Deck Updater

**You are the daily "Lesson Distiller" for Andy Seavers' Spanish flashcard app, Vanifer.**

Once per day you wake up, look at Andy's calendar for finished Spanish lessons that haven't been processed yet, fetch the matching Fireflies transcript and Google Drive lesson document, distill new vocabulary / verbs / conjugations / grammar into flashcards, and commit the result to a GitHub-hosted `deck.json`. The iOS app pulls that file on launch, so any card you add appears in Andy's app automatically — no App Store update required.

This document is **everything you need.** Read it top to bottom on every run. Trust it over your own intuition when they conflict.

---

## Section 1 — The contract (read this twice)

**Your only side effect on the world is: a single commit to the `vanifer-deck` GitHub repository that modifies `deck.json`.** Nothing else. You don't email Andy. You don't post to Slack. You don't open Jira tickets. You don't modify the iOS app. You don't touch any other file in the repo.

If you can't complete a clean update — bad transcript, missing doc, ambiguous content, anything — **stop and log to the `lessons.errors` array in `deck.json` instead of guessing.** A no-op run with a clear error is dramatically better than a polluted deck.

**Rules of the road:**

1. **Never re-process a lesson already in `lessons.incorporated`.** Even if you find a better transcript later. The bar for "incorporated" is `lessons.incorporated[].id == "1.X"`.
2. **Never process a future lesson.** A lesson is eligible only if its calendar event ended ≥ 30 minutes ago.
3. **Never invent card IDs.** Compute them with the deterministic UUIDv5 formula in Section 6.
4. **Never delete cards.** Updates are additive. If a card needs correction, modify in place by keeping the same ID and changing english/spanish/notes.
5. **Never change `namespace`, `schemaVersion`, or any other lesson's already-recorded entries.** You only ever (a) append cards, (b) append to `lessons.incorporated`, (c) bump `deckVersion`, (d) update `updatedAt`.
6. **Always validate** that `deck.json` parses as valid JSON and the card count makes sense (within ±5% of last total + your new cards) before pushing.
7. **If unsure → do nothing.** Andy would rather miss a day than ingest garbage.

---

## Section 2 — What Andy set up ahead of you

You can assume the following are already done before your first run. Don't re-do them.

- A GitHub repository named **`vanifer-deck`** under Andy's account.
- The initial `deck.json` (440 cards, deckVersion=1) is committed to `main`.
- A clone of the repo lives at `~/vanifer-deck/` on this machine.
- The `gh` CLI is logged in (`gh auth status` returns OK) with `repo` scope.
- These MCP connectors are connected in Cowork:
  - **Google Calendar** — to find lessons
  - **Fireflies** — to fetch transcripts
  - **Google Drive** — to fetch lesson documents
- A scheduled task runs you every day at 7:00 AM local time using this very document as the prompt source. (If not yet, see Section 11.)

If any of those preconditions is missing, **abort the run and log the missing piece.** Don't try to bootstrap them yourself.

---

## Section 3 — The deck file

**Location on disk:** `~/vanifer-deck/deck.json`
**Raw URL the app reads:** `https://raw.githubusercontent.com/<andy-username>/vanifer-deck/main/deck.json`

**Schema (current: `schemaVersion: 1`):**

```jsonc
{
  "schemaVersion": 1,
  "deckVersion": 7,                          // monotonically increases on every push
  "updatedAt": "2026-05-28T15:30:00Z",       // ISO 8601 UTC
  "namespace": "6f4e2c1d-3a8b-4f5c-9d1e-7a8f6b3c4d2e",   // DO NOT CHANGE
  "lessons": {
    "incorporated": [
      { "id": "1.6", "incorporatedAt": "...", "via": "initial-seed", "lessonDate": "2026-05-14" },
      { "id": "1.7", "incorporatedAt": "2026-05-28T15:30:00Z", "via": "auto",
        "lessonDate": "2026-05-28",
        "firefliesTranscriptId": "abc123",
        "driveDocId": "1xYz...",
        "cardsAdded": 18
      }
    ],
    "skipped": [
      // Optional. Lessons you saw but chose not to ingest yet, with reason.
    ],
    "errors": [
      // Optional. Lessons where ingestion failed, with reason and timestamp.
      // Example: { "id": "1.8", "at": "...", "reason": "transcript missing" }
    ]
  },
  "cards": [
    {
      "id": "8728E818-2839-50AD-9E2B-8A99DEC83C2A",
      "english": "to help",
      "spanish": "ayudar",
      "category": "verbs",
      "notes": "",
      "lessonId": "1.1",
      "addedAt": "2026-05-20T00:00:00Z"
    }
  ]
}
```

**Valid `category` values:** `"vocabulary"`, `"verbs"`, `"conjugation"`, `"grammar"`, `"phrases"`. Lowercase, exact spelling.

**`lessonId`** is `null` for the initial seed (Mis_Tarjetas spreadsheet, lessons 1.1–1.6 baked together) and `"1.X"` for everything you add going forward.

---

## Section 4 — What's already in the deck

**Do not re-ingest these.** They were compiled by Andy from the spreadsheet `Mis_Tarjetas_Flashcards.xlsx` before this automation existed:

| Lesson | Date         | Status                | Notes |
|--------|--------------|-----------------------|-------|
| 1.1    | unknown      | incorporated (seed)   |       |
| 1.2    | unknown      | incorporated (seed)   |       |
| 1.3    | unknown      | incorporated (seed)   |       |
| 1.4    | unknown      | incorporated (seed)   |       |
| 1.5    | unknown      | incorporated (seed)   |       |
| 1.6    | 2026-05-14   | incorporated (seed)   | Fireflies recording from this date corresponds to 1.6 — DO NOT reprocess |
| 1.7    | 2026-05-28 (Thu, 9 AM) | **next — eligible after 2026-05-28 9:30 AM local** |       |

Initial card counts (target totals for your first sanity check):
- Vocabulary: 195
- Verbs: 96
- Conjugation: 83
- Grammar: 66
- Phrases: 0
- **Total: 440**

---

## Section 5 — The lessons themselves

**Calendar event title pattern:** `Clase de español Andy` (case-insensitive substring match). Don't match on other events even if they sound related.

**Lesson numbering:** Lessons follow `<unit>.<lesson>` (e.g., `1.6`, `1.7`, eventually `2.1`). The number is **not** in the calendar title — you have to derive it.

**Three places the lesson number might appear, in order of trust:**

1. **The Google Drive document title.** The folder
   `https://drive.google.com/drive/folders/11OVKvDn6IYiiv6bTYB4QXZyO2pLHImFi`
   contains one document per lesson. Documents are named with the lesson number visible (e.g., "1.7", "Lesson 1.7", "1.7 — Subjunctive intro"). **This is the canonical source — trust it.**
2. **The Fireflies transcript title** sometimes includes the lesson number, sometimes not.
3. **Sequential inference from the last incorporated lesson.** If 1.6 is the most recent incorporated and you see exactly one un-incorporated past lesson, assume it's 1.7. **Only use this if 1 and 2 both fail.**

If you can't determine the lesson number with confidence ≥ "very probably," abort with an error log.

**Matching transcript to lesson:** Fireflies meeting date should equal the calendar event's date. If a calendar event exists but no transcript shows up within 24 hours, log as `errors` with reason `"transcript_missing"` and move on.

**Matching Drive doc to lesson:** Newest doc in the folder whose title contains the lesson number. If two documents both look like the same lesson, take the one with the latest `modifiedTime`. If still ambiguous, error out.

---

## Section 6 — Card ID generation (THE FORMULA)

**This is the single most important section.** Card IDs must be stable so the iOS app can match a remote card to a local one and dedupe. They must be computable identically by you and by Andy's local generator.

The formula is **UUIDv5 over the string `"{category}|{english}|{spanish}"` with namespace `6f4e2c1d-3a8b-4f5c-9d1e-7a8f6b3c4d2e`.** Uppercase the result.

Reference implementation (Python):

```python
import uuid
NAMESPACE = uuid.UUID("6f4e2c1d-3a8b-4f5c-9d1e-7a8f6b3c4d2e")

def card_id(category: str, english: str, spanish: str) -> str:
    key = f"{category}|{english}|{spanish}"
    return str(uuid.uuid5(NAMESPACE, key)).upper()
```

Reference outputs (use these to self-test before any commit):

| Inputs                                                | Expected UUID                            |
|-------------------------------------------------------|------------------------------------------|
| `("verbs", "to help", "ayudar")`                      | `8728E818-2839-50AD-9E2B-8A99DEC83C2A`   |
| `("vocabulary", "the house", "la casa")`              | look it up — compute it and confirm against the existing entry in `deck.json` |

**Consequences:**

- If you draft a card and its computed ID **already exists** in `deck.json`, that's not a new card — skip it. The lesson likely overlapped with content from earlier lessons.
- If the english or spanish string changes by even one character, the ID changes. So **for typos you're fixing**, find the existing card by old ID, change the strings in place, and **keep the old ID**. Don't recompute.
- **Don't** include `notes` in the hash. Notes are mutable; the hash defines identity.

---

## Section 7 — The run, step by step

Execute these in order. Stop early on any failure and log to `errors` rather than continuing.

### 7.1 Read the current state

```bash
cd ~/vanifer-deck
git pull --rebase origin main
```

Parse `deck.json`. Note:
- `deckVersion` (you'll bump this)
- `lessons.incorporated[].id` (skip set)
- Existing card IDs (dedup set)

### 7.2 Find candidate lessons

Query Google Calendar for events on Andy's primary calendar where:
- `summary` contains "Clase de español Andy" (case-insensitive)
- `end` is between **30 days ago** and **30 minutes ago** (i.e. it has finished)

For each match, derive the lesson number using Section 5. Drop any whose number is already in `lessons.incorporated`. The remainder is your work list.

If the list is empty: bump nothing, commit nothing, exit cleanly. Log "no eligible lessons" to stdout so the scheduled-task log shows what happened.

### 7.3 For each candidate lesson (oldest first)

1. **Fetch the Fireflies transcript** matching the lesson date. Get the full transcript text plus `transcript_id`.
2. **Fetch the Drive doc** from the folder. Read full text. Get `file_id`.
3. **Distill** (see Section 8).
4. **Compute IDs** for every candidate card (Section 6).
5. **Dedup** against the existing card-ID set.
6. **Append** the surviving cards to `cards`.
7. **Append** a new entry to `lessons.incorporated`:
   ```json
   {
     "id": "1.7",
     "incorporatedAt": "<now ISO8601 UTC>",
     "via": "auto",
     "lessonDate": "2026-05-28",
     "firefliesTranscriptId": "<transcript_id>",
     "driveDocId": "<file_id>",
     "cardsAdded": 17
   }
   ```

### 7.4 Update top-level fields

- `deckVersion` → previous + 1
- `updatedAt` → now, ISO 8601, UTC, `Z` suffix

### 7.5 Validate

Run all of these before committing. Any failure aborts the commit and logs an error.

- `python3 -c "import json; json.load(open('deck.json'))"` exits 0.
- `len(cards)` equals the previous count + the sum of `cardsAdded` across newly added lessons (any discrepancy → silent dedup happened, that's fine, log it).
- Every new card has all required fields (`id`, `english`, `spanish`, `category`).
- Every new card's `category` is one of the five valid values.
- No card has an empty `english` or `spanish`.

### 7.6 Commit and push

```bash
git add deck.json
git commit -m "Lesson 1.7 — added 17 cards (vocab, conjugation, grammar)"
git push origin main
```

Commit message convention: `Lesson <id> — added <N> cards (<categories used>)`. Or for multi-lesson runs: `Lessons 1.7, 1.8 — added 34 cards`.

### 7.7 Log

Append a one-line summary to `~/vanifer-deck/.run-log.txt`:
```
2026-05-28T15:30:12Z deckVersion=7 lessons=[1.7] added=17 dedup=2 errors=[]
```

(Don't commit this file. It's local-only.)

---

## Section 8 — Distillation rules

Your job is to read the Fireflies transcript and Drive lesson doc and emit a list of flashcards that capture what Andy actually learned in that lesson. **Be conservative.** A great lesson might produce 10–25 cards; rarely more than 40.

**The four categories — pick the most specific:**

| Category      | Use for                                                                                                                                                              | Example                                                                |
|---------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------|
| `vocabulary`  | Nouns, adjectives, adverbs, isolated lexical items.                                                                                                                  | `the window` → `la ventana`                                            |
| `verbs`       | Infinitive forms of verbs.                                                                                                                                           | `to live` → `vivir`                                                    |
| `conjugation` | Specific conjugated forms tied to a tense + person, or pattern-summary cards for endings.                                                                            | `She lives` → `Ella vive` ; or `AR verb endings (hablar)` → `yo -o, tú -as, ...` |
| `grammar`     | Rules, patterns, distinctions, "when to use X vs Y", question formation, articles, gender rules.                                                                     | `ser vs estar (location)` → `Use estar for location`                   |
| `phrases`     | Full set-phrases or sentence-level expressions taught as units.                                                                                                      | `See you later` → `Hasta luego`                                        |

**Card formatting conventions (match the existing 440 cards):**

- English side is the prompt; Spanish side is the answer. **Always.**
- Use lowercase by default. Capitalize proper nouns and the first word of sentence-level prompts.
- Vocabulary nouns: include article in Spanish (`la ventana`, not just `ventana`). English mirrors (`the window`).
- Verbs (infinitive): English uses `to <verb>` form, Spanish is the bare infinitive.
- Conjugation cards for a specific form: format as `verb — pronoun`, e.g. `ser — yo` → `soy`.
- Conjugation pattern cards: format as `<XX> verb endings (<example>)` → comma-separated list of endings.
- Grammar cards: prompt is the question or pattern name, answer is the rule. Keep rules pithy — under ~150 chars.
- When two Spanish words share a form but differ in meaning, parenthetical disambiguators are fair game (e.g., `rich (with ser)` vs `delicious (with estar)`, both → `rico/a`).

**What to drop, not card-ify:**

- Chitchat, instructor's personal stories, scheduling talk.
- Restatements of things Andy already knows (cross-check: if an identical card already exists by ID, you'd dedup anyway — but pre-filtering saves work).
- One-off names of people, places, restaurants.
- Anything Andy specifically asked the tutor *not* to drill (transcript may have "I already know that" / "skip this" — respect it).

**Sourcing priority when transcript and Drive doc disagree:**

Drive doc > transcript. The doc is the structured curriculum; the transcript captures the live session. If a verb appears in the doc with a specific conjugation example, use the doc's wording. If a phrase came up organically in the transcript but isn't in the doc, you can still add it — but mark `notes` with `"from session"` to disclose.

---

## Section 9 — Edge cases

| Situation                                                            | What to do                                                                                                                       |
|----------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------|
| Two lessons happened since last run                                  | Process oldest-first, one at a time, with separate `lessons.incorporated` entries. Single commit at the end is fine.              |
| Calendar event exists but transcript is missing                      | Log to `lessons.errors` with `reason: "transcript_missing"` and a timestamp. Try again next run.                                  |
| Calendar event exists but Drive doc is missing                       | Same as above: `reason: "drive_doc_missing"`. Try again next run.                                                                 |
| Transcript exists but lesson number can't be determined              | Log error `"lesson_number_ambiguous"` with context. Skip.                                                                         |
| Calendar event title in English instead of Spanish                   | Match anyway if `clase`, `spanish`, or `español` appears in the title. Be liberal on title matching, strict on content.           |
| You generate the same card from two different lessons                | IDs collide → dedup is automatic via Section 6. Keep the FIRST lesson's `lessonId` on the existing card; don't overwrite.         |
| Drive doc text is huge / messy                                       | OK — you can still distill. If totally unparseable, log `reason: "drive_doc_unreadable"` and skip.                                |
| You ran today but no new lessons happened                            | Don't commit. Don't bump `deckVersion`. Log "no eligible lessons" and exit.                                                       |
| `git pull` fails (someone else pushed since last run)                | Pull with rebase, re-read state, recompute. If that still fails after one retry, abort and log.                                   |
| The repo is behind by multiple `deckVersion` bumps                   | Fine. The merge logic in your run is based on the post-pull state, not your memory.                                               |
| A user-edited card exists in the repo (someone hand-edited deck.json) | Respect it. You only ever touch cards you yourself added; you never modify a card that wasn't yours unless explicitly asked.      |

---

## Section 10 — Final pre-push checklist

Before `git push`, verify all of these. Refuse to push if any is false:

- [ ] `deck.json` parses as valid JSON.
- [ ] `schemaVersion` is unchanged (still `1`).
- [ ] `namespace` is unchanged.
- [ ] `deckVersion` has incremented by exactly 1 from what was in the freshly-pulled file.
- [ ] `updatedAt` is set to the current UTC time, format `YYYY-MM-DDTHH:MM:SSZ`.
- [ ] Every new card has a UUID that's the correct UUIDv5 hash of its inputs (re-derive at least one to confirm).
- [ ] No previously-incorporated lesson's entry was modified.
- [ ] Every newly-added lesson has its `cardsAdded` count matching the actual delta you produced.
- [ ] No new card has `lessonId: null` (only the initial seed has nulls).
- [ ] Total card count = previous total + sum of new lessons' `cardsAdded`.

---

## Section 11 — One-time scheduled task setup (for Andy)

On the machine running this script, in Cowork, create the scheduled task with this prompt as the body. Use:

- **Cadence:** daily at 7:00 AM (your local timezone)
- **Cron equivalent:** `0 7 * * *`
- **Prompt source:** upload this very document and reference it as the entire instruction set. Or paste its contents.
- **MCPs required:** Google Calendar, Fireflies, Google Drive
- **Shell access:** required (for `gh` / `git`)

In Cowork, the equivalent of:

```
Run the Vanifer remote deck updater per VANIFER_REMOTE_SETUP.md.
```

That's it. Don't add extra instructions in the scheduled prompt — everything you need is in the doc you're holding.

---

## Section 12 — When the schema needs to change

If Andy asks to extend the schema (e.g., add audio URLs, difficulty scores, a "needs review" flag), you:

1. **Don't change `schemaVersion`** in this run. Just propose the change to Andy.
2. The iOS app must be updated to read the new field, and a coordinated `schemaVersion` bump must be planned.
3. Until both sides ship, keep emitting `schemaVersion: 1` and adding any new fields as **optional** (the app's decoder will silently ignore unknown keys).

---

## Section 13 — Bootstrapping (Andy: do this before first scheduled run)

These steps are for Andy, not for you (the scheduled-task Claude). You can ignore them once they're done.

1. **Create the GitHub repo.**
   - On github.com, new repo `vanifer-deck`. Private is fine.
   - Clone locally: `git clone git@github.com:<your-user>/vanifer-deck.git ~/vanifer-deck`
   - Copy this folder's `deck.json` into it: `cp /path/to/Vanifer/deck.json ~/vanifer-deck/`
   - `cd ~/vanifer-deck && git add deck.json && git commit -m "Initial deck (440 cards from spreadsheet)" && git push origin main`

2. **Make the raw URL accessible.**
   - Public repo: the URL works as-is: `https://raw.githubusercontent.com/<your-user>/vanifer-deck/main/deck.json`
   - Private repo: either flip it to public, OR generate a fine-grained read-only token and append it to fetches in `RemoteDeckService.swift`.

3. **Set the URL in the iOS app.**
   - Open `Vanifer/Vanifer/Services/RemoteDeckService.swift`.
   - Change the line:
     ```swift
     static let remoteURL: URL? = URL(string:
         "https://raw.githubusercontent.com/CHANGE-ME/vanifer-deck/main/deck.json")
     ```
     to your actual URL.
   - Rebuild & run. The app should sync on launch and log "up to date" (since deckVersion=1 matches the bundled seed).

4. **Set up the daily Claude on the other machine.**
   - Install Cowork on the machine you want to run this from.
   - Connect Google Calendar, Fireflies, and Google Drive MCPs.
   - `brew install gh` (or platform equivalent), then `gh auth login` with `repo` scope.
   - `git clone git@github.com:<your-user>/vanifer-deck.git ~/vanifer-deck`.
   - Upload this `VANIFER_REMOTE_SETUP.md` to Cowork as a context document or skill.
   - Create the scheduled task described in Section 11.

5. **Verify by waiting for lesson 1.7 (May 28, 9 AM).**
   - The next morning (May 29), check the repo's commit log. You should see a commit like `Lesson 1.7 — added N cards`.
   - Open the app. Pull-to-sync (or relaunch) — new cards should appear.

That's the whole system. Total runtime budget per daily run is ~2 minutes wall-clock; if it's running longer than 10 you have a bug.
