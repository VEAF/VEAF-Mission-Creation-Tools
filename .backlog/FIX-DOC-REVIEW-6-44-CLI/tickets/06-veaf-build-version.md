# 06 — `veaf-build` version and `publish --force`

Status: ⬜ ready
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- The help of `--version` cites `package.json` (`cli.py:99, 132, 245, 401`) and `publish` stops without a version; `publish --force` help says `--clobber` while the code deletes the release and recreates it. Compute the version in `publish` as `build` does (from `pyproject.toml`) and align the help of `--force`.
