<!-- title: A second reviewer, from another model -->
# A second reviewer, from another model

Claude writes the plan. OpenAI's Codex, running on the same box as its own Unix user, reviews it over as many rounds as it takes. The owner
follows the exchange in the Codex app and decides. **It is optional**: nothing else in this framework depends on it.

## Why a different model

[`advisor-review`](skills.md) already gives a plan a fresh Claude that never saw the reasoning. A model from another vendor adds a reviewer that was
trained differently, so what one misses the other may not. That is the idea; here is the evidence there is.

**One real plan, December 2026.** It had already been through two review rounds by a different Claude model. Codex then raised 14 more serious findings.
Checked one by one in the code, the author accepted 11 in full and 3 in part, and Codex withdrew what was rejected of one of those three. All 4 minor findings
were accepted. Three rounds took 542, 289 and 76 seconds.

**What this does not show.** It is one plan. There was no comparison with a third Claude round, which might have found some of the same things. So: worth
having for plans that are costly to get wrong, not proven as a routine step.

## The rules that make it work

The procedure is the [`codex-review`](../templates/kb-agent-shared/skills/codex-review/SKILL.md) skill. What it rests on:

- **Only when the owner asks**, and before the plan is built, when a finding still costs a paragraph.
- **One author.** Claude writes every version; Codex writes findings, never the plan.
- **Every finding is checked in the files** before it is accepted, and a rejection carries its reason. Two models agreeing proves nothing.
- **It stops when no verified serious finding is open.** After three rounds with one still open, the owner decides.
- **Each round is a file in git**, `v<NN>-<kind>-<author>.md`, on the plan's branch: who said what about which version stays readable afterwards.
- **No answer is never an approval.** The command exits 3 on an error, a timeout or an empty reply.
- **Finished chats leave the list.** When the owner calls the work closed, the agent marks its chat with ✓; after 7 days with no message it is archived, so the owner can
  still look at it or reopen it. The mark in the title is the only register, and no timer runs: the check follows an answer. The owner's own chats are never touched; a fork of an agent's chat counts as the agent's.

For a decision that is not about code, Claude writes its position first and Codex gets the question without it, so that the first two views are
independent. Then they discuss, and the owner gets both.

## How it runs

| Piece | What it does |
|---|---|
| Unix user `codex` | No `sudo`, no access to the other agents' homes, its own GitHub bot. It has no brain repo: one instructions file ([`AGENTS.md`](../templates/infra/scripts/codex/AGENTS.md)) and the reviews in git. |
| `codex-remote.service` | The Codex server the owner's phone and computer connect to. |
| `codex-review` | Sends a message on that server and prints the answer, so every exchange is a chat the owner sees and can join. |
| `codex-update` (daily) | Installs the newest stable Codex release that is at least 3 days old, after its checksum and a test start. If either fails, the version in use stays. If the server is on and does not answer on the new one, it goes back to the previous version, tries to restart it, and tries again the next day. Every failure is a failed unit. |

It is built from Codex's own app server. The command speaks its protocol directly, and part of that protocol is marked experimental: an update can break it.
Then the command answers `NO ANSWER`, not a false approval. The reference deployment uses it with Codex 0.180.0.
This version, with generic names, passes its tests but has not been installed from zero on a new box: expect to adjust something, and report it.

## What you accept by adding it

- **A second vendor reads what Codex reads.** It clones your repos, so their contents go to OpenAI under the terms of the account you sign in with. Check
  those terms, and client agreements, first.
- **One more always-on service**, and a program that updates itself. The server listens on a Unix socket, not on a port; phones reach it through Codex's own remote control.
- **Full access inside its Unix user.** The limit is the user, not a sandbox. "Answer a question without changing files" is an instruction. The reference
  deployment had a read-only mode and removed it: Codex could not fetch the repos or read its own chats.
- **Whoever may call Codex can reach what Codex reaches.** As shipped only the agent with `sudo` can. Think before you add one that reads email or the web:
  a text that misled it could act through Codex, with Codex's GitHub and ChatGPT logins.
- **Any service on the box that trusts local users now has one more.** `codex` can reach `127.0.0.1` like any account.

## Setting it up ⛔ CONFIRM

It creates a user, signs in to a second vendor and starts a daily updater: the owner approves each. You need a ChatGPT plan that includes Codex, and a GitHub bot
with read on the repos Codex should see and write only where it should save reviews. GitHub does not limit that write to a branch: staying off `main` is an instruction,
unless you protect the branch.

1. `sudo adduser --disabled-password --gecos "" codex`, then `sudo chmod 700 /home/codex`. Check that the other agents' homes are closed to it.
2. As `codex`: sign in its GitHub bot (`gh auth login`, `gh auth setup-git`, git name and email) and clone the repos under `~/github/<ORG>/`.
3. In `infra`: fill in the placeholders in `scripts/codex/AGENTS.md`, choose `MODEL` and `EFFORT` in `scripts/codex-review`, push, and run
   `sudo ./scripts/install-host-services`. It installs the pieces because the user exists, and turns none of them on.
4. `sudo codex-update` fetches Codex. Then `sudo -iu codex codex login --device-auth`, and the owner completes the sign-in in a browser.
5. `sudo systemctl enable --now codex-remote.service codex-update.timer`.
6. Phone and computer: `sudo -iu codex codex remote-control pair` prints a short-lived code for the app. On a computer: Settings, Connections, "Control other devices".
   OpenAI documents this for hosts running its desktop app, not for a Linux server; it worked for us from a Mac on 2026-12-31. If that option is missing, the desktop app
   can connect over SSH to the user `codex`. With Tailscale SSH in `check` mode, the app does not show the browser confirmation and hangs when it expires (12 hours by
   default): run `ssh` in a terminal to confirm.
7. Try it: `echo "Which repos can you read?" | codex-review ask`. The answer is printed and the chat appears in the app.

Codex's login lives in `/home/codex/.codex`: it is a secret, and belongs in the encrypted backup with the others ([`secrets.md`](secrets.md)). The chats are in
`sessions/` and `archived_sessions/` there.

The sandboxed modes that can be picked in the app need `bubblewrap`, and on Ubuntu 24.04 an AppArmor profile for it: the package `apparmor-profiles` carries one, as
`/usr/share/apparmor/extra-profiles/bwrap-userns-restrict`. `codex-review` uses no sandbox. Installing the package
is not enough: the profile is off until you copy it into `/etc/apparmor.d/` and load it with `apparmor_parser -r`, and it then applies to every use of `bwrap` on the box.

**Traps.** Do not run `codex remote-control start` while the service is off: it installs a second copy of Codex in the user's home, which nothing here
updates. The daily update restarts the server, and a review in progress then ends with no answer.

**Taking it out.** Turn off the timer and the service, `codex logout` as `codex`, then remove the files in the installer's Codex block, `/opt/codex` and the
user.
