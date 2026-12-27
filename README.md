# persona_flutter_test

Flutter app that manages Persona inquiry templates (`itmpl_…` / `itmplv_…`)
and launches inquiries with the `persona_flutter` SDK.

Each template has a **WebView** switch. When on, the inquiry runs Persona's
[hosted flow](https://docs.withpersona.com/hosted-flow-parameters) in an in-app
WebView instead of the native SDK.

The menu (top right) on the home screen also has **Start from inquiry ID**, which
resumes an existing inquiry (optionally with a session token) without saving it.

**History** in the same menu lists the last 100 inquiry runs on this device
(tap one to copy its inquiry ID). Session tokens are never stored.

## Selecting the persona_flutter SDK source

`pubspec.yaml` depends on the official pub.dev release. To try another source,
use `tool/use_sdk.sh`. It writes a git-ignored `pubspec_overrides.yaml` with a
`dependency_overrides` entry for `persona_flutter`, then runs `flutter pub get`.

| Command | Effect |
| --- | --- |
| `tool/use_sdk.sh pub` | pub.dev, range from `pubspec.yaml` (removes overrides) |
| `tool/use_sdk.sh pub "^4.0.0"` | pub.dev with a specific range |
| `tool/use_sdk.sh git [url] [ref] [path]` | git source; default url `https://github.com/noguxun/persona_flutter`, default branch if no ref |
| `tool/use_sdk.sh local ../persona_flutter` | local checkout via path |
| `tool/use_sdk.sh reset` | remove overrides, back to `pubspec.yaml` |

`pubspec.lock` is committed and reflects the default (pub.dev) source; run
`tool/use_sdk.sh reset` before committing lockfile changes.
