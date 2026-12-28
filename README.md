# Tap to Freedom

**Start at 18 with $100 and a hoodie. Retire rich, happy and healthy. Or at least try.**

Tap to Freedom is a clicker game about a whole life. You tap to work, climb
from a basement desk to a corner office above the city, and build enough
passive income to never have to tap again. A full life takes about 20 hours of
play, and every one goes differently.

**[Play it in your browser](https://kant1742.github.io/tap-to-freedom/)**, on a
computer or a phone. Also for Android and iOS, built with Flutter.

<table>
<tr>
<td width="33%"><img src="docs/screenshots/1-trainee.png" alt="A trainee in a hoodie working in a basement"></td>
<td width="33%"><img src="docs/screenshots/2-project.png" alt="A project in progress in a bright office"></td>
<td width="33%"><img src="docs/screenshots/3-event.png" alt="A life event: the woman at the coffee shop"></td>
</tr>
<tr>
<td align="center">Day one: a basement and big plans</td>
<td align="center">Projects, deadlines and your first hire</td>
<td align="center">Life happens. You decide</td>
</tr>
<tr>
<td width="33%"><img src="docs/screenshots/4-family.png" alt="A home with a wife, a child and a cat"></td>
<td width="33%"><img src="docs/screenshots/5-businesses.png" alt="Buying businesses as a general partner"></td>
<td width="33%"><img src="docs/screenshots/6-executive.png" alt="An executive at night, ready to retire"></td>
</tr>
<tr>
<td align="center">A home, a family, a very serious cat</td>
<td align="center">Money that comes in while you sleep</td>
<td align="center">The top floor, and a button called Retire</td>
</tr>
</table>

## What's in it

- **A career worth watching.** Seven roles from Trainee to Executive. Every
  promotion changes your clothes, your office and the view from the window. Your
  tools and your team move in with you.
- **A life, not just a number.** Energy, happiness and health all matter. Choose
  your home, food, health care and holidays, and live with the results.
- **14 lives to choose from.** Start fresh at 18, deep in student debt or as a
  young father, or live through a war, a layoff or a lockdown. Most have a goal
  to reach in time.
- **A big decision after five minutes.** Move to the big city, go abroad or stay
  near your family. It changes your pay, your costs and the view from your window.
- **40 life events with real choices.** Find a wallet, fall in love, survive a
  recession, watch your child play Tree Number Two.
- **A market with a memory.** Stocks, bonds and inflation replay real US market
  history from 1970 to 2025, in runs of real years. Options and crypto are there
  too, for the brave.
- **An empire to build.** Hire a team of 6, buy 14 businesses from a rental flat
  to a space company, and make risky deals.
- **12 dreams.** A guitar. A cabin with no signal. A private island with one
  stubborn goat.
- **A real ending.** Reach financial freedom and retire on your own terms. Your
  life earns stars that help the next one.
- **43 achievements**, each with a lasting bonus.

You can lose, too. Skip your own growth and the bills will catch up with you.

## Tuned by a robot that plays whole lives

Pacing is the hard part of a clicker, so the repository has a simulated player
that lives entire 20-hour lives in seconds. Tests fail if the game gets too slow
or too fast.

| At 1.2 taps a second | Reached after |
| --- | --- |
| Junior | 6 minutes |
| Middle | 18 minutes |
| Senior | 54 minutes |
| Partner | 1 h 54 min |
| General Partner | 3 h 58 min |
| Executive | 7 h 43 min |

Try it yourself: `dart run tool/balance_sim.dart 1.2`

## Under the hood

- **All rules are pure Dart.** The engine in `lib/domain` takes a state and
  returns a new one. No Flutter, no timers, no storage, so every rule can be
  tested alone.
- **Money is exact.** Whole cents, never floating point balances.
- **Drawn in code.** The character, all seven offices and the homes are painted
  with Flutter's canvas. There is not a single image file in the game's scenes.
- **Saves that last.** A versioned save format, saved every few seconds while you
  play, in SQLite on phones and in the browser's storage on the web.
- **More than 240 automated tests**, from tax skills to tiny phone screens.

Built with Flutter, Riverpod and Drift.

## Run it

```sh
flutter pub get
flutter run
```

You need Flutter 3.50. Setup, builds and releasing are explained in the
[development guide](docs/development.md).

The game is not in the app stores yet.

## Credits

- Font: [Nunito](https://github.com/googlefonts/nunito), SIL Open Font License 1.1 (`assets/fonts/OFL.txt`).
- Tap sounds: cut from the [RPG Audio](https://kenney.nl/assets/rpg-audio) and [Casino Audio](https://kenney.nl/assets/casino-audio) recordings by Kenney (CC0).
- Other sounds (welcome chime, promotion fanfare, achievement sparkle, purchase): generated for this project, played with [SoLoud](https://pub.dev/packages/flutter_soloud) (MIT).
- Market history: Robert Shiller's monthly data, from
  [datasets/s-and-p-500](https://github.com/datasets/s-and-p-500).
