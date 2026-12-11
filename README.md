# shell-lint-ci

Local shell lint runner for CI and pre-commit checks. It walks shell files, runs `bash -n`/`sh -n`, then `shellcheck -S error` when available.

```
bin/lint-shell
bin/lint-shell --no-shellcheck bin tests
bin/lint-shell --list
```

Exit codes: `0` clean, `1` lint failures, `2` usage, `3` no files. Config lives in `config/lint.json` and can lower or raise the shellcheck severity.

Tests: `tests/run-tests.sh`.
