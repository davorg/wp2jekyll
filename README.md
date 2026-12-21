# wp2jekyll

A Perl tool for migrating a WordPress site to Jekyll directly from its database.

The project began with the emergency migration of [Perl Hacks](https://perlhacks.com/) from WordPress to a static Jekyll site in November 2026. Its aim is to preserve published content, existing URLs and historical conversations while removing the need to run WordPress in production.

## What it does

- Exports published posts and pages as HTML with YAML front matter.
- Preserves supported WordPress post permalinks and nested page paths.
- Exports categories, tags and explicit excerpts.
- Exports approved comments and threaded replies as Jekyll data files, retaining comment IDs and nesting depth.
- Uses WordPress's own `wpautop()` function to reproduce paragraph formatting.
- Expands basic `child-pages` shortcodes and replaces SlideShare shortcodes with an unavailable-presentation notice.

The converter does not export comment email addresses or IP addresses. Drafts, unapproved comments, pingbacks and trackbacks are excluded.

## Requirements

- Perl 5.36 or later.
- A MySQL-compatible WordPress database accessible through DBD::MariaDB.
- The Perl modules listed in `cpanfile`.
- PHP CLI and a copy of the WordPress source distribution.

Jekyll and Ruby are needed to build the resulting site, not to run the converter.

## Installation

```sh
git clone https://github.com/davorg/wp2jekyll.git
cd wp2jekyll
cpanm --installdeps .
mkdir -p vendor
curl -fsSL https://wordpress.org/latest.tar.gz | tar -xz -C vendor
```

The PHP helper expects `vendor/wordpress/wp-includes/formatting.php`. A running WordPress installation is not required. The download above is unpinned; for reproducible migrations, retain the WordPress version used.

## Usage

Restore a WordPress database backup to a local database server (or use an existing database with read access). Prefer a dedicated read-only database account.

```sh
perl bin/wp2jekyll --database wordpress --user migration --output ../my-jekyll-site
```

| Option | Description |
| --- | --- |
| `-h`, `--help` | Show usage and options |
| `-v`, `--version` | Show program version |
| `--scaffold` | Generate missing Jekyll site files using Minimal Improvements |
| `--database` | Database name (required) |
| `--output` | Destination directory (required) |
| `--host` | Database host (default: localhost) |
| `--user` | Database user (default: current environment user) |
| `--password` | Database password (default: empty) |
| `--prefix` | WordPress table prefix, including trailing underscore; automatically detected if unambiguous |

Avoid passing sensitive passwords on the command line where possible, as they may be visible in shell history or process listings.

## Output

The destination contains:

- `_posts/YYYY-MM-DD-slug.html` for posts.
- `path/to/page/index.html` for pages.
- `_data/comments/ID.yml` for historical comments.

Posts and pages include explicit permalinks, a numeric `wordpress_id` and the `single` layout. Liquid processing is disabled for imported content to preserve literal template syntax.

Comments contain `id`, `parent`, `author`, `url`, `date`, `content` and `depth` fields. They are ordered depth-first for straightforward rendering without recursive Liquid includes.

## Building the Jekyll site

By default the output is content for an existing Jekyll site. Add `--scaffold` to generate missing site files: configuration based on WordPress options, Gemfile, paginated homepage, category/tag/year indexes, navigation, CNAME (root sites only), gitignore and GitHub Pages Actions workflow. Existing scaffold files are retained. The scaffold pins [Minimal Improvements v1.0.0](https://github.com/davorg/minimal-improvements/releases/tag/v1.0.0) and uses Jekyll 4.4. Review configuration and enable GitHub Actions as the Pages source before deployment.

New scaffolds use `minimal_improvements_skin: default`, show featured-image
thumbnails in lists, and enable the author profile on the homepage and posts.
Replace the author placeholders in `_config.yml` before publishing, or set
`author_profile: false` in the homepage and post defaults to hide them.
Standalone pages opt out of previous/next document links with
`post_pagination: false`; numbered homepage pagination remains enabled.

Commented examples show optional homepage features/cards, sharing services,
browser icons and Google Analytics. Homepage features and cards count toward
the existing ten-post page size. Only configure icons after copying the assets;
ads and analytics remain unconfigured until you opt in. These defaults apply
only to newly created scaffold files and do not rewrite an existing site's
configuration or homepage.

Individual legacy taxonomy URLs and media files are not yet migrated. Configure analytics and author details manually.

Historical comments use the WordPress provider in Minimal Improvements; other themes require a compatible include. Use the page's `wordpress_id` (converted to a string) to look up its comment data. Escape comment content until a suitable HTML sanitiser is implemented; never render untrusted historical HTML directly.

The reusable compatibility theme described in [#10](https://github.com/davorg/wp2jekyll/issues/10)
is now [Minimal Improvements](https://github.com/davorg/minimal-improvements).
It supplies comment rendering and the optional site features above without
requiring copied theme layouts or includes.

Run the scaffold checks without a WordPress database or PHP installation:

```sh
prove -lv t/scaffold.t
```

## Auditing media

Copy the WordPress uploads directory into the Jekyll source tree, preserving its paths, then build the site. Audit the built output using:

```sh
bundle exec jekyll build
perl /path/to/wp2jekyll/bin/audit-media --site _site --url https://example.org/
```

Supply the actual public site URL, including any base path. The utility checks local image, audio, video, object, social-preview and downloadable media references in rendered HTML, including responsive image candidates. Missing paths are grouped with referring HTML filenames and line numbers. External references are counted but not fetched. Exit status 0 means no missing references were found; 1 means missing media. No database connection is needed. CSS and JavaScript-generated references are not inspected.

## Current limitations

This is an early-stage project, initially tested against one WordPress site.

- Featured image metadata is migrated, but media binaries must be copied separately. A database backup does not normally contain uploaded image binaries.
- Only the permalink tokens year, monthnum, day, postname and post_id are currently supported.
- Most plugin-specific shortcodes, forms, navigation menus, taxonomy archives and legacy feed URLs require additional work.
- Repeated exports overwrite generated files and do not remove stale files. Back up your destination and review changes before committing.
- Imported content is not automatically sanitised. Review generated HTML and public comment data before deployment.

See the [issue tracker](https://github.com/davorg/wp2jekyll/issues) for planned improvements and known problems.

## Contributing

Reports from migrations of other WordPress sites are particularly welcome. Please include the relevant permalink structure, WordPress version and a minimal anonymised example where possible. Do not attach private database dumps or credentials.
