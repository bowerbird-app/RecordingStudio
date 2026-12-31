# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [7.14.0](https://github.com/bowerbird-app/RecordingStudio/compare/v7.13.2...v7.14.0) (2026-12-31)


### Features

* **layout:** add page_transition to the default layout (7.14.0) ([#112](https://github.com/bowerbird-app/RecordingStudio/issues/112)) ([ba4bc98](https://github.com/bowerbird-app/RecordingStudio/commit/ba4bc98ae547edc5e54e1e87a3825a4e3c11008e))

## [7.17.0] - 2026-12-31

### Changed

* Development and dummy lockfiles move `flat_pack` to tag `v0.5.42`. RecordingStudio's own code is unchanged, but hosts that take `flat_pack` 0.5.42 get its visual changes. RecordingStudio's default layout (`app/views/recording_studio/shared/_default_layout.html.erb`) shows an 18px fade on the top bar in place of the hairline border because of `flat_pack` 0.5.42's styles; set `--top-nav-fade-height: 0` to keep a hard edge. There are also minor Escape-key, modal navigation and card style changes. Hosts should rebuild Tailwind after updating. The gemspec floor stays `flat_pack >= 0.5.19`.
* Lockfile-only security bumps (`nokogiri` 1.20.0, `puma` 8.2.1 in both lockfiles, root from 8.1.1 and dummy from 8.1.2, `simplecov` 1.3.3) to clear Bundler Audit.

### Upgrade notes

- No migration.
- Development and dummy Gemfiles pin `flat_pack` `~> 0.5` at tag `v0.5.42`. Hosts that already meet `>= 0.5.19` keep the same runtime API.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7170).

## [7.16.2] - 2026-12-24

### Changed

* The default layout renders `publishable_document_security_tags` when that helper is defined. Recording Studio Publishable uses it to omit CSRF and CSP meta tags on a public HTTP-cached page. When the helper is not defined, the layout still renders `csrf_meta_tags` and `csp_meta_tag`.

### Security

* Development and dummy lockfiles update `bootsnap` to 1.27.1 and `rdoc` to 8.2.0. The dummy lockfile updates `kamal` to 2.13.0. Those versions clear GHSA-g89x-j74c-fw84, GHSA-4php-9m4f-pxp7, GHSA-f2h7-gh53-jh39, and GHSA-r7hm-9qmr-qfh4.

### Upgrade notes

- No migration.
- A host that does not define `publishable_document_security_tags` keeps the same CSRF and CSP meta tags.
- A host layout that copied `app/views/recording_studio/shared/_default_layout.html.erb` and wants the same public-cache behaviour should render `publishable_document_security_tags` when that helper is defined, and keep `csrf_meta_tags` plus `csp_meta_tag` otherwise.
- A host lock still on `bootsnap` 1.24.6, `rdoc` 8.0.0, or `kamal` 2.12.0 should take the patched versions.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7162).

## [7.16.1] - 2026-12-21

### Fixed

* The default layout passes `class: "fp-on-backdrop"` to `FlatPack::PageTitle`. Over a blurred backdrop the heading and subtitle use `--backdrop-content-color` and `--backdrop-muted-content-color`. Without a backdrop the class does nothing. `FlatPack::TopNav` does not get the class, so ghost buttons in the outlined page-action group keep `--button-ghost-text-color`.

### Upgrade notes

- No migration.
- A page with no backdrop keeps the same heading colours. A page with a backdrop now reads the title and subtitle against the wash.
- A host layout that copied `app/views/recording_studio/shared/_default_layout.html.erb` should pass `class: "fp-on-backdrop"` to `FlatPack::PageTitle`. Leave `FlatPack::TopNav` without that class.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7161).

## [7.16.0] - 2026-12-20

### Added

* The default layout can show a page-transition loader. `config.layout_page_transition_loader` is `true` or `false` and starts as `false`. The loader renders only when the resolved page transition is `:clear`. `true` uses Flatpack's default spinner. A page sets `content_for :page_transition_loader` or `recording_studio_page_transition_loader` to replace that spinner. When the slot is blank, `recording_studio/_default_layout_page_transition_loader` is used if that partial is on the view path. The slot wins over the partial. Custom markup fills `layout.page_transition_loader` and passes `page_transition_loader: false`. When the transition is `:none`, the layout passes `page_transition_loader: false` and does not fill the slot, so `content_for :page_transition, "none"` stays safe even if the host turned the loader on.

### Changed

* `flat_pack` is `>= 0.5.19`. Development and dummy Gemfiles pin tag `v0.5.19`. `page_transition_loader:` and the `layout.page_transition_loader` slot on `PageLayout` landed in that release.

### Upgrade notes

- Pin `flat_pack` tag `v0.5.19` and run `bundle update flat_pack`. A tag older than 0.5.19 does not accept `page_transition_loader:` and raises `ArgumentError`.
- The default is `false`, and the default page transition is still `:none`, so a page that sets no new slot renders the same HTML as 7.15.0.
- Set `config.layout_page_transition = :clear` and `config.layout_page_transition_loader = true` for the host spinner. A page that sets `content_for :page_transition, "none"` still omits the loader.
- Set `content_for :page_transition_loader` or call `recording_studio_page_transition_loader` to replace the spinner on one page. The optional host partial `app/views/recording_studio/_default_layout_page_transition_loader.html.erb` fills the same slot when the page left it blank.
- `config.layout_page_transition_loader=` accepts only `true` or `false`. Anything else raises `ArgumentError`. `merge!` accepts the same key from `config/recording_studio.yml`.
- A host layout that copied the default layout and wants the loader passes `page_transition_loader:` and fills `layout.page_transition_loader` only when `page_transition` is `:clear`.
- The dummy Tailwind entry scans the `v0.5.19` checkout. A host that copied the old `@source` path should point it at that checkout.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7160).

## [7.15.0] - 2026-12-20

### Added

* The default layout reads optional `:document_title`, `:og_title`, `:og_description`, `:og_type`, and `:og_url` slots with `recording_studio_layout_content`. `<title>` uses `:document_title` when that slot is present, otherwise the heading or the app name. `FlatPack::PageTitle` still uses `:title`. `og:title` uses `:og_title` when present, otherwise the document title. `og:description` uses `:og_description` when present, otherwise `:seo_description`. `<meta name="description">` still uses `:seo_description` only. `og:type` uses `:og_type` when present, otherwise `"website"`. `og:url` uses `:og_url` when present, otherwise `request.original_url`. Each tag still renders once. A blank new slot keeps the previous fallback.

### Security

* Development and dummy lockfiles pin `action_text-trix` 2.1.21 and `crass` 1.0.10. Those versions clear GHSA-9r93-g3mq-3hqw, GHSA-gvfx-pgvh-w672, GHSA-cpc4-vxpc-8mf7, and GHSA-r354-rvfx-wqvc.

### Upgrade notes

- No migration.
- A page that sets none of the new slots renders the same `<title>`, description, and Open Graph tags as 7.14.0.
- Set `content_for :document_title` when the browser tab should differ from the visible heading. Set `content_for :og_title`, `:og_description`, `:og_type`, or `:og_url` to override that Open Graph tag.
- A host layout that copied the default layout should read the new slots with `recording_studio_layout_content` so apostrophes and `&` stay unescaped twice.
- Host apps are unchanged. The gemspec does not pin `action_text-trix` or `crass`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7150).

## [7.14.0] - 2026-12-18

### Added

* The default layout passes `page_transition` to `FlatPack::PageLayout`. `config.layout_page_transition` is `:none` or `:clear` and starts as `:none`. `:none` adds nothing. `:clear` connects `flat-pack--page-transition`. A page sets `content_for :page_transition, "clear"` or `"none"`. The slot wins. Any other slot value uses the config.

### Changed

* `flat_pack` is `>= 0.5.12`. Development and dummy Gemfiles pin tag `v0.5.12`. `page_transition:` on `PageLayout` landed in that release.

### Upgrade notes

- Pin `flat_pack` tag `v0.5.12` and run `bundle update flat_pack`. A tag older than 0.5.12 does not accept `page_transition:` and raises `ArgumentError`.
- The default is `:none`, so a page that sets no slot renders the same HTML as 7.13.2.
- Set `config.layout_page_transition = :clear` for the host, or `content_for :page_transition, "clear"` on one page. `"none"` turns it off on that page.
- A host layout that replaces the default and should fade the column passes `page_transition:` to `FlatPack::PageLayout`.
- The dummy Tailwind entry scans the `v0.5.12` checkout. A host that copied the old `@source` path should point it at that checkout.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7140).

## [7.13.2] - 2026-12-17

### Fixed

* The default layout's `page_nav_button_group` uses `size: :md` for `primary`, `secondary`, and `destructive`. Those ghost buttons match the `:md` PageNav back button. Style stays `:ghost`, variant stays `:outlined`, and collapse stays `:menu`.

### Changed

* Development and dummy Gemfiles pin `flat_pack` tag `v0.3.8`. The gemspec floor stays `>= 0.1.315`.

### Upgrade notes

- No migration.
- A host layout that copied the `styles:` hash and still passes `size: :sm` keeps the shorter buttons. Set each role to `size: :md`.
- A host can stay on a `flat_pack` tag that satisfies `>= 0.1.315`. `size: :md` is valid on 0.2.0. The development apps pin 0.3.8.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7132).

## [7.13.1] - 2026-12-14

### Fixed

* The default layout reads `:title`, `:subtitle`, `:background_image`, `:page_width`, and `:flash_style` with `recording_studio_layout_content`. `content_for` returns an escaped SafeBuffer, and `String#strip` drops that flag, so those values were escaped again. Apostrophes showed as `&#39;` and `&` as `&amp;amp;` in the page heading, the subtitle, `<title>`, `og:title`, and `og:site_name`. The helper strips the slot and keeps it HTML-safe. A plain string is still escaped by `content_for`. A blank slot is nil.

### Upgrade notes

- No migration.
- A host layout that strips `content_for(:title)` or `content_for(:subtitle)` itself should call `recording_studio_layout_content` so the value stays HTML-safe.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7131).

## [7.13.0] - 2026-12-08

### Added

* The default layout renders `app/views/recording_studio/_default_layout_before.html.erb` when that partial is on the view path, before it reads any slot. The partial's own output is discarded. `content_for` inside it is kept. Page `content_for` is already stored. A later `content_for` appends. One-value slots (`:title`, `:subtitle`, `:background_image`, `:page_width`, `:flash_style`) stay with the page when the partial sets them only if `content_for?` is false. `flush: true` replaces the page value. Nav slots compose with the page HTML first.
* The default layout renders `app/views/recording_studio/_default_layout_body_end.html.erb` when that partial is on the view path, after the page layout and before `</body>`. `yield :body_end` follows that partial. Pages and gems set it with `content_for :body_end`.
* The first partial on the view path wins, same as `_default_layout_head`. A host that copied `layouts/recording_studio/default_layout` to set slots early or to append markup after the page can move those pieces into the two partials and delete the copy.

### Upgrade notes

- No migration. Layouts that add neither partial, and pages that leave `:body_end` blank, render the same HTML.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7130).

## [7.12.0] - 2026-12-08

### Added

* `recording_studio_deny(location, decision: nil)` answers a gate deny. A request with no `Turbo-Frame` header redirects to `location`. A blank `location` returns 403. A Turbo frame request with display `:auto` returns 200 and renders a panel inside that frame. The panel reads `title`, `subtitle`, and `button` from `details`, and falls back to `recording_studio.gates.denied.*` when a field is missing or blank. `details[:partial]` renders that host partial with the same locals when the value is a plain partial path. Otherwise the frame renders `recording_studio/gates/_denied`, a Flatpack empty state and a button with `data-turbo-frame="_top"`. Display `:page`, with a same-origin `location`, returns 200 and a document with `<meta name="turbo-visit-control" content="reload">`. Turbo then loads that action as a full page, and the full-page request redirects.

* `RecordingStudio.configuration.gate_deny_display` is `:auto` or `:page`. The default is `:auto`. A deny overrides it with `details: { display: :page }` or `details: { display: :auto }`. Any other `details[:display]` is ignored.

### Upgrade notes

- No migration. Callers that do not call the helper stay the same. `GateDecision.deny` keywords are unchanged.
- Replace `redirect_to(decision.redirect_to)` with `recording_studio_deny(decision.redirect_to, decision: decision)` when the action can open inside a Turbo frame.
- A host replaces the panel by adding `app/views/recording_studio/gates/_denied.html.erb`. One deny can render its own partial with `details: { partial: "billing/upgrade_prompt" }`. Locals are `title`, `subtitle`, `button`, and `location`.
- A gate sets the panel words with `details: { title:, subtitle:, button: }`. Missing or blank fields use `recording_studio.gates.denied.title`, `subtitle`, and `button`. The strings are plain text.
- The reload is a GET of the same action URL. A route that accepts only POST does not complete the `:page` redirect.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7120).

## [7.11.0] - 2026-12-08

### Added

* `recording_studio_page_nav_left_after` writes `content_for :page_nav_left_after`. The default layout renders that HTML in the top nav's left slot, after the back row. The order is `:page_nav_left`, then the back row, then `:page_nav_left_after`. Any one of them draws the top nav. An empty slot adds nothing.

### Upgrade notes

- No migration. Pages that do not set the slot stay the same.
- Call `recording_studio_page_nav_left_after { ... }`, or set `content_for :page_nav_left_after`, to add custom HTML after back and close.
- A host layout that replaces the default reads `content_for(:page_nav_left_after)` and renders it in `nav.left` after the back row.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7110).

## [7.10.1] - 2026-12-07

### Changed

* `descendant_ids`, `subtree_recordings`, `recordings_query`, and the root id behind `recordings_for`, `events_query`, and paged `recordings_with_descendants` read the stored `root_recording_id`. They no longer load the root recording just to read its id. Results stay the same. An unsaved recording still has a nil root id.

### Fixed

* The dummy lockfile updates `image_processing` to 2.3.1 and `rack` to 3.2.9. That clears GHSA-jm85-wxjw-3vv5 and GHSA-v99p-m5vm-fqqc in `image_processing` 1.14.0, and GHSA-frgv-948x-h96g, GHSA-r243-pfwh-7rpx, and GHSA-58mf-c3jj-277p in `rack` 3.2.8. The development lockfile updates `rack` to 3.2.9.

### Upgrade notes

- No migration. No public API change.
- The engine does not depend on `image_processing`. A host lock still on `image_processing` 1.x or `rack` 3.2.8 should take the same bump.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7101).

## [7.10.0] - 2026-12-01

### Added

* The default layout `<html>` sets `lang` from `I18n.locale` in BCP 47 form (`pt_BR` becomes `pt-BR`) and `dir` from `recording_studio.direction`. `recording_studio_html_attributes` returns those attributes plus `data-theme="rounded"`. Allowed directions are `ltr`, `rtl`, and `auto`. A missing key or any other value is `ltr`. English ships `recording_studio.direction: ltr`.

### Fixed

* Development and dummy lockfiles update `websocket-driver` to 0.9.2 and `websocket-extensions` to 0.3.0. That clears GHSA-pf93-24xc-xgxc in `websocket-driver` 0.8.2.

### Upgrade notes

- No migration. `data-theme="rounded"` is unchanged.
- Hosts that lock `websocket-driver` 0.8.x should move to 0.9.2. The engine does not call it directly.
- A host layout that should match calls `recording_studio_html_attributes`. Include `helper RecordingStudio::LayoutHelper` on that controller. `recording_studio_layout` already includes the helper.
- Set `recording_studio.direction` to `rtl` or `auto` in a locale file when that language is not left to right.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-7100).

## [7.9.1] - 2026-11-23

### Fixed

* `RecordingStudio.configuration.enabled_recordable_types_for` loads configured recordable declarations before it returns enabled types. A call from `to_prepare`, before eager load, includes types whose classes were not loaded yet.
* The dummy app lockfile updates `brakeman` to 8.1.1, `puma` to 8.1.2, and `net-ssh` to 7.3.10. `.ruby-version` is `ruby-3.3.14`.

### Upgrade notes

- No migration.
- Capability gems can drop their own `RecordableDeclarations.ensure_loaded!` call.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-791).

## [7.9.0] - 2026-11-20

### Changed

* The default layout renders flash with `FlatPack::Flash` as toasts. Each toast dismisses after 5 seconds. `content_for :flash_style, "inline"` or `config.layout_flash_style = :inline` keeps inline alerts above the title.

### Upgrade notes

- Visible change on every page that uses the default layout and sets a notice or an alert.
- No migration. `:toast` and `:inline` are the only values. An unknown config value raises `ArgumentError`.
- Use inline on sign-in and other auth pages.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-790).

## [7.8.0] - 2026-11-19

### Changed

* Development and dummy Gemfiles pin `flat_pack` tag `v0.2.0`. The gemspec still allows `>= 0.1.315`.

### Upgrade notes

- No migration. The gemspec floor stays `>= 0.1.315`.
- flat_pack 0.2.0 is allowed; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-780).

## [7.7.2] - 2026-11-18

### Changed

* The default layout backdrop `image_tag` sets `decoding="async"` and `fetchpriority="low"`. It does not set `loading`. The image is decorative and stays on screen. Flatpack pins `.fp-backdrop` to the viewport with `position: fixed` and `inset: 0`.

### Upgrade notes

- No migration. No public API change.
- `recording_studio_background_image`, `content_for :background_image`, and `configuration.default_background_image` are unchanged.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-772).

## [7.7.1] - 2026-11-18

### Changed

* Bump flat_pack to v0.1.377 (dependency update only).

### Upgrade notes

- No migration. The gemspec floor stays `>= 0.1.315`.
- The development Gemfile now pins tag `v0.1.377`, the same tag the dummy app already used. Hosts that copy that git pin should use `v0.1.377`.
- `flat_pack` 0.1.377 requires `tailwind_merge` `>= 1.5.2, < 2`. A lock still on 0.16 needs that bump. Component arguments are unchanged.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-771).

## [7.7.0] - 2026-11-17

### Performance

* Replace `index_rs_recordings_on_root_recording` with `index_rs_recordings_on_root_created_at_id` on `recording_studio_recordings (root_recording_id, created_at, id)`, newest first, with no `WHERE` clause and no `recordable_type`. On a workspace of 100,000 recordings, `Recording.for_root(root).newest_first.limit(50)` went from 15.8 ms to 0.070 ms (median of 5 runs, PostgreSQL 16). The old plan sorted the whole root (1,684 buffer hits). The new plan is an index scan that stops at 50 rows and does not sort (5 buffer hits). The new index is 5,776 kB; the single-column index was 704 kB. `index_rs_recordings_on_root_type_created_at_id` stays for a root plus type page.

### Upgrade notes

- Host apps must run the migration. Fresh installs get the same change from `db/install_migrate`.
- The new index leads with `root_recording_id`, so that foreign key keeps an index. `index_rs_recordings_on_id_and_root` and `fk_rs_recordings_on_parent_and_root` are unchanged.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-770).

## [7.6.0] - 2026-11-17

### Added

* `GateDecision.deny` accepts optional `code:` and `details:`. Both default to nil. `GateDecision.allow` leaves both nil. `check_gate` copies them onto the decision it returns.
* `RecordingStudio::Denial` is a marker a gem includes on a raised error. `denial(code:, details:)` sets the same fields. `details` defaults to a frozen empty hash.

### Upgrade notes

- No migration. A gate that omits `code:` and `details:` still denies the same way.
- Check `is_a?(RecordingStudio::Denial)` before reading `code`. Do not use `respond_to?(:code)`. `Stripe::StripeError` defines `#code`.
- Core stores the fields and does not interpret them. It defines no codes. A consumer such as the API gem owns its registry and allowlist.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-760).

## [7.5.0] - 2026-11-17

### Added

* From 7.5.0 `root_recording_id` is DB-enforced: every child's root equals its parent's root; parentless rows are their own root. Readers may trust it.
* `RecordingStudio::TestHelpers#assert_root_invariant!` reports rows that break that rule. Require `recording_studio/test_helpers` and include the module.

### Changed

* A root insert assigns `id` with `SecureRandom.uuid` when `id` is blank, then sets `root_recording_id = id` before the INSERT. The after-create update is gone. Children still copy the parent's root. A missing parent does not make a root. `root: true` and `create_root_recording!` still decide that.
* Development Gemfile pins `flat_pack` tag `v0.1.366`. The dummy Gemfile pins tag `v0.1.377`. The gemspec floor stays `>= 0.1.315`.

### Upgrade notes

- Host apps must run the migration. It repairs existing rows from the parent chain, then sets `root_recording_id` `NOT NULL`, adds a unique index on `(id, root_recording_id)`, a deferred foreign key `(parent_recording_id, root_recording_id)`, and a check that a parentless row is its own root. No triggers.
- Fresh installs get the same migration from `db/install_migrate`.
- A cross-root move still uses `lock_for_move!`, `update_all` on `descendant_ids`, then `update!`. Forgetting the descendants fails at commit.
- No public API change. Hosts that copy the development git pin should use tag `v0.1.366`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-750).

## [7.4.0] - 2026-11-16

### Added

* `Recording.within(recording)` returns that recording's tree, including itself. A root uses `for_root` and does not walk. A nested recording joins the subtree walk, so later `of_type`, `kept`, and `order` still apply.
* Keyset pages on recordings: `newest_first`, `older_than_cursor`, `newer_than_cursor`, `cursor_for`, and `cursor_point`. The order is `created_at DESC`, `id DESC`. Cursors use the same url-safe Base64 JSON encoding as events.

### Performance

* Add `index_rs_recordings_on_root_type_created_at_id` on `recording_studio_recordings (root_recording_id, recordable_type, created_at, id)`, newest first, with no `WHERE` clause. A root plus type page can use this index instead of walking every descendant.

### Upgrade notes

- Run the migration. Fresh installs get the same index from `db/install_migrate`.
- `index_rs_recordings_on_root_and_recordable` stays for `recordable_id` lookups under a root.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-740).

## [7.3.0] - 2026-11-16

### Added

* `RecordingStudio::Services::BaseService.handles` and `.reraises` turn declared exceptions from `perform` into failures. Core declares none. A subclass keeps its ancestors' classes and appends its own. `reraises` wins when both lists match. `handled_failure` defaults to `failure(exception)`. `failure` accepts `value:`.

### Upgrade notes

- No migration. A service that declares nothing behaves as in 7.2.0.
- Moving an outer `call` rescue into `handles` runs after hooks for those failures, and around hooks receive the Result. RecordingStudioLibrary's outer rescue is one of those.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-730).

## [7.2.0] - 2026-11-16

### Performance

* `Recording#recordables` keeps the first-seen version list in SQL. On one recording with 50,031 events and 13 versions, `recordables(all: true)` went from 1,469 ms to 1.5 ms (median of 5 runs).
* Add `index_rs_events_on_timeline` on `recording_studio_events (occurred_at, created_at, id)`, newest first, for cross-root recent events.

### Upgrade notes

- Run the migration. Fresh installs get the same index from `db/install_migrate`.
- Callers of `recordables` do not change.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-720).

## [7.1.0] - 2026-11-16

### Added

* `RecordingStudio::Services::BaseService` subclasses can override `hook_result` and `hook_subject`. Hooks then see a redacted result, an alternate service object, or both. `call` still returns the real result. The defaults return the result and the service, so existing hooks see the same objects as 7.0.0.

### Security

* Bump locked `msgpack` to 1.8.7 and `puma` to 8.1.1 for CVE-2026-126366 and the Puma advisories fixed in 8.0.3.

### Upgrade notes

- No migration.
- Override `hook_result` when a result carries a secret. Override `hook_subject` when the service object carries one. The subject must still answer `is_a?` and `kind_of?` for the real service class.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-710).

## [7.0.0] - 2026-11-14

### Added

* A recordable can declare `one_per_parent: true`, or `one_per_parent: ["Workspace"]`
  for named parent types. `RecordingStudio.declare_single_child(child_type, under:, key:)`
  registers the same rule when another gem owns the child class. The same key
  replaces that rule. The registry lives outside the reloader.
* Creating that child locks the parent `FOR UPDATE` (the 6.11 order otherwise
  stays: parent first, root read with no row lock) and raises
  `RecordingStudio::SlotTaken` when any recording of that type already sits
  directly under the parent. Trashed rows count. `revise` of the occupant
  still replaces its recordable. `lock_for_move!` raises `SlotTaken` when the
  destination slot is taken. `record_events!` is unchanged.
* `rails generate recording_studio:single_child_index` writes a partial unique
  index on `(parent_recording_id, recordable_type)` for child types that are
  single under every parent. The `WHERE` list is fixed when the generator runs.

### Changed

* `RecordingStudio.root_recording_for` only finds a root recording. It returns `nil` when that recordable has no root, and it does not write.
* `RecordingStudio.create_root_recording!(recordable, actor: nil, impersonator: nil, metadata: {})` creates that root through the same write path as `record!`. A later call returns the existing root and does not append another event. Two concurrent creates leave one root and one event.

### Upgrade notes

- Breaking. No migration for the root split.
- Lookup call sites keep `root_recording_for` and handle `nil`.
- Seeds, setup, and request paths that created a root by looking it up call `create_root_recording!` with an actor.
- Run `rails generate recording_studio:single_child_index` and migrate after
  declaring a type with `one_per_parent: true`.
- Company, Identity, and Publishable: see
  [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-700).

## [6.15.0] - 2026-11-14

### Added

* `RecordingStudio::Recording#kept?` reports whether one recording passes the
  registered kept filters. With none registered it is true.
* `register_recording_filter` accepts an optional `predicate:` callable. It
  receives the recording and returns `true` or `false`. When every filter has
  a predicate, `kept?` runs them in memory and does not query. Otherwise a
  saved recording runs `self.class.kept.where(id: id).exists?`. A new record
  uses the predicates when every filter has one, and is kept when any filter
  has none. Re-registering a name still replaces that filter and keeps its place.

### Upgrade notes

- No migration.
- `kept_sql` is for runtime queries only. Never use it in migrations, index
  definitions, or anything evaluated once at boot or migrate time. It reflects
  only the filters registered at that moment, and can be `1=1`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-6150).

## [6.14.0] - 2026-11-14

### Added

* `RecordingStudio.register_recording_filter` stores one named answer to
  "is this recording kept?". The block filters a relation. `sql:` returns the
  same condition for a quoted table name or join alias. Registering the same
  name again replaces that filter and keeps its place. `unregister_recording_filter`
  removes one name.
* `RecordingStudio::Recording.kept` applies the registered filters in
  registration order. With none registered it returns every recording.
* `RecordingStudio.kept_sql` joins those SQL fragments with `AND`, each wrapped
  in parentheses. With none registered it returns `1=1`.

### Upgrade notes

- No migration. Core registers no filters, so `kept` and `kept_sql` match
  every recording until an addon registers one.
- Register from the addon engine initializer. The registry lives outside the
  reloader. `to_prepare` runs on every reload and will register again.
- Tree walks, locks, `record_events!`, and event root sync stay unfiltered.
  There is no `default_scope`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-6140).

## [6.13.0] - 2026-11-14

### Added

* `RecordingStudio.record_events!(entries)` appends events to existing recordings
  in one INSERT and returns `RecordingStudio::Event` objects in input order.
  It locks those recordings `FOR UPDATE` in id order and does not lock the root.
  Actor, impersonator, metadata, `authorize_write!`, and `before_record` /
  `after_record` match `record!`. One invalid or unauthorized row inserts nothing.
  `events_count` is updated once per recordable after commit. Passing
  `idempotency_key` raises. This version does not create recordings or swap
  recordables.

### Upgrade notes

- No migration.
- Gems that bulk-insert `recording_studio_events`, including Accessible's
  `DeletedAccessEventInsert`, call `record_events!` instead. Stop calling
  `RecordingStudio.send(:instrument_event, event)`, stop scheduling
  `events_count` by hand, and stop taking `FOR UPDATE` on the root.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-6130).

## [6.12.0] - 2026-11-14

### Changed

* `recordings_query` preloads the polymorphic recordable. A list that reads
  `name`, `title`, `type_label`, or `summary` uses that preloaded record.
  The extra queries are one per recordable type on the page, and they stay
  the same as the page grows.
* `recording.recordables` reads 50 events unless you pass `limit:`. Order is
  `occurred_at`, `created_at`, then `id`, oldest first. The array responds to
  `next_cursor`. Pass that string as `cursor:` to read the next newer page.
  `all: true` returns the full distinct history. The current recordable stays
  in the result. A page after the last event is empty.

### Upgrade notes

- No migration.
- Callers that need every snapshot pass `recordables(all: true)`.
- `all: true` does not take `limit:` or `cursor:`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-6120).

## [6.11.0] - 2026-11-14

### Changed

* Writes no longer take `FOR UPDATE` on the root recording. A create locks the
  parent `FOR SHARE`. An update locks that recording `FOR UPDATE`. The root
  row is read with no row lock.
* `RecordingStudio.lock_for_move!(recording, to_parent:, to_root:)` locks a
  parent or root change. It locks the two roots in id order, then the
  recording, the target parent, and the current descendants in id order.
  Call it inside the move transaction before changing parent or root.

### Upgrade notes

- No migration.
- Moveable and any other gem that changes `parent_recording_id` or
  `root_recording_id` calls `lock_for_move!` in that transaction, `update_all`s
  the returned `descendant_ids`, then `update!`s the returned recording so
  event roots follow. `update_all` on its own does not rewrite events.
- Roll the transaction back and retry when `RecordingStudio::MoveConflict`
  is raised.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-6110).

## [6.10.0] - 2026-11-14

### Changed

* Recording tree walks read descendants and ancestors in SQL.
  The descendant recursive step follows `parent_recording_id` and applies
  `root_recording_id` only on the seed. A limited `subtree_recordings` page
  reads one level at a time, ordered by depth then id, and stops when the
  page is full. A limited `recordings_with_descendants` with no descendant
  filter returns recordings that have a child, smallest id first.

### Fixed

* Ancestor and descendant walks raise `RecordingStudio::TreeWalkError` when
  they repeat a recording or pass a depth of 1000. A cycle no longer runs
  until the statement times out. A limited subtree page raises when the page
  itself reaches the cycle or the depth cap.

### Upgrade notes

- No migration for the tree walk. Acyclic trees shallower than 1000 return the same rows.
- Descendants stay ordered by depth, then id. `ancestor_ids` stays
  nearest-first, and `ancestors` stays root-first.
- A limited subtree page keeps that order and does not read levels past the page.
- A limited `recordings_with_descendants` with no descendant filter is the recordings that have a child, ordered by id.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-6100).

## [6.9.0] - 2026-11-14

### Changed

* `recording_studio_events.root_recording_id` is required. It is set from the
  recording's root when the event is written. A cross-root move that saves a
  new `root_recording_id` rewrites that column for the recording and its
  subtree in the same transaction.
* Root-wide `events_query` reads `root_recording_id` on events. It returns 50
  events unless `limit:` is passed, ordered by `occurred_at`, `created_at`,
  and `id`, newest first. Pass `cursor:` from `RecordingStudio::Event.cursor_for`
  to read the next page. `offset:` is gone. There is no total count.
* `RecordingStudio::Event.for_root` filters on `root_recording_id` and does not
  join recordings.

### Upgrade notes

- Run the new migration. It backfills `root_recording_id` and adds the root
  timeline and impersonator indexes.
- Replace `events_query(..., offset:)` with `cursor:`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-690).

## [6.7.1] - 2026-11-13

### Fixed

* `extend_model` and `extend_controller` apply again after a development reload.
  The dedupe key was the class name, so a reloaded `Recording`, `Event`, or
  `ApplicationController` skipped the block. The key is now the class object
  and the extension block. A class that was not reloaded still receives each
  block once.

### Changed

* Development and dummy Gemfiles pin `flat_pack` tag `v0.1.356`. The gemspec floor stays `>= 0.1.315`.

### Upgrade notes

- No migration. In development, registered model and controller extensions show up on the reloaded class.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-671).

## [6.7.0] - 2026-11-12

### Added

* `RecordingStudio::GateDecision` and `RecordingStudio.check_gate` for named
  allow and deny checks. A gate allows when it has no enabled checks, or when
  every enabled check allows. The first deny is returned with that check's
  redirect and reason. An unexpected return or a raised error denies, logs a
  warning, and is reported with `Rails.error.report` when `Rails.error` is
  available (`handled: true`, context `gate` and `check`). Core does not redirect.
* `RecordingStudio.register_gate`, `unregister_gate`, `gate_registered?`,
  and `gate_checks`. Registering the same gate and check again replaces it
  and logs a warning. `RecordingStudio::Gates.reset!` clears the registry
  and `config.gate_overrides`.
* `config.gate_overrides` changes a named check's priority or disables it.
  Unknown check names are ignored and logged.
* A gate name that does not match `<gem>.<gate>`
  (`/\A[a-z0-9_]+(\.[a-z0-9_]+)+\z/`) warns once and is still accepted.

### Upgrade notes

- No migration. `authorize_write` and hooks are unchanged.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-670).

## [6.6.0] - 2026-11-10

### Added

* `recording_studio_page_nav_left` writes `content_for :page_nav_left`.
  The default layout renders that HTML in the top nav's left slot, before
  the back row when both are present. Either one draws the top nav on its
  own. `FlatPack::TopNav`'s left section is already
  `flex items-center gap-2`, so the two siblings sit side by side with no
  extra wrapper.

### Upgrade notes

- No migration. Pages that do not set the slot stay the same.
- Call `recording_studio_page_nav_left { ... }`, or set
  `content_for :page_nav_left`, to add custom HTML before back and close.
- A host layout that replaces the default reads
  `content_for(:page_nav_left)` and renders it in `nav.left` before
  the back row.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-660).

## [6.5.0] - 2026-11-05

### Behavior change

* Breaking default for hosts without `config.authorize_write`:
  `RecordingStudio.record!` raises `RecordingStudio::AuthorizationError`.
  A missing actor raises `RecordingStudio::ActorRequired`. Hosts that already
  set an authorizer and supply an actor are unchanged. Opt out with
  `config.allow_unauthorized_writes = true`.

### Added

* `config.allow_unauthorized_writes` (default `false`). Set `true` only to keep
  the old open writes when no authorizer or actor is configured.

### Upgrade notes

- Hosts that already set `config.authorize_write` and supply an actor on writes
  need no change.
- Hosts that never set `authorize_write` (or that omit an actor) will see
  `AuthorizationError` or `ActorRequired` until they set both, or set
  `config.allow_unauthorized_writes = true`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-650).

## [6.4.0] - 2026-11-05

### Removed

* `Configuration#instrumentation_enabled` and `#instrumentation_enabled=`
  (the compatibility alias for `event_notifications_enabled`).

### Upgrade notes

- Rename YAML and Ruby config `instrumentation_enabled` to
  `event_notifications_enabled`. A leftover YAML key warns and is ignored.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-640).

## [6.3.2] - 2026-11-05

### Changed

* The gemspec requires `rails` >= 8.1.4.1. Development and test still
  resolve the lockfile Rails version.
* CI runs `bundler-audit`, Brakeman, and `importmap audit` from
  `.github/workflows/security.yml` against `test/dummy`.

### Upgrade notes

- Hosts on Rails older than 8.1.4.1 need to move to that patch or newer.
- `flat_pack` stays `>= 0.1.315`. Development still pins tag `v0.1.315`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-632).

## [6.3.1] - 2026-11-05

### Changed

* Config load still swallows `StandardError` from `config_for(:recording_studio)`
  and `config.x.recording_studio`. Those failures now go through
  `RecordingStudio::Warnings.warn` with the source name, error class, and
  message. A missing `config/recording_studio.yml` stays silent. Defaults stay
  in place.

### Upgrade notes

- No migration. Hosts that already had a bad YAML file or `config.x`
  hash keep booting; they now see a warning instead of a silent skip.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-631).

## [6.3.0] - 2026-10-27

### Added

* Built-in backdrop at `app/assets/images/recording_studio/default_background.svg`.
  `RecordingStudio::DEFAULT_BACKGROUND_IMAGE` is
  `"recording_studio/default_background.svg"`. The engine adds
  `app/assets/images` to the asset load path and, when the host exposes
  `config.assets.precompile`, precompiles that file. Sprockets and Propshaft
  both serve `image_tag("recording_studio/default_background.svg")` with no
  host setup.
* `RecordingStudio.configuration.default_background_image` defaults to that
  path. Hosts set it with `RecordingStudio.configure`,
  `config/recording_studio.yml`, or `config.x.recording_studio`. Other gems
  read the same value.
* `recording_studio_default_background_image` returns the configured path.
* `recording_studio_background_image` with no argument, `true`, or `:default`
  opts the page into that shared image. A string path uses that image for
  the page only. `nil`, `false`, or a blank string leaves the page unchanged.
* The default layout treats a `content_for :background_image` value of
  `"true"` or `"default"` as the shared image, and `"false"` as no image.
  Any other non-blank string is a custom path. A missing slot still renders
  no backdrop.

### Upgrade notes

- No migration. Pages that do not opt in look the same.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-630).

## [6.2.0] - 2026-10-28

### Added

* `recording_studio_background_image` writes `content_for :background_image`.
  The default layout passes that URL to `FlatPack::PageLayout`'s `background`
  slot as a decorative image (`alt=""`, `loading="lazy"`). Flatpack paints it
  as the blurred page backdrop. A blank URL leaves the page unchanged.
* `recording_studio_page_width` writes `content_for :page_width`. The default
  layout passes that value to `FlatPack::PageLayout` as `width:`. Allowed
  values are `:narrow`, `:default`, `:wide`, and `:full`. A blank value stays
  `:default`.

### Upgrade notes

- No migration. Pages that do not set either slot look the same.
- Call `recording_studio_background_image(url)`, or set
  `content_for :background_image, url`.
- Call `recording_studio_page_width(:wide)`, or set
  `content_for :page_width, :wide`. The same names work for `:narrow` and
  `:full`.
- A host layout that replaces the default reads
  `content_for(:background_image)` and `content_for(:page_width)`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-620).

## [6.1.0] - 2026-10-26

### Added

* `recording_studio_page_nav_right` writes `content_for :page_nav_right`.
  The default layout renders that HTML in the top nav's right slot, before
  `page_nav_button_group` when both are present. Either one draws the top
  nav on its own. `FlatPack::TopNav`'s right section is already
  `flex items-center justify-end gap-2`, so the two siblings sit side by
  side with no extra wrapper.

### Upgrade notes

- No migration. Existing `register_page_nav` screens stay the same.
- Call `recording_studio_page_nav_right { ... }`, or set
  `content_for :page_nav_right`, to add a custom control beside the button
  group.
- A host layout that replaces the default reads
  `content_for(:page_nav_right)` and renders it next to
  `page_nav_button_group`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-610).

## [6.0.3] - 2026-10-26

### Changed

* Requires `flat_pack` >= 0.1.315. Development and test pin tag `v0.1.315`.
* The default layout top nav is `FlatPack::TopNav::Component.new(padding: :none, size: :lg)`.
  The header carries `data-fp-top-nav-padding="none"` and `data-fp-top-nav-size="lg"`.
* Round back and close buttons use `flat_pack_page_nav(round: true, style: :default, ...)`.
  The rendered buttons carry `data-fp-style="default"`.
* An outlined `page_nav_button_group` uses Flatpack's default surface fill and border.

### Upgrade notes

- Pin `flat_pack` tag `v0.1.315` and run `bundle update flat_pack`.
- Pass `size: :lg` on a host `FlatPack::TopNav` that follows the default layout.
- Pass `style: :default` on every `flat_pack_page_nav(round: true, ...)` call.
- Flash still renders with `FlatPack::Alert`. `FlatPack::Flash` stays opt-in.
- `DateInput` and `DateRangeInput` keep the same public kwargs and HTML.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-603).

## [6.0.2] - 2026-10-26

### Fixed

* Host stylesheets load `flat_pack/variables`, `flat_pack/application`, and
  `flat_pack/rich_text` before the Tailwind sheet. The viewport meta includes
  `viewport-fit=cover`. The dummy Tailwind entry scans the installed gem and
  leaves font and radius tokens in `flat_pack/variables`. `application.js`
  calls `initLocalTimes`.
* Dummy cards use Flatpack's default card padding. Section titles inside a
  card use `size: :md` and `spacing: :none`. Stacked blocks use `Grid` or
  `Collection` gap. Flatpack components do not take margin utilities such
  as `mb-4`. Form actions use `Collection` `layout: :wrap`.

### Upgrade notes

- Link the three Flatpack stylesheets, then the host Tailwind sheet.
- Add `viewport-fit=cover` to the viewport meta tag.
- Point Tailwind `@source` at the gem. Do not copy `--font-*` or `--radius-*`
  into the host sheet, and do not add `--color-fp-*`.
- Import `initLocalTimes` from `flat_pack/local_time` and call it on
  `DOMContentLoaded` and `turbo:load`.
- Do not pass `padding: :none` on a card to inset its header. Omit it.
  Inside a card, pass `SectionTitle` `size: :md, spacing: :none`.
  `class: "my-0"` does not override the title's spacing.
- Do not pass margin utilities on Alert or other Flatpack components.
  Alert, Breadcrumb, PageTitle, and `page_nav_button_group` have no spacing prop.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-602).

## [6.0.1] - 2026-10-26

### Changed

* Requires `flat_pack` >= 0.1.311. Development and test pin tag `v0.1.311`.
  `view_component` resolves to 4.19.0 (`>= 4.14`, `< 5`).

### Upgrade notes

- Pin `flat_pack` tag `v0.1.311` and run `bundle update view_component`.
  Render each component instance once. A second render raises
  `ViewComponent::ReusedInstanceError`. Remove
  `include ViewComponent::ExperimentallyCacheable`. See
  [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-601).

## [6.0.0] - 2026-10-23

### Breaking

* The default layout is `FlatPack::PageLayout` (`width: :default`). The
  top bar uses the default `top_nav_width: :content` and the default
  `content_scroll: :below`, so the row matches the column and sits above
  the title. `FlatPack::TopNav` uses `padding: :none`. Back and close come
  from `flat_pack_page_nav(round: true)` / `flat_pack_page_nav_tag` as two
  round buttons. Page actions come from `register_page_nav` and one
  `page_nav_button_group` (`variant: :outlined`, ghost `sm` for every role,
  `collapse: :menu`) on the right. Below 768px that group is the only phone
  menu. The title and subtitle render as `FlatPack::PageTitle`. `<html>` is
  `data-theme="rounded"`.
* `recording_studio_page_nav`, `recording_studio_page_nav_right`, and the
  `page_nav_*` content_for slots are removed. Views set `content_for :title`
  and `content_for :subtitle`.
* Requires `flat_pack` >= 0.1.310. There is no compatibility shim.

### Changed

* Development and test pin `flat_pack` to tag v0.1.310. The dummy sign-in
  card passes `background: :shaded`, and page titles use `slot`. The dummy
  Tailwind file sources Flatpack components and helpers and does not fork
  `--color-fp-*`.

### Upgrade notes

- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-600).

## [5.1.0] - 2026-10-23

### Added

* `recordings.event_created` payloads include `metadata`, a frozen copy of the event's metadata with
  string keys. It is `{}` when that metadata is nil or empty. Existing payload keys,
  `schema_version`, and actor and impersonator semantics are unchanged.

## [5.0.0] - 2026-10-21

### Breaking

* `RecordingStudio::UsesDefaultLayout` is removed. Engine and host controllers
  call `recording_studio_layout { Gem.configuration.layout }`. The macro defines
  `recording_studio_resolved_layout` and declares
  `layout :recording_studio_resolved_layout`, so subclasses inherit it through
  Rails. `include` no longer has to run again on each subclass.
* Lookup order is the block's setting when it is not `nil`, then
  `RecordingStudio.configuration.layout` when that is not `nil`, then
  `RecordingStudio::DEFAULT_LAYOUT` (`"recording_studio/default_layout"`).
  `RecordingStudio::ApplicationController` uses that same default. It no longer
  falls back to `"application"`.
* A layout callable is invoked as `call(controller:)` only. It returns a
  String (that layout), `nil` (try the next level), or `false` (no layout).
  A positional parameter raises `ArgumentError`. `configuration.layout = false`
  is allowed and means no layout.
* `layout "name"` or `layout false` on a controller still replaces the
  inherited resolver.
* `recording_studio/action_layout` is removed, along with
  `recording_studio/shared/page_nav` and the dummy action-layout demo.
  Show, new, and edit screens use the default layout.
* The default layout keeps back and anchor only. It no longer reads
  `:body_theme`, `:seo_image`, or page-nav icon, style, and size slots.
  `recording_studio_seo_image` is removed. `:title`, `:head`,
  `:seo_description`, back and anchor URL and label, `:page_nav_right`,
  Flatpack stylesheets, and flash alerts stay, because gem views set them.
* `flat_pack` (>= 0.1.275) is a required dependency. The default layout
  renders `FlatPack::PageNav::Component` for back and anchor and drops the
  no-Flatpack fallback. `flat_pack` is not on RubyGems. The gemspec declares
  the dependency; the Gemfile pins
  `https://github.com/bowerbird-app/flatpack.git` tag `v0.1.275`.

### Added

* `RecordingStudio::Layout.hardcoded_layout_paths(root, ignore: [])` and
  `rake recording_studio:check_layouts` report controllers that hard-code
  `layout "recording_studio/..."`.
* Host layout contract in `docs/layouts/default_layout.md`: `content_for`
  slots, Flatpack stylesheets, and flash alerts gem views rely on.
  `FlatPack::SidebarLayout` is the application shell. Flatpack does not ship
  a `PageLayout` component; the page shell is `recording_studio/default_layout`.

### Upgrade notes

- Replace `include RecordingStudio::UsesDefaultLayout` with
  `recording_studio_layout`. See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-500).

## [4.7.1] - 2026-10-20

### Fixed

* The default layout page nav uses Flatpack's ordered row API (`with_back`,
  `with_close`, `with_item`). `page_nav_back_url` is the back control's href.
  Slot labels are tooltips. This requires `flat_pack` >= 0.1.274.
* The dummy sign-in card uses `FlatPack::Card` style `:shaded`. Flatpack
  0.1.275 rejects `:elevated`.

### Added

* `RecordingStudio.configuration.layout` sets the layout for core controllers
  that serve views. A String is a layout name. A lambda or proc is called with
  `controller:`. Leave it unset to keep the current layout.

### Changed

* Development and test pin `flat_pack` to tag v0.1.275.

### Upgrade notes

- No migration is required. Host apps need no change unless they override a
  core layout or the page nav partial.
- Hosts that copy `recording_studio/shared/_default_layout` or pass removed
  `FlatPack::PageNav` keywords (`back_icon`, `back_label`, `back_style`,
  `back_size`, `anchor_icon`, `anchor_label`, `anchor_href`, `right_slot`)
  must use the Flatpack >= 0.1.274 row API.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-471).

## [4.7.0] - 2026-10-14

### Added

* `RecordingStudio::Translation.register_shipped_english(path)` so addon
  engines can contribute their own `config/locales/en.yml` to the final
  shipped-English fallback table (deep-merged with base, de-duplicated by
  expanded path; missing or malformed files skipped; registrations persist
  across reload; boot-time registration only)
* README / API docs for engine initializer usage, RecordingStudio `>= 4.7`,
  and an optional `respond_to?(:register_shipped_english)` guard

### Upgrade notes

- No migration is required. Host apps need no change.
- Addon engines that ship `recording_studio.<gem>.*` English should call
  `RecordingStudio::Translation.register_shipped_english` from an engine
  initializer at boot (typically
  `before: "recording_studio.load_shipped_english"`), not at request time, so
  keys remain available after the loaded `:en` backend is pruned. Pin
  RecordingStudio `>= 4.7`, or guard with
  `respond_to?(:register_shipped_english)`.
- Fallback order is unchanged: loaded `:en`, then caller `default:`, then the
  merged shipped table. Present keys stay byte-identical to `I18n.t`.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-470).

## [4.6.1] - 2026-10-14

### Added

* Boot and reload coverage for the eager-loaded gem English table (initializer
  load and `to_prepare` reset); missing shipped `en.yml` returns an empty
  frozen table and `RecordingStudio.t` matches `I18n.t`

### Upgrade notes

- No migration or host code change is required. Runtime behavior is unchanged
  from 4.6.0.

## [4.6.0] - 2026-10-13

### Added

* English fallback for shipped `recording_studio.*` keys when the active locale
  has no translation: `RecordingStudio.t` / `RecordingStudio::Translation.t`
  resolve the loaded `:en` translation via `locale: :en` (host English
  overrides included), then the caller's `default:`, then an eager-loaded,
  deep-frozen copy of the gem's own `config/locales/en.yml` (reset on Rails
  code reload)
* Layout / page-nav views and `Labels.empty_label` look up copy through
  `RecordingStudio.t` so fallback English comes from the loaded `:en` backend
  or the gem-shipped table (no hand-copied Ruby string defaults that can drift)
* Behavioral coverage: a locale with no translations renders loaded English on
  default layout, non-FlatPack page-nav fallback, pure HTML chrome fallback,
  action page nav, and Labels; a boot-loaded host French override wins on real
  renders; English renders stay identical to prior gem English; keys deleted
  from the loaded backend still render the gem-shipped English (not
  "Translation missing", not a 500)

### Upgrade notes

- No migration or host code change is required for English.
- Hosts that enable raise-on-missing translations no longer raise for
  gem-shipped `recording_studio.*` keys looked up through `RecordingStudio.t`
  (or the call sites above) when loaded `:en` or the gem-shipped table has the
  key. Host overrides in the active locale still win; host `:en` overrides win
  on the loaded-English fallback step.
- Partial pluralization in a non-English locale (for example French with only
  `one`) still raises `I18n::InvalidPluralizationData` — the English fallback
  does not fill missing plural keys.
- A missing `_html` key with a non-interpolating caller `default:` stays
  unsafe like view `t`. An interpolating caller `default:` escapes args and
  returns `html_safe` (stricter than view `t`).
- `en.yml` is unchanged. Prefer `RecordingStudio.t` for gem keys when adding
  new call sites so missing locales keep the same fallback.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-460).

## [4.5.0] - 2026-10-12

### Added

* English Rails I18n key for the Labels empty marker
  (`recording_studio.core.labels.empty` → `"—"`)
* `RecordingStudio::Labels.empty_label` resolves the empty marker through
  `I18n.t` at call time (honors `I18n.locale`; not memoized)
* Host English override coverage: test-only fixture
  `test/dummy/test/locales/core_host_override.en.yml` plus an integration test
  that appends it last to `I18n.load_path`, reloads, asserts nested
  `recording_studio.core.*` keys win on layout demo and Labels, then restores
  the load path
* Locale regression: every `lib/**/*.rb` file must not mention
  `i18n.load_path` / `I18n.load_path`
* Non-FlatPack PageNav fallback render test asserts literal English chrome

### Changed

* `Labels.name_for` / `label_for` / `type_label_for` / `type_plural_label_for` /
  `title_for` return the I18n-resolved empty label when the recordable is
  blank (English output unchanged). The public `EMPTY_LABEL` constant remains
  the English `"—"` literal for hosts that reference it directly.
* Those helpers return an unfrozen I18n string, not the frozen `EMPTY_LABEL`
  constant object — identity / `frozen?` checks against the constant no longer
  hold. Compare with `Labels.empty_label` instead.
* Layout / page-nav `t(...)` calls pass `default:` with the original English
* `.release-please-manifest.json` aligned to the shipped gem version

### Fixed

* `Labels.label_for` is a module function again (the `alias` after
  `module_function` left only an instance method, so
  `RecordingStudio::Labels.label_for(...)` raised `NoMethodError`)
* `Recording#name` / `Recording#label` compare against `Labels.empty_label`
  (call-time) so a translated empty marker still falls back to the type label

### Upgrade notes

- No migration or host code change is required for English.
- To translate or override the empty label, set
  `recording_studio.core.labels.empty` in the host's locale files.
- Prefer `Labels.empty_label` (or the label helpers) over comparing against
  `Labels::EMPTY_LABEL` when the active locale may not be English, and do not
  rely on object identity or `frozen?` against the constant.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-450).

## [4.4.0] - 2026-10-09

### Added

* English Rails I18n keys for static interface copy in the gem's own layout
  shells and `page_nav` partial (`config/locales/en.yml` under
  `recording_studio.core`)

### Changed

* Default PageNav labels and nav aria-labels in
  `recording_studio/shared/_default_layout` and
  `recording_studio/shared/_page_nav` resolve through `t(...)` (English output
  unchanged)

### Upgrade notes

- No migration or host code change is required for English.
- To translate or override the defaults, add keys under
  `recording_studio.core.navigation` in the host's locale files.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-440).

## [4.3.0] - 2026-10-08

### Added

* Shared layout shells under `app/views/recording_studio/shared/` —
  `default_layout` is now a thin public wrapper over
  `shared/_default_layout` (rendered output unchanged from 4.2.x)
* `rails g recording_studio:views RESOURCE` FlatPack scaffold templates

### Upgrade notes

- 5.0.0 removes the TopNav layout added in this release. See
  [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-500).

## [4.2.1] - 2026-09-02

Cloud Agent install no longer fails a warm environment rebuild. Skills still
fetch at Build.

### Added

* `.cursor/environment.json`, `.cursor/install.sh`, `.cursor/fetch-skills.sh`,
  and `.cursor/start.sh` for Cloud Agent Builds

### Fixed

* `.cursor/install.sh` skips apt, ruby-build, db:prepare, and tailwind when
  Ruby, bundle, and Postgres are already usable. A skippable provision
  failure no longer fails the Build. Fetch-skills always runs last.

### Upgrade notes

- No host or schema changes. Rebuild the Cloud Agent environment with Draft
  off so Build loads the pack.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-421).

## [4.2.0] - 2026-08-21

### Added

* `RecordingStudio::Capabilities.include_for(:name, **options, &block)` enablement factory
* Dummy `RecordingStudio::Capabilities::Commentable.to` wrapper as the host include verb

### Changed

* Hosts enable mixin capabilities with `include RecordingStudio::Capabilities::<Name>.to(**opts)`
* Dummy commentable enablement moved from `.with` to `.to`

### Migration Notes

- Installing a mixin gem still does not enable the capability; per-type opt-in is unchanged.
- Parent rules stay on `recording_studio_recordable`.
- Mixin authors should wrap `include_for` as a thin `.to`. Option validation and `register_capability` stay in the mixin, not in core.
- Direct `enable_capability` / `set_capability_options` calls still work.
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-420).

## [4.1.0] - 2026-08-20

### Added

* `shared:` on `recording_studio_recordable` for root types that are domain forests rather than owned buckets
* `RecordingStudio.shared_root_type?`, `shared_root_types`, `shared_root_declarations`, `shared_root?`, and `shared_root_tree?`
* `recording.shared_root?` and `recording.shared_root_tree?` tree helpers

### Changed

* capability-owned children can no longer use a shared root as a direct parent; domain children still can via `allowed_parent_types`

### Migration Notes

- Existing roots are unchanged (`shared:` defaults to `false`).
- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-410) to declare a Messages-style shared root.
- Enable Accessible and other capability-owned children on objects below the shared root, not on the shared root itself.

## [4.0.0] - 2026-08-15

### ⚠ BREAKING CHANGES

* remove `Recording.default_scope` ordering; use `Recording.recent` (or an explicit `order:`) when newest-first is required
* make `RecordingStudio::Event` append-only (AR update/destroy raise); purge history with SQL `delete_all` or recording `dependent: :delete_all`
* reject Relation/Arel/proc recordable query escape hatches unless `config.allow_unsafe_recordable_queries = true` or `allow_unsafe_recordable_query: true`
* `revert` requires `to_recordable` to appear in that recording's event history
* remove template `RecordingStudio::Services::ExampleService`

### Added

* unique root-recording index per recordable (`parent_recording_id IS NULL`)
* composite indexes for root/parent/recordable lookups and event timeline/actor/action filters
* recursive CTE tree helpers for ancestors/descendants
* `config.require_actor`, `config.authorize_write`, `config.max_metadata_bytes`, `config.allow_unsafe_recordable_queries`
* `before_record` / `after_record` hooks on `RecordingStudio.record!`
* race-safe `root_recording_for` and idempotent event create via `RecordNotUnique` rescue
* shared warning helpers, metadata normalization, and query relation window helper

### Changed

* recording destruction uses `dependent: :delete_all` for events so intentional purges bypass append-only AR guards
* Labels body-snippet naming is declaration-driven instead of hard-coded Comment type lists
* install migrations include hardened indexes; incremental `harden_recording_studio_indexes_and_constraints` migration is idempotent

### Migration Notes

- See [docs/UPGRADING.md](docs/UPGRADING.md#upgrading-to-400) for the `3.x` to `4.0.0` upgrade path.
- Run `rails g recording_studio:migrations` (or install the harden migration) and `rails db:migrate`.
- Replace implicit `Recording` ordering with `.recent` or explicit order hashes.
- Opt in to unsafe recordable query APIs where addon code passes Relation/Arel/procs.
- Enable `config.require_actor = true` and optionally `config.authorize_write` in production hosts.

## [3.0.3] - 2026-07-20

### Changed

* bump gem version to `3.0.3`
* refresh dummy app bundle references to track the current engine version
* align maintainer documentation and markdown guidance with the current release state

## [3.0.2] - 2026-07-20

### Changed

* bump gem version to `3.0.2`
* refresh dummy app bundle references to track the current engine version
* align maintainer documentation and markdown guidance with the current release state

## [3.0.1] - 2026-06-26

### Added

* add shared default layout (`recording_studio/default_layout`) with `RecordingStudio::UsesDefaultLayout` concern and `RecordingStudio::LayoutHelper` for addon gems
* add `docs/layouts/default_layout.md` with full usage guide and slot contract reference
* add dummy app demo route at `/layout_demo` showing default layout with PageNav, right slot, and head metadata
* add test coverage for layout helper, layout rendering, and initializer wiring
* add `RecordingStudio.configuration.app_name` for customizable `<title>` and `og:site_name` fallback (defaults to `"RecordingStudio"`)
* add OpenGraph meta tag support (og:title, og:type, og:url, og:description, og:image, og:site_name) with automatic rendering
* add `recording_studio_seo_description` and `recording_studio_seo_image` helper methods for SEO metadata
* add optional `recording_studio/_default_layout_head` partial auto-detection for sub-gem `<head>` injection

### Migration Notes

- See [docs/UPGRADING.md#adopting-the-shared-default-layout](docs/UPGRADING.md#adopting-the-shared-default-layout) for guidance on adopting the shared default layout in your addon controllers and views.

## [3.0.0](https://github.com/bowerbird-app/RecordingStudio/compare/recording_studio/v2.0.0...recording_studio/v3.0.0) (2026-06-04)

### ⚠ BREAKING CHANGES

* require recordable declarations for configured types and fail closed for capability-owned child recordables
* require addon-owned child recordables to be registered with `source:` and `child_recordables:` and remain non-root

### Features

* enforce declaration-based hierarchy rules across root and child recording creation paths
* derive capability-owned child parent allowances from enabled capabilities and expose new parent-introspection helpers
* add dummy app and test coverage for `commentable` pages owning `RecordingStudioComment` children
* update README, API reference, generated install docs, and upgrade guidance for declaration-enforced hierarchies and capability-owned child recordables

### Bug Fixes

* block undeclared capability-owned child recordables from inheriting root or parent allowance through legacy fallback behavior
* tighten validation and test assertions so invalid child registration and parent allowance failures are isolated correctly

### Migration Notes

- See [docs/UPGRADING.md](docs/UPGRADING.md) for the full `2.0.0` to `3.0.0` upgrade path.
- Host apps must declare every configured recordable type and stop creating child-only recordables as roots.
- Addons that own internal child recordables must register them through `RecordingStudio.register_capability(..., source:, child_recordables:)` and enable the capability on host recordables.

## [2.0.0](https://github.com/bowerbird-app/RecordingStudio/compare/recording_studio-v1.2.0...recording_studio/v2.0.0) (2026-06-02)


### ⚠ BREAKING CHANGES

* remove built-in access control from core

### Features

* add capability framework and release automation ([bc1bc5f](https://github.com/bowerbird-app/RecordingStudio/commit/bc1bc5fb182f0dd23bfe7ed0d992647ec06e6526))
* add feature toggles for legacy move/copyable/device sessions ([7a8f02f](https://github.com/bowerbird-app/RecordingStudio/commit/7a8f02f5c09a30f27c318ec93133b99dae98dba9))
* formalize addon capability contract in docs and registration lifecycle ([b47e733](https://github.com/bowerbird-app/RecordingStudio/commit/b47e733358784018f169ae8eb4d7bbcc6cc74e37))
* remove built-in access control from core ([c6d7f00](https://github.com/bowerbird-app/RecordingStudio/commit/c6d7f0038fb44bb6928e1831545f18c9cf7f2242))
* remove legacy moveable support ([7383c5e](https://github.com/bowerbird-app/RecordingStudio/commit/7383c5ef0c92358368710b27771b6b512cbdd004))


### Bug Fixes

* **ci:** force postgres user in health check ([1b6dbad](https://github.com/bowerbird-app/RecordingStudio/commit/1b6dbad50c83ae383f5e180cfd59e1191eeba4d8))
* **test:** stabilize device session cleanup and ordering assertion ([1ef35d1](https://github.com/bowerbird-app/RecordingStudio/commit/1ef35d1bd4c0055b17eae24ca2acb0b039fc06d8))

## [1.2.0] - 2026-05-15

### Added
- Added cohesive top-level recordable display helpers: `RecordingStudio.recordable_name`,
  `RecordingStudio.recordable_type_label`.

### Changed
- Updated the addon-first docs and dummy method catalog to present identity and display-label helpers as one cohesive
  public API spanning both `RecordingStudio` and `RecordingStudio::Recording`, while keeping older label/title helpers
  available as compatibility aliases.
- Expanded the documentation with an agent-focused API reference that lists public methods, parameters, return values,
  and the intent behind each supported write, query, capability, label, and hook helper.

## [1.1.0] - 2026-05-06

### Added
- Added stable addon-facing helper APIs in core for recordable identity, root-recording relationships, duplication, and
  polymorphic counter cache updates.
- Added explicit addon extension points for per-type recordable duplication strategies and label/presentation formatters.

### Changed
- Refactored `RecordingStudio::Recording` into smaller concerns so hierarchy, query, duplication, counter, identity, and
  presentation responsibilities are easier to extend and audit.
- Separated identity helpers from presentation helpers so addons can resolve types and roots without depending on UI
  label heuristics.
- Documented the addon-first public API surface, trusted extension points, and migration guidance for addon authors.

### Migration Notes
- Prefer `RecordingStudio.recordable_type_name`, `RecordingStudio.resolve_recordable_type`,
  `RecordingStudio.root_recording_or_self`, and `RecordingStudio.assert_recording_belongs_to_root!` in addons instead of
  reimplementing `safe_constantize` or `root_recording || self` patterns.
- Prefer `config.register_recordable_dup_strategy(...)` and `RecordingStudio::Labels.register_formatter(...)` over
  monkey-patching core internals.

## [1.0.1] - 2026-05-04

### Removed
- **BREAKING**: Removed all trash-related functionality from core gem (moved to RecordingStudio_trashable addon).
  - Removed `RecordingStudio::RecordingTrashable` module and related concerns.
  - Removed `RecordingStudio::Capabilities::Trashable` capability.
  - Removed `RecordingStudio::Addons::Trashable` addon loader.
  - Removed `trashed_at` column from recordings table in fresh migrations.
  - Removed `include_children` configuration option (now handled by addon).
  - Removed `trash`, `restore`, and `hard_delete` methods from Recording model.
  - Removed `trashed`, `including_trashed`, and `include_trashed` scopes from Recording model.
  - Removed trash-related counter cache adjustments.
  - Updated dummy app to remove trash functionality references.
- Removed built-in access-control recordables, access services, device-session persistence, legacy feature flags,
  related dummy app flows, and their documentation from core.

### Changed
- Changed `recording_studio:migrations` to install the current core schema by default for fresh apps, with `--full_history` available for older apps that need the historical engine migration chain.
- Updated documentation to note that trash behavior lives in RecordingStudio_trashable addon gem.

## [0.2.0] - 2026-04-09

### Added
- Added legacy feature toggles for built-in extracted capabilities.
- Added runtime addon conflict warnings when addon gems are present while matching legacy built-ins are still enabled.
- Added once-per-process deprecation guidance when legacy built-in features are actively used.

### Changed
- Removed legacy built-in move/movable support in favor of the external moveable addon gem.
- Gated legacy device session tracking so it can be disabled without cookie/session side effects.
- Documented migration guidance for disabling legacy built-ins when using addon gems.
- Refactored recordable naming terminology to prefer `recordable_name`, `recordable_type_label`, `recording.name`, and `RecordingStudio::Labels.name_for`, while keeping legacy label methods as compatibility aliases.

## [0.1.0] - 2025-12-04

### Added
- Initial release
- Rails mountable engine structure
- PostgreSQL with UUID primary keys support
- TailwindCSS v4 integration
- GitHub Codespaces devcontainer configuration
- Docker Compose setup with PostgreSQL and Redis
- Install generator for host applications
- Comprehensive README and documentation
- Basic test suite with Minitest

[7.11.0]: https://github.com/bowerbird-app/RecordingStudio/compare/v7.10.1...v7.11.0
[7.10.1]: https://github.com/bowerbird-app/RecordingStudio/compare/v7.10.0...v7.10.1
[7.10.0]: https://github.com/bowerbird-app/RecordingStudio/compare/v7.9.1...v7.10.0
[7.9.1]: https://github.com/bowerbird-app/RecordingStudio/compare/v7.9.0...v7.9.1
[7.9.0]: https://github.com/bowerbird-app/RecordingStudio/compare/v7.8.0...v7.9.0
[7.8.0]: https://github.com/bowerbird-app/RecordingStudio/compare/v7.7.2...v7.8.0
[Unreleased]: https://github.com/bowerbird-app/RecordingStudio/compare/v4.7.0...HEAD
[4.7.0]: https://github.com/bowerbird-app/RecordingStudio/compare/v4.6.1...v4.7.0
[4.6.1]: https://github.com/bowerbird-app/RecordingStudio/compare/v4.6.0...v4.6.1
[4.6.0]: https://github.com/bowerbird-app/RecordingStudio/compare/v4.5.0...v4.6.0
[4.5.0]: https://github.com/bowerbird-app/RecordingStudio/compare/v4.4.0...v4.5.0
