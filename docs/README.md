# Working on the book

The book is built with [mdBook](https://rust-lang.github.io/mdBook/) from the Markdown files in `src/`. Run from the repo root:

```bash
cargo install mdbook --locked   # once
mdbook serve docs --open        # opens the book and reloads it when something changes
```

- **Add a chapter:** create the file in `src/` and list it in `src/SUMMARY.md`. mdBook numbers the chapters. `[Title]()` is a placeholder.
- **Configuration files** are shown straight from `host/` and `forgejo/`, and *Tower hardware* from `SPEC.md`, with `{{#include}}`. Edit the original. Never include a `.env` file: its secrets would end up in the built book.
- **Diagrams** are Mermaid text in a `mermaid` code block. Only add one if it explains something words don't. Mermaid itself (12.4.1) is in `assets/`, so the book works offline.
- **Links to steps** name the number (`step 1.5`), so update them if chapters move.
- The built book goes to `docs/book/`, which isn't committed.
