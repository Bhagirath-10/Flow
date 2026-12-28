# TapFlow

Downloads of the newest versions:

- **TapFlow**: [TapFlow.apk](https://github.com/Bhagirath-10/Flow/releases/latest/download/TapFlow.apk)
- **TapFlow Space**: [TapFlow-Space.apk](https://github.com/Bhagirath-10/Flow/releases/download/APK/TapFlow-Space.apk)

Both apps update themselves from here. Only the newest version of each is kept.

## Workflows

Each one starts when its request file in `requests/` changes (or from the Actions tab), and writes how it ended
to the branch [`status`](https://github.com/Bhagirath-10/Flow/tree/status). Nothing private (code, logs, user data)
is printed or kept in this repository.

| Workflow | Request | Does |
|---|---|---|
| `release` | `requests/release.txt` | builds, signs and checks TapFlow or TapFlow Space, publishes it here, moves the version before to the private archive |
| `logic` | `requests/logic.txt` | builds, signs and checks the logic pack, uploads it to the game server |
| `deploy` | `requests/deploy.txt` (and every 15 minutes) | asks the game server to deploy its newest code |
| `logs` | `requests/logs.txt` (and every 6 hours) | fetches the phones' run logs into the private logs store |
| `check` | `requests/check.txt` | which secrets are set and what the tokens reach |
| `test` | `requests/test.txt` | tries the phone app for real on a test Android (Dragon Tiger, Rummy), with test builds that charge nothing |
