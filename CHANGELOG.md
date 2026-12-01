# Changelog

## 0.3.0 — 2026-12-01

- Migrate featured image metadata to `header.image` and `header.teaser` (#2).
- Add standalone `bin/audit-media` to report missing local media in built Jekyll sites (#15).
- Enable dates, reading time and related posts in generated scaffold defaults (#16).
- Validate migration and media auditing against Perl Hacks and Davblog.

## 0.2.0 — 2026-11-30

- Optional Jekyll site scaffolding with Minimal Improvements v0.2.0.
- Author placeholders and commented Google Analytics 4 configuration.
- Preserve existing scaffold files, including symbolic links.
- Explicitly quote taxonomy names for YAML interoperability.
- Add program version and `-h`/`--help`, `-v`/`--version` options.

## 0.1.0 — 2026-11-29

- Initial WordPress database migration tool, used for Perl Hacks.
- Export published posts, pages, taxonomy metadata and threaded comments.
- Preserve supported permalinks and reproduce WordPress paragraph formatting.
