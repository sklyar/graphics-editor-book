# Paint: Computer Graphics in Practice

A project-based book about computer graphics. Chapter by chapter, you write a raster graphics
editor for macOS in Swift: from the first pixel in a window to layers, selection, filters, and
Metal shaders.

> **Work in progress.** The book is not finished yet. It is written in Russian first; an English
> version will come later.

## Progress

10 of 30 chapters are written and reviewed: the introduction and chapters 1–9.

| Part | Chapters | Status |
|---|---|---|
| Introduction | 0 | written, reviewed |
| I. Pixels | 1–5 | written, reviewed |
| II. Color and Brush | 6–11 | 6–9 written and reviewed, 10–11 planned |
| III. Shapes and Fill | 12–15 | planned |
| IV. Document | 16–19 | planned |
| V. Selection and Transforms | 20–23 | planned |
| VI. Text and Filters | 24–26 | planned |
| VII. GPU | 27–29 | planned |

The full table of contents and the current status of each chapter are in
[docs/roadmap.md](docs/roadmap.md) (in Russian).

## How to read

```sh
npm install
npm run dev
```

Open http://localhost:5173.

Requirements: a Mac with Apple Silicon, macOS 26 or later, Xcode 27, Node.js 20 or later.

## Repository layout

| Folder | Contents |
|---|---|
| `book/` | Book text (Markdown, VitePress) |
| `code/chNN/` | Reference code at the end of chapter NN. Each snapshot builds and runs its tests on its own |
| `docs/` | Concept, architecture, plan, workflow, style guide |
| `tools/` | Check and generation scripts |

Write your own editor in a separate folder, outside this repository. Use the `code/chNN/`
snapshots to compare your code with the reference when something does not work.

## Checks

```sh
make check        # book matches the code, all snapshots build and pass tests, the site builds
make test CH=03   # engine tests for chapter 3
make app CH=03    # build the app for chapter 3
```
