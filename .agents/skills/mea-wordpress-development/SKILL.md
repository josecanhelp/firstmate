---
name: mea-wordpress-development
description: >-
  Development conventions, WP-CLI environment tooling, Gutenberg custom block authoring, GSAP animations, and HubSpot form standards for the Mea Platform WordPress website.
  Use whenever developing, testing, querying, or building custom blocks, templates, or forms on the Mea WordPress site.
user-invocable: true
metadata:
  internal: true
---

# Mea WordPress Development

This skill governs the development and testing workflow for the **Mea Platform** managed WordPress site on WP Engine and Local.

## 1. Local Environment & WP-CLI Tooling

Local WordPress installation path:
* **Project Public Directory:** `/Users/jose/Local Sites/mea-platform-website/app/public`

Use `bin/mea-wp.sh` from the Firstmate code root to run any WP-CLI command against the local WordPress site without manually configuring environment paths:

```bash
# Query pages, posts, plugins, or themes
bin/mea-wp.sh post list --post_type=page
bin/mea-wp.sh plugin list
bin/mea-wp.sh theme list

# Update page content or options
bin/mea-wp.sh post update <post-id> --post_content="<!-- wp:mea/hero /-->"

# Database operations and search-replace
bin/mea-wp.sh db export
bin/mea-wp.sh search-replace "example.com" "meaplatform.local"
```

### Timing: nothing here hangs, it is just slow

Every WP-CLI command against this site takes roughly **30 seconds** to bootstrap,
because WPML and around 40 active plugins load on each invocation. This is normal and
it applies to every command equally, including `post list`.

* **Allow at least 120 seconds** for any WP-CLI call. Never conclude "hung" before that.
* An earlier note claimed `post list` hangs and that `eval-file` was the reliable
  workaround. **That was wrong** and it distorted a whole round of work. Measured on
  both the system wp-cli and the copy Local bundles: same version 2.12.0, same output,
  31.9s vs 31.3s. Use ordinary `wp` subcommands.
* `eval-file` and `eval` are still useful, but only to batch many operations into one
  30-second bootstrap instead of paying it per command. Batch for speed, not safety.

Manual shell configuration (only if you cannot use `bin/mea-wp.sh`). The system
wp-cli needs two PHP flags: the homebrew binary is a bare phar that ignores
`WP_CLI_PHP_ARGS`, homebrew PHP defaults its MySQL socket to `/tmp/mysql.sock`, and
its 128M memory limit is exhausted by WPML.

```bash
SOCK="$HOME/Library/Application Support/Local/run/R4v2NCEy9/mysql/mysqld.sock"
php -d mysqli.default_socket="$SOCK" -d memory_limit=1G \
    "$(command -v wp)" --path="$HOME/Local Sites/mea-platform-website/app/public" <cmd>
```

## 2. Gutenberg Custom Block Development (`mea-blocks`)

Custom blocks live in `wp-content/plugins/mea-blocks`.

### Build Commands
Run yarn from within `wp-content/plugins/mea-blocks`:
```bash
yarn build     # Compiles block assets from src/ into build/
yarn start     # Watch mode for rapid iteration
```

### Block Architecture & Anatomy
Each block under `src/<block-name>/` follows standard WordPress Block API v3:
* `block.json`: Block metadata, attributes, categories, and script/style handles.
* `edit.js`: Gutenberg editor representation with InspectorControls and RichText.
* `render.php`: Dynamic server-side rendering for frontend output.
* `style.scss`: Block-specific SCSS compiled to `build/<block-name>/style-index.css`.
* `view.js` (optional): Frontend interactivity and animation script.

### Shared Tokens & Design System
* **Tokens File:** `src/_shared/tokens.css`
  * Accent (lime/chartreuse): `--mea-accent: #c5ff00`
  * Glow: `--mea-accent-glow: rgba(197, 255, 0, 0.45)`
  * Ink: `--mea-ink: #14181a`
  * Secondary Grey: `--mea-ink-2: #55605f`
  * Surface: `--mea-surface: #f7f9f6`
  * Border Radii: `--mea-card-radius: 14px`, `--mea-section-radius: 40px`
  * Typography: `--mea-font-sans: "Inter", system-ui, sans-serif`, `--mea-font-mono: "Fira Code", monospace`
* **Breakpoint Scale:**
  * Mobile: `<= 767px`
  * Tablet: `768px - 1023px`
  * Desktop: `>= 1024px`
  * Wide: `>= 1440px`

## 3. Animations & Micro-Interactions (GSAP)

* **Engine:** GSAP 3.12.5 and ScrollTrigger bundled in `vendor/gsap/`.
* **Motion Invariants:**
  * Always respect `prefers-reduced-motion` media queries. Disable scrubbed scroll and parallax when reduced motion is preferred.
  * Subtle pulsing effects (e.g. status dots or card highlights) should use lightweight CSS keyframes or performant transform/opacity GSAP tweens.
  * Interactive chat stream mockups should reveal messages sequentially with smooth height and opacity transitions.

## 4. Headless HubSpot Form Standards

* **No HubSpot Embed Iframes:** Forms must be custom HTML5 components matching Mea brand styling.
* **Block Configuration:** Provide attributes for `portalId`, `formGuid`, and `formType`.
* **Dynamic Conditional Logic:** Generate and toggle form fields cleanly based on user selections (e.g. role, industry, volume).
* **Mock Fallback:** When `portalId` or `formGuid` is unconfigured, provide interactive client-side mock submission with realistic validation and success states.

## 5. Performance, SEO, and Accessibility (a11y)

* **Semantic HTML:** Use proper landmark elements (`<header>`, `<main>`, `<section>`, `<footer>`, `<nav>`).
* **ARIA Standards:** Ensure custom dropdowns, accordions, and tabs implement `aria-expanded`, `aria-controls`, `role="tab"`, and `role="tabpanel"`.
* **Core Web Vitals:** Preload hero fonts, assign explicit `width` and `height` to images, and avoid layout shifts (CLS).
* **Search & AI Readiness:** Output Schema.org JSON-LD structured data and semantic headings (`h1` through `h6`) for optimal indexing.

## 6. Version Control & Database Sync

* **What Tracks in Git:** `wp-content/plugins/mea-blocks/`, `wp-content/themes/genesis-block-theme-child/`, custom companion plugins, and `acf-json/`.
* **What Stays Out:** WordPress core, `wp-config.php`, uploads, third-party vendor plugins, and database dumps.
* **Database Sync:** Coordinate pushes/pulls with the WP Engine Dev environment as the staging truth.

## 7. Figma Inspection & FPO Conventions

### The file key

```
File key: 9SWHsksPbiz0sj8IF30o5u      <- zeros at positions 12 and 19, not letter O
```

The spec PDF renders this in a monospace font where `0` and `O` are near-identical.
The letter-O spelling (`9SWHsksPbizOsj8IF3Oo5u`) returns "you don't have edit access"
and reads as a permissions problem. It is not. **If Figma appears inaccessible, check
the key against the line above before concluding anything.**

Page node ids:

| Route | Node | Route | Node |
|---|---|---|---|
| `/` | `2001-4185` | `/for-brokers` | `2008-6995` |
| `/products` | `2002-4513` | `/case-studies` | `2008-7296` |
| `/mea-ingestion` | `2003-4750` | `/case-studies/{slug}` | `2158-2701` |
| `/mea-operations` | `2003-5031` | `/insights` | `2008-7773` |
| `/mea-underwriting` | `2003-5842` | `/insights/{slug}` | `2162-4539` |
| `/mea-full-stack` | `2003-6064` | `/about-us` | `2008-8774` |
| `/bpo-solutions` | `2003-6238` | `/team-and-advisory-board` | `2008-7963` |
| `/for-carriers` | `2005-6534` | `/careers` | `2008-8216` |
| `/for-reinsurers` | `2014-9079` | `/working-with-mea` | `2008-8492` |
| `/for-mgas` | `2008-6779` | `/contact` | `2008-8392` |

### Inspection conventions

* **Gradient overlays on images and video:** inspect with extreme diligence for
  directional gradients, scrims, and opacity layers over background media (the hero
  left gradient scrim, for example). These carry the contrast and readability.
* **FPO ("for placement only"):** any section or card marked with red "FPO" lettering
  is placeholder content meant to be generated from the database (posts, resource
  downloads, news releases, case study feeds, job listings), never static copy.
* Every page shares the same `Nav - NAV` frame and the same `Footer` component
  instance. They map to `mea/site-header` and `mea/site-footer`. Never rebuild them
  per page.
* Every content section opens with the same header unit: an eyebrow pill, a large
  headline, and an optional centered subhead. Treat it as one shared component.

## 8. Where Data Lives

No PHP data array may appear in a block's `render.php`. If you are about to write
`$items = array(...)` with content in it, stop: that content belongs somewhere else.

| Kind of data | Home | Read it with |
|---|---|---|
| Team members | `mea_member` CPT + `member_group` taxonomy | `WP_Query` + `get_field` |
| Job listings | `job` CPT (ACF UI post type) | `WP_Query` + `get_field` |
| Case studies | Documents entity (`tapacode_document`), "Case Study" category | `WP_Query` + `get_field` |
| Insights | `post` in the Blog / Insight categories | `WP_Query` + `get_field` |
| News and press | `post` in the "mea in the news" category | `WP_Query` + `get_field` |
| Footer, nav, partner logos, offices | ACF options page | `get_field( 'x', 'option' )` |
| One page's own section copy | Gutenberg block attributes or InnerBlocks | `$attributes` |

**"Documents" is `tapacode_document`.** It is a third-party plugin's post type,
labeled "Documents" in the admin, served at `/document/`, and translated into five
languages. The same plugin relabels Posts as "News Articles". It holds the case
studies. Do not create a parallel case-study post type.

**The careers schema is frozen.** `job_function`, `employment_type`, and
`job_location` are read exactly as stored. `job_location` holds combined values such
as "UK (Remote)" and is displayed verbatim. Department filter pills are derived from
the `job_function` values actually present, not from the labels drawn in Figma. Do
not add, rename, split, remap, or backfill any job field.

**ACF field groups are version controlled** in `wp-content/plugins/mea-blocks/acf-json/`
via `acf/settings/save_json` and `load_json`. Never define a field group only in the
admin UI, and never hand-edit a JSON file that ACF owns. ACFML is active, so set an
explicit translation preference on every group.

## 9. The Pixel-Match Verification Gate

A page is not done because the blocks are placed. It is done when the rendered page
matches its Figma node. Run all four steps and report concrete deltas, never a verdict
on its own.

```bash
# 1. build
(cd "$SITE/wp-content/plugins/mea-blocks" && yarn build)

# 2. capture the live page at design width
export CHROME_DEVTOOLS_AXI_SESSION=mea-gate
chrome-devtools-axi resize 1440 2400
chrome-devtools-axi open "http://localhost:10009/<route>/"
chrome-devtools-axi screenshot "<out>/<route>-live.png"
```

3. Render the Figma node with `get_screenshot` on file key `9SWHsksPbiz0sj8IF30o5u`.
   It returns a short-lived URL; download it with the curl line it prints. Do not use
   `enableBase64Response`.

```bash
curl -sL -o "<out>/<route>-figma.png" "<returned url>"
```

4. Read both PNGs and compare section by section. Report deltas in these terms:
   vertical rhythm and section padding, type scale and weight, color and opacity,
   border radius, grid alignment and gutter, and any missing or extra section.
   **Every delta is fixed and re-verified. A noted-but-unfixed delta is not a pass.**

Notes:
- `resize` before `open`, or the capture is taken at the previous viewport.
- A tall page needs a taller viewport than the fold. Figma reports the node's true
  height in `original_height`; size the viewport to it.
- Verify at 1440 first, then sweep 375 and 768 for the responsive pass.
- Capture the page as a visitor sees it, logged out. An admin bar shifts every offset.

## 10. Block source files must not be named after build outputs

Offloaded from startup memory 2026-08-19.

`@wordpress/scripts` looks for `src/<block>/style.scss` (or an `import './style.scss'`
in `index.js`) to emit `build/<block>/style-index.css`. Name the source file
`style-index.css` or `index.css` and webpack silently ignores it: the block ships with
no frontend CSS and nothing errors. Never name a source file after its build output.

## 11. One local site plus parallel workers contaminates page-level measurement

Offloaded from startup memory 2026-08-19. Learned when 12 workers built against a
single Local site.

Section-INTERNAL geometry stays trustworthy because each worker measures its own
elements: card sizes, padding, radii, type, color, contrast, in-section grid.
Page-LEVEL numbers do not: absolute offsets, page totals, distance from shared
chrome. Non-overlapping file scopes prevent clobbering and do nothing about
measurement. Treat per-block visual gates as necessary but not sufficient, and
re-verify every page-level number on a clean, fully merged site.
