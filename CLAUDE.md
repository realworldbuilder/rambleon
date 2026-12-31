# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Rambleon

Rambleon is a **personal memory layer for World of Warcraft, built for roleplayers**. You play; it quietly
remembers where you went, what you did and, since 2026-10-21, what was said in character around you; at the end of
the night it hands you a permanent record: a timeline, the night's scenes as a script, a factual log, a story page,
and an AI-written chapter you can read in game and paste anywhere. Strava for Azeroth, written like a field journal,
with the dialogue kept.

Owner: William Hussey. First character: **Rambleon Birdsong**, Night Elf Hunter (male), World of Warcraft: Forever beta.
Goal: something to *offer* other players (free, open), not primarily something to sell.

## What Rambleon is NOT

- not a DPS meter, not a combat assistant, not a rotation helper
- not a leveling guide or quest helper: no advice, no optimal route, no help in game. Your own path, retold
  (`ramble guide`), is memory, not guidance.
- not a general WoW database
- not automation of any kind (no movement, no ability use, no interaction with other players)

## The one question

Before adding a feature or recording an event: **"Will this help the player remember their adventure?"**
If it would not be interesting to read six months later, it does not belong. Memories, not telemetry.
The player's own words (`/ramble note`) always outrank anything the API can tell us.

## How it works (current, 2026-10-08, release 0.5.0)

```
WoW: Forever → Rambleon AddOn (Lua) → SavedVariables (written on logout and /reload)
             → ramble watch (Mac, launchd service) → archive/ (immutable raw + normalized JSON)
             → nights (a chapter = one evening) → Markdown log, AI journal, HTML story page
             → Chapters.lua published back into the AddOn → /ramble chapters in game
```

- **The log just runs.** There is no "end" button. Logging out is the save. `/ramble save` is an optional flush.
- **Pictures**: the AddOn calls `Screenshot()` at level ups, `/ramble mark`, the first visit to a new zone, deaths, new mounts and
  epic finds, with the UI faded for a blink (`/ramble shots on|off`, `/ramble shots clean on|off`). The `SCREENSHOT` event carries the reason; the companion pairs the file, captions it, copies it
  into `archive/screenshots/`, and the story page shows a hero picture plus the rest on the timeline.
- **Sharing is manual by default**: `ramble share tonight` copies the page and web-sized pictures into `site/example`,
  commits and pushes after asking. A Mac can opt in to automatic sharing with `[share] auto = true` in the gitignored
  `rambleon.local.toml`: then every finished chapter is pushed by the watcher. Nothing else publishes.
- **X**: `ramble post tonight` tells a night on X (asks first): title, the writer's `---POST---` line, hero picture;
  `--style thread` posts the whole chapter. Keys of the player's own X developer app live in the macOS Keychain
  (`ramble x login`; OAuth 1.0a, stdlib only, pay-per-use API, a link in a post costs ~13× more so `link` is off by
  default). `[x] auto = true` in `rambleon.local.toml`: the watcher's `AutoPoster` posts a night once it is over, its
  chapter covers the last session, it has been quiet for `delay` minutes and (for tonight's) the player is not in the world.
  `archive/posts/x.json` is the ledger: a night is never posted twice. No post has gone out yet: the first live try
  (10-01) was refused because the developer app was not attached to a project.
- **A chapter is a night**: every session of one evening (5 a.m. cutoff) stitched together in `nights.py`.
  Reloads and relogs are continuity, not breaks (the AddOn resumes a session seen < 10 min ago).
- **Finalization**: the watcher writes the chapter the moment the player leaves (WoW quit, or `Logs/Client.log`
  shows a logout after the last save), ten minutes after the last write as fallback, or at once after `/ramble save`.
  Then the steps of `pipeline.STEPS`, each guarded so one failure never skips the rest: late screenshots → Markdown
  log → AI journal (if the Claude CLI is logged in; the prompt always) → route guide (facts always; prose only when a
  night is new to it) → story page → index → publish to the game → share (only with `[share] auto`) → macOS notification.
  A marker in `exports/finished/` says a night is done; a watcher that was down or crashed finishes what it owes when
  it starts (nights of the last two days), and `ramble finish [tonight|date]` does the same by hand.
- **The season page**: one page per character, `exports/html/season-<slug>.html`, from every night at once: time per
  level (the slow and the fast one), firsts in order, deaths by place and by what did it, the enemies that fell most,
  where the hours went, when the player plays, company, every chapter in a row. A sentence per section written from
  its numbers; an empty section is left out; no AI. `season.py`, the `season` step, `ramble season`. The shape is
  JourneyTracker's recap; what it leaves out on purpose (rankings, jokes, telemetry) is in `docs/roadmap.md`.
- **The roleplay** (unreleased, 2026-10-21, `Roleplay.lua`): every `/say`, `/emote` and `/yell` within earshot and
  the player's own lines are a `CHAT` event (`channel`, `speaker`, `surname`, `text`, `self`, `ooc`), word for
  word; group chat only after `/ramble rp party on`; whispers, guild, trade and numbered channels never. The Mac
  gathers the lines into **scenes** (`scenes.py`: one zone, no five-minute silence; told when the player or a
  companion spoke, or strangers held a three-line two-voice conversation) and shows them as a script on the story
  page, in the log and in the writer's prompt, with one marker per scene on the Journey. `CHAT` is `timeline=False`:
  the lines never appear as moments. Rule 4 of `prompts/journal.md` governs dialogue. Unverified in game: the
  argument shapes of the chat events on Forever (sender format, the guid in slot 12), see `docs/progress.md`.
- **What killed you** (0.5.0, `Capture.lua`): a DEATH says the creature you were fighting (level, rare/elite), a fall,
  drowning, fatigue or another player (class only, never a name); older nights say nothing. Also new: hearthstone
  used, flights, flight paths, discoveries, spells learned, boat rides, the level's cause and gold on hand; and the
  zone map overrides a building's name given as the zone. All unverified in game as of 10-08 (`docs/progress.md`).
- **Route guide**: one page per character, `exports/html/guide-<slug>.html`, linked from every story page and the index,
  and copied by `ramble share`. `guide.py` cuts the nights into zone stretches (a visit stands alone when a quest was
  turned in, a level reached, a death or a note happened there, or 20+ minutes with something done; anything else folds
  into its neighbour as "passing through"; stretches span nights) and lists what was picked up, turned in, first fought,
  looted, where the deaths were, and the player's notes. A **mode** is the prompt that says what to write from those facts:
  `prompts/guides/route.md` (default, for another player), `season.md` (the story so far, for the player), or
  `--mode /your/file.md`. `RAMBLEON_GUIDE_MODE` or `[guide] mode = "..."` in `rambleon.local.toml` sets the watcher's.
  Sidecar `exports/guide/<slug>-<mode>.json` remembers which nights the prose covers.
- **Voices**: `companion/src/rambleon/prompts/voices/*.md`. Default `golden` (warm, close third person, Christie
  Golden-like); `field-journal` (dry, observational). `--voice` (a name or a path to a .md), `RAMBLEON_VOICE`,
  `[journal] voice`, `ramble voices`.
- **The player's own prompts**: `<home>/prompts/` (`~/Rambleon/prompts/`, or the checkout's gitignored `prompts/`):
  `voices/*.md`, `guides/*.md`, `journal.md` (replaces the chapter rules), `theme.css` (added to every page).
  Theirs win over bundled files of the same name. `prompts.py`.
- **Local settings**: `rambleon.local.toml` (gitignored; `~/Rambleon/` for a package install). `config.py` reads it
  into a typed `Config`; unknown keys and bad values are warnings, broken TOML is said out loud, `ramble config`
  prints what is in effect. `[characters."slug"]` overrides character fields for sessions recorded before the AddOn
  captured them (e.g. gender); `[people."Name"] note = "..."` gives the writer your own words about a companion;
  `[journal] voice / model`, `[guide] mode`, `[share] auto`, `[x] ...`.
- **Memory between chapters**: `memory.py` builds what the writer may remember (last three chapters as facts, the
  previous chapter's text, each companion's history) from earlier nights and their journal sidecars. Rule 6 in
  `prompts/journal.md` says how it may be used: continue the story, never retell it.

## Layout

- `addon/Rambleon/` — the AddOn. `Rambleon_Camelot.toc` (Forever, Interface 16001) + `Rambleon.toc` fallback.
  `EventTypes.lua` (every event type: its line in the log, its counter), `Session.lua` (DB, settings, the session,
  recorders, screenshots), `Capture.lua` (what the client says around an event: the target cache, death attribution,
  falling, breath bars, system lines, the taxi hook, docks), `Roleplay.lua` (the chat channels read as roleplay:
  speaker split, OOC, the cap), `Events.lua` (game event → handler), `Journal.lua`,
  `UI.lua`, `Commands.lua` (`ns.COMMANDS`), `Host.lua` (how Forever Guide shows the journal in its own panel).
  `Chapters.lua` is generated by the companion and gitignored. `Bindings.xml` is loaded by name; never list it in a TOC.
- `addon/tests/` — Lua 5.5 stub + `run.lua`: a scripted session that also emits the parser fixture.
- `companion/` — Python ≥ 3.11, uv, typer. `src/rambleon/`: `paths` (find WoW/WTF), `luaparse` (safe SV parser),
  `normalize`, `archive`, `watch` (+ `Finalizer`), `wowstate` (logout detection), `nights`, `export`, `summarize`,
  `publish` (Chapters.lua, story page, index), `service` (launchd), `notify`, `config`, `doctor`, `install`, `cli`,
  `model` (schema constants), `screenshots` (pairs files with SCREENSHOT events, captions), `share` (GitHub Pages),
  `memory` (what earlier chapters lend the prompt), `guide` (the route guide: stretches, modes, page),
  `season` (the season page: level times, zone times, deaths, firsts, hours, people; facts only),
  `scenes` (the roleplay: CHAT lines into scenes, which to tell, the script for the log, the prompt and the page),
  `xpost` (X: keys, signing, composing the post or thread, ledger, the watcher's auto-post),
  `events` (every event type: describe, guide role, stitching; twin of `EventTypes.lua`),
  `pipeline` (the after-night steps, the finish marker, what is unfinished), `pages` (the HTML shell, top bar, CSS
  from `assets/*.css`), `prompts` (bundled and the player's own voices, modes, rules, theme).
- The companion wheel **bundles the AddOn** via an explicit per-file `force-include` list in `companion/pyproject.toml`.
  Adding a file to `addon/Rambleon/` means adding it there too, or `uv tool install` users get a broken AddOn.
  Without a checkout, `install.py` seeds `~/Rambleon/addon/Rambleon` from the bundled copy.
- `archive/` — **source of truth**, gitignored. Raw snapshots never edited; normalized sessions never shrink.
- `exports/` — regenerable, gitignored: `markdown/`, `prompts/`, `journal/` (sidecars), `guide/` (guide sidecars), `html/`, `social/`.
- `site/` — GitHub Pages (`.github/workflows/pages.yml`): landing page + `example/`, a committed snapshot of
  Rambleon Birdsong's story pages. Refresh with `ramble share`; pushing makes the journal public.
- `docs/` — `extending.md` (how to add an event type, an output step, a voice), `environment.md` (this Mac),
  `addon-api.md` (Forever facts + the SV bug), `data-model.md`, `progress.md` (running log; read "To verify in game"
  at the top first), `roadmap.md` (product plan). `CONTRIBUTING.md` at the root.

## What we know about the Forever client (verified in game)

- Mainline 12.x UI codebase, version 1.60.1, builds 69913 → 70009. `WOW_PROJECT_ID` = 1. Surnames, no realms;
  realm `"Classic Beta PvE"`, WTF folder `70/Rambleon-Birdsong`. **The name API changed with build 70009** (2026-09-24):
  before, `UnitName("player")` → `"Rambleon Birdsong"` and `UnitFullName` → `"Rambleon Birdsong", "ClassicBetaPvE"`;
  now `UnitName` → `"Rambleon"` and `UnitFullName` → `"Rambleon", "Birdsong"`. Both sides derive one `displayName`
  (`ns.ComposeDisplayName` / `normalize.display_name`) and the game matches chapters by GUID, never by name alone.
- `C_UI.Reload()` works from a popup button. `QUEST_TURNED_IN` fires with questID. No event registration failed.
- The SavedVariables bug: files are written but not restored on **cold start**; on this Mac they *were* restored
  across `/reload`. Design assumes nothing: the Mac owns history.
- `UnitLevel` at logout can be stale; end level is derived from event levels on both sides.
- Kills come from the "X dies, you gain N experience." chat line (no combat log). Loot from the chat loot line
  (uncommon+ only; the link uses the named colour `|cnIQ2:`). `Screenshot()` and file pairing work (nightly since 09-23),
  LOOT since 10-02.
- Unverified in game as of 10-08 (0.4.0 and 0.5.0; the list is at the top of `docs/progress.md`): `QUEST_REMOVED` →
  abandoned quests, `HEARTHSTONE_BOUND`, `ENCOUNTER_END` → boss kills, `INSTANCE_EXIT` through a loading screen,
  the welcome popup, the Pictures row; and everything 0.5.0 captures. `EQUIP` has never appeared in the archive.
- From JourneyTracker's probe (not ours): hostile units' name, level and classification are readable in combat; your
  own health and power are secret; `GetZoneText` returns a building's name inside some buildings; registering the
  combat log is a blocked action pcall cannot catch. The list is in `docs/addon-api.md`.

## Coding rules

**AddOn (Lua 5.1 syntax, retail 12.x-style API):**
- Register events only via `ns.SafeRegister` (pcall). Unknown events throw on this client.
- Everything under `RambleonDB` must be a string, number, boolean or table of those. Route values through
  `ns.Clean` / `ns.CleanString`; never store Secret Values.
- No combat log, no protected APIs, no automation. If Blizzard hides something, accept it.
- Store view state in `ns`/`UI` tables, never as ad-hoc fields on frames.
- Chat stays quiet: one login line. Debug output only behind `/ramble debug on`.
- Never call `ReloadUI` without the user confirming via the `/ramble save` popup.
- Lists of client globals (`COMBATLOG_XPGAIN_*`, `LOOT_ITEM_*`) can contain nils: never `ipairs` over them directly.
- A new event type is one entry in `EventTypes.lua`, one `ns.AddEvent` call, one line in `addon/tests/run.lua` and its
  twin in the companion's `events.py`; tests fail if the two sides disagree, including on the describe line
  (`run.lua` writes `Rambleon_simulated.describe.json`; a counter also goes in `model.COUNTER_KEYS` and the count
  asserted in `run.lua`). Unit reads go through `ns.Clean`, booleans through `ns.SafeBool`; other players by class only. A new slash command is one entry in
  `ns.COMMANDS`; a new setting one line in `DEFAULTS` (`Session.lua`), read with `ns.GetSetting`.
- Tests that need more clock time, marks or sessions go after the fixture is written in `run.lua`: the companion's
  tests count on that evening (two sessions, six minutes).

**Companion:**
- Never execute SavedVariables as Lua; use `luaparse.py`. Raw snapshot first, parse second. Atomic writes.
- Merge by session id; never shrink or delete. `ramble reprocess` rebuilds normalized data from raw after upgrades.
- AI is optional: `ramble summarize` must always write the prompt file. The Claude CLI runs with `--tools ""`,
  no session persistence, an empty cwd and a writer's system prompt; never `--bare` (it bypasses the keychain login).
- Printed WTF paths go through `Paths.redact()`.
- Restart the watcher after changing companion code (`ramble service install` again); a running process keeps old modules.
- A new output after a night is a `Step` in `pipeline.STEPS`, never another line in `cli.py`. Anything that leaves the
  Mac runs unattended only when `rambleon.local.toml` opted in. A new setting is a dataclass field and a rule in
  `config.SECTIONS`. A new page is a body inside `pages.shell`.
- Commands are declared with `@command(app)`: expected failures become one red line and exit 1 (`RAMBLEON_DEBUG=1`
  for the traceback). Tests run with their own `RAMBLEON_HOME`, in UTC, with no notification, Claude CLI or X keys
  (`tests/conftest.py`); never point a manual test at the checkout as home while its config has `auto = true`.

**Journal writing:** only what was recorded. Names of people, quest-givers and places only from the evidence.
Feelings only as reactions to recorded events. Pronouns from the recorded gender, else name/they. Rules in
`prompts/journal.md`; voice in `prompts/voices/`.

## Dev loop

```
edit addon/Rambleon/*.lua or companion/src/rambleon/*.py
scripts/test                    # luac -p, simulated session, pytest (same as CI, macos-latest)
scripts/test -k nights          # extra args go to pytest (single test: -k name, or tests/test_x.py::test_y)
/reload in WoW                  # AddOn is symlinked; new files need a restart of WoW only when added to the TOC
ramble service install          # restart the background watcher after companion changes
/ramble debug                   # paste output + any Lua errors back here
ramble share tonight            # copy the page + pictures into site/example, commit, push (asks first)
```

`/console scriptErrors 1` shows Lua errors in game. `scripts/bootstrap` sets up uv and `ramble` from scratch.
CI (`.github/workflows/ci.yml`) runs `scripts/test`, builds the wheel and zips the AddOn (not for pushes that only
touch `site/`); a `v*` tag makes a GitHub release with both. Record user-facing changes in `CHANGELOG.md`. A release
bumps the version in four places that tests keep equal (`companion/pyproject.toml`, `rambleon/__init__.py`, both TOCs),
gives the CHANGELOG a `## <version>` heading and updates the pinned `@v<version>` install lines (README, companion
README, `docs/invite-prompt.md`, `site/index.html`); push, wait for green CI, then tag.

## Command cheat sheet

In game: `/ramble` · `status` · `note <text>` · `mark` · `shots [on|off]` · `rp [on|off]` · `rp party on|off` · `chapters` · `save` · `debug [on|off]` · `dump` · `help`.
Keybindings under AddOns: Open Adventure Log, Mark Moment.

Mac: `ramble setup [--no-ai]` · `doctor [--fix] [--check-ai]` · `config` · `version` · `uninstall` · `install [--copy]` · `service install|uninstall|status` · `watch [--no-ai] [--no-auto] [--voice]`
· `ingest` · `reprocess` · `status` · `sessions` · `nights` · `show latest` · `export tonight|YYYY-MM-DD|--all`
· `finish [tonight|date] [--no-ai] [--voice] [--model] [--share]` · `summarize tonight [--voice] [--no-ai]` · `page tonight` · `publish` · `share [tonight|date|--all] [--yes] [--dry-run]` · `voices`
· `post [tonight|date] [--style post|thread] [--link] [--no-picture] [--yes] [--dry-run] [--force]` · `x login|logout|status`
· `catchup [tonight|date] [--copy]` · `guide [slug|latest] [--no-ai] [--voice] [--mode route|season|file.md] [--list] [--open]`
· `season [slug|latest] [--open]`.

## Where this is going

See `docs/roadmap.md`. Short version: it installs in one command and has a base to build on (0.4.0); next, make the
chapter good enough to paste unedited, then memory over time (timeline, people, weekly recaps, map), each a new
pipeline step. Free and open; the
player's data never leaves the Mac unless they run the AI step, and even then only the prompt does.
