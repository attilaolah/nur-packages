# Repository guidance

- Prefer reusing patches from nixpkgs, including its internal paths, over vendoring copies.
  Keep package expressions compatible as nixpkgs is updated.
- Where semantics are unchanged, recursively group Nix attributes sharing a prefix into an attribute set, and flatten single-attribute sets into dotted paths (e.g. `foo.bar = ...; foo.spam = ...;` becomes `foo = { bar = ...; spam = ...; };`, while `foo = { bar = ...; };` becomes `foo.bar = ...;`).
- Use UK English in documentation and comments.
- Write Markdown prose with one sentence per line for easier searching and review.
- All tests must use pytest.
- Format Python files with ruff format, not Black.
- Obtain user approval before adding any ruff, pyright, ty, lint or type ignore pragmas.
- Avoid using subprocess directly; prefer pexpect, mirakuru or a similar higher-level wrapper where possible.
