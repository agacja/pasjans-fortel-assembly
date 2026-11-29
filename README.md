# Pasjans Fortel

A card game with my dog on the deck. It got a little out of hand: Fortel can now walk across the desktop, bend the screen and turn up as a giant mosaic.

The app is native Objective-C/AppKit, works offline and has a Polish interface. There are four games, each with three difficulty levels: Klondike, FreeCell, Mahjong Solitaire and four-player Mahjong against three computer opponents. The last one uses house rules: four melds and a pair, with Chow, Pung and Kong, but no fan scoring or special hands.

## Interface

The native interface keeps the rounded panels, serif headings, clear controls and layout inspired by [Astro’s design system](https://github.com/agacja/Astro/tree/main/astro-charts/src/redesign), with Fortel’s own sage and forest-green palette. The chooser has explicit selection marks, readable difficulty descriptions, keyboard focus outlines, and labelled help and hint controls.

The antique-style deck has green engraved backs, fine gold ornament, parchment faces with green borders, and crowned serif monograms. Fortel’s original photograph is preserved in the oval medallion. Burgundy hearts/diamonds and green spades/clubs keep alternating suits distinct; the rules and saves are unchanged. The card artwork is drawn natively at each size, including the desktop animation sprites. No web runtime or internet connection is needed.

Preview: [game chooser](docs/chooser.png) · [playing table](docs/table.png) · [card designs](docs/deck.png).

## Fortel's tricks

Open **Dodatki** in the game window or game chooser.

- **Ucieczka Fortela — Fortel's Escape.** A mosaic dog and a procession of cards or tiles leave the game window, cross the desktop and head home. You can preview it or turn it on after a win.
- **Fortel wygina pulpit — Fortel Bends the Desktop.** A snapshot of the whole screen ripples and folds into a tunnel of cards, then a giant Fortel appears. The snapshot stays in memory; your actual windows and files stay where they are. Choose **Użyj zrzutu pulpitu** and allow screen recording when macOS asks. Both desktop shows last ten seconds, and Esc stops them.
- **Wehikuł czasu — Fortel's Time Machine.** Scrub through the last 100 stored positions, continue from an earlier move and keep the previous timeline as another branch. **Zamień gałęzie** swaps between them. Both are saved when you quit.
- **Wyścig CPU — CPU Race.** Run C and assembly through the same card-placement or tile-blocker checks. It checks that their answers match, warms both routines and compares median timings. Lower milliseconds wins.
- **Wnętrze CPU — Inside Fortel's CPU.** Step through the masks and register values used to decide whether a Mahjong tile is free. **Nos Fortela**, the hint button, helps find a move.

## Why I used assembly

- Direct control over pixel mapping, tile checks and card-placement routines.
- SSE2 batch operations: four RGBA pixels per store and 16 bytes per XOR step.
- Preallocated animation buffers, with no allocations inside the pixel-processing loops.
- Explicit frame timing and resource cleanup in Ucieczka's assembly controller.
- C reference implementations to check results and compare timings on the same inputs.
- Screen capture, storing images in RAM and distortion are all possible without assembly. This app uses macOS APIs to capture the screen, Objective-C to manage the image and window, and assembly to transform the pixels.
- [Audited](ASSEMBLY-AUDIT.txt) for buffer boundaries, calling conventions and resource ownership, with memory-test results included.

## Build

You'll need Xcode Command Line Tools and Python 3.

```sh
python3 build.py
python3 test.py --arch x86_64
```

The build targets Intel x86-64 with macOS 10.10 as the minimum deployment version. It creates `dist/Pasjans-Fortel-Assembly-Yosemite.zip`. Unzip it and move the app to Applications; Python is only needed to build it.
