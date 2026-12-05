# TypeJet

A typing race with planes, for phones. Type the word on each obstacle: your plane swings to its lane and shoots it. Miss and you lose a life; chain words and you fly faster, but the obstacles arrive faster too. First to the finish line wins.

- 1 to 6 players: solo, against bots, or online with friends.
- Persian or English words, three difficulties, three race lengths.
- Every phone builds the same course from one seed, so a race is decided by typing alone.
- An in-game keyboard in both layouts, so it works whatever keyboards the phone has.
- Fully drawn graphics (planes, sky that turns from morning to night, obstacles, missiles, explosions). No image files are needed.

## Build

The APK is built by GitHub Actions (`.github/workflows/build.yml`): push to `main`, then download `typejet-apk` from the run. Locally:

```
flutter create --org com.realspy --project-name typejet --platforms=android .
dart run tool/patch_android.dart
flutter pub get
flutter test
flutter run
```

## Online play

Online rooms go through a tiny free Cloudflare Worker in `relay/` (see `relay/README.md`). Deploy it, then put its `wss://...` address in `lib/core/relay_config.dart` (`kRelayUrl`) or in Settings. The relay only forwards small JSON messages between the phones of one room.

## How a race works

`lib/game/engine.dart` is the whole game without any drawing: course building from a seed, typing, lives, speed, missiles. `lib/render/` draws it. `lib/net/` carries progress between phones (5 times a second). Bots are the same engine driven by a typing robot.

## Credits

Vazirmatn font (SIL OFL 1.1) and Kenney Interface Sounds (CC0); licenses are in `assets/licenses/` and in the app's license page.
