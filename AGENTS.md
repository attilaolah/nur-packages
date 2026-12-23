# Repository guidance

- Prefer reusing patches from nixpkgs, including its internal paths, over vendoring copies.
  Keep package expressions compatible as nixpkgs is updated.
- Where semantics are unchanged, recursively group Nix attributes sharing a prefix into an attribute set, and flatten single-attribute sets into dotted paths (e.g. `foo.bar = ...; foo.spam = ...;` becomes `foo = { bar = ...; spam = ...; };`, while `foo = { bar = ...; };` becomes `foo.bar = ...;`).
- Use UK English in documentation and comments.
- Write Markdown prose with one sentence per line for easier searching and review.
- All tests must use pytest.
- Format Python files with ruff format, not Black.
