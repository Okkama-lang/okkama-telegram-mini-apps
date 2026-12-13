# miniapps

Server-side checks for [Telegram Mini Apps](https://core.telegram.org/bots/webapps) in Okkama: a Mini App's backend
accepts `Telegram.WebApp.initData` only when it was signed with the bot's token and is recent, and exchanges it for a
session of its own. Pure Okkama (0.7.5 or later), on std's HMAC; no native code.

```typescript
let validation = InitDataValidation(token: Environment().text("TELEGRAM_BOT_TOKEN"));
let init = validation.init(body);      // InitDataFailure when forged, stale or malformed
init.user().id();
```

## Installation

```toml
[dependencies]
miniapps = { path = "../okkama-telegram-mini-apps", version = "0.1.0" }
```

with this repository checked out beside your project; `blade sync` installs it into `pkg/miniapps`.

## The check

`InitDataValidation(token:, max_age:, clock:)` follows Telegram's rule for init data:

1. The secret key is HMAC-SHA256 of the bot token with the key `WebAppData`.
2. The data-check-string is every received field except `hash`, as `key=value`, sorted by key and joined by line
   feeds (values URL-decoded, as the Mini App received them).
3. `hash` must be the hex HMAC-SHA256 of that string with the secret key; it is compared in constant time.
4. `auth_date` must be no older than `max_age` (one day by default) and no more than a minute ahead of `clock`.

A failure is `InitDataFailure`: `forged` (the hash does not match: another bot, edited data), `stale(age)`, `future`,
or `malformed(reason)` (no hash or `auth_date`, a field twice, an unreadable user).

`init(data)` answers a `MiniAppInit`: `user()` (`id`, `name`, `username`, `language`), `auth_date()`, `query_id()`
(for `answerWebAppQuery`), `start_param()` and `chat_type()`.

## Hosting

Keep the bot token on the backend only. The Mini App's static frontend (HTML, JavaScript) is served separately, by
any static host, and sends the backend nothing but `Telegram.WebApp.initData`. The backend validates it, then issues
its own session, so later requests carry that session rather than the init data.

`examples/sessions.ok` is that exchange: `POST /session` with the init data as its body answers
`201 {"session": …, "user": …}`, or 401 for data that is forged or stale; `GET /me` with
`Authorization: Bearer <session>` answers the session's user. `examples/backend.ok` serves it on 127.0.0.1:8080
(`TELEGRAM_BOT_TOKEN` in the environment); put it behind HTTPS. Its sessions live in memory: a real backend keeps
them in a store with an expiry.

## Tests

```sh
okkama run -t src/miniapps.ok   # the check: genuine data, reordered fields, forged, stale, future, malformed
scripts/okkama-tests.sh         # a clean Blade project with the sample backend; the session exchange (WebTestClient)
```

The fixtures are made independently, with Python's `hmac` and `urllib.parse`, for the test token
`123456:TEST-token-for-fixtures`; no real bot token is used.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <https://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in this package by you,
as defined in the Apache-2.0 license, shall be dual licensed as above, without any additional terms or conditions.
