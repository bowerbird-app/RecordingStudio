# Upgrade Guide

## Upgrading To 7.17.0

No migration for recordings.

Development and dummy Gemfiles pin `flat_pack` `~> 0.5` at tag `v0.5.42`. The gemspec floor stays `>= 0.5.19`. RecordingStudio's own code is unchanged, but hosts that take `flat_pack` 0.5.42 get its visual changes. RecordingStudio's default layout (`app/views/recording_studio/shared/_default_layout.html.erb`) shows an 18px fade on the top bar in place of the hairline border because of `flat_pack` 0.5.42's styles; set `--top-nav-fade-height: 0` to keep a hard edge. There are also minor Escape-key, modal navigation and card style changes. Hosts should rebuild Tailwind after updating.

```ruby
gem "flat_pack", "~> 0.5", git: "https://github.com/bowerbird-app/flatpack.git", tag: "v0.5.42"
```

Then `bundle lock --conservative --update flat_pack`, then `bundle install`.

The dummy Tailwind entry scans the `v0.5.42` checkout. A host that copied the old `@source` path should point it at that checkout.

## Upgrading To 7.16.2

No migration for recordings.

The default layout renders `publishable_document_security_tags` when that helper is defined. Recording Studio Publishable defines the helper and returns an empty string on a public HTTP-cached page, so the document omits `csrf-token` and `csp-nonce`. On other pages the helper returns the usual CSRF and CSP tags.

A host that does not define the helper keeps `csrf_meta_tags` and `csp_meta_tag`.

A host layout that copied `app/views/recording_studio/shared/_default_layout.html.erb` and wants the same public-cache behaviour should use the same check:

```erb
<% if respond_to?(:publishable_document_security_tags) %>
  <%= publishable_document_security_tags %>
<% else %>
  <%= csrf_meta_tags %>
  <%= csp_meta_tag %>
<% end %>
```

Development and dummy lockfiles pin `bootsnap` 1.27.1 and `rdoc` 8.2.0. The dummy lockfile pins `kamal` 2.13.0. That clears GHSA-g89x-j74c-fw84, GHSA-4php-9m4f-pxp7, GHSA-f2h7-gh53-jh39, and GHSA-r7hm-9qmr-qfh4. A host lock still on the older versions should take the same bump.

## Upgrading To 7.16.1

No migration for recordings.

The default layout passes `class: "fp-on-backdrop"` to `FlatPack::PageTitle`. Flatpack applies `--backdrop-content-color` and `--backdrop-muted-content-color` only inside `[data-flat-pack-layout-background]`. A page with no backdrop keeps the surface heading colours.

`FlatPack::TopNav` does not get `fp-on-backdrop`. The layout's `page_buttons` render `:ghost` actions inside an `:outlined` group with a surface fill. Putting the class on the bar would set `--button-ghost-text-color` to the backdrop colour and wash those buttons out.

A host layout that copied `app/views/recording_studio/shared/_default_layout.html.erb` should pass the same class to `FlatPack::PageTitle` and leave `TopNav` unchanged.

## Upgrading To 7.16.0

No migration for recordings.

The default layout can show a page-transition loader. `RecordingStudio.configuration.layout_page_transition_loader` is `true` or `false`. The default is `false`. The loader renders only when the resolved page transition is `:clear`. `true` uses Flatpack's default spinner.

A page replaces that spinner:

```erb
<% content_for :page_transition_loader do %>
  <p>Still working</p>
<% end %>
```

`recording_studio_page_transition_loader` writes the same slot. When the slot is blank, the layout renders `app/views/recording_studio/_default_layout_page_transition_loader.html.erb` if that partial is on the view path. The page slot wins over the partial.

```ruby
RecordingStudio.configure do |config|
  config.layout_page_transition = :clear
  config.layout_page_transition_loader = true
end
```

`true` and `false` are the only config values. Anything else raises `ArgumentError`. `merge!` accepts `layout_page_transition_loader` from `config/recording_studio.yml`.

When the page transition is `:none`, the layout passes `page_transition_loader: false` and does not fill the slot. A page that sets `content_for :page_transition, "none"` stays safe even if the host turned the loader on or set custom markup.

This release requires `flat_pack` >= 0.5.19. `PageLayout` gained `page_transition_loader:` and the `layout.page_transition_loader` slot in that release. An older tag raises `ArgumentError` when the layout renders. Development and dummy Gemfiles pin tag `v0.5.19`.

```ruby
gem "flat_pack", git: "https://github.com/bowerbird-app/flatpack.git", tag: "v0.5.19"
```

Then `bundle update flat_pack`.

A host layout that copied `app/views/recording_studio/shared/_default_layout.html.erb` and wants the same loader passes the same keyword and fills the slot only when the transition is `:clear`.

The dummy Tailwind entry scans the `v0.5.19` checkout. A host that copied the old `@source` path should point it at that checkout.

## Upgrading To 7.15.0

No migration for recordings.

The default layout reads five optional `content_for` slots with `recording_studio_layout_content`:

- `:document_title` — `<title>` when present. Otherwise the layout still uses the heading, then `RecordingStudio.configuration.app_name`.
- `:og_title` — `og:title` when present. Otherwise the document title, which already includes `:document_title`.
- `:og_description` — `og:description` when present. Otherwise `:seo_description`.
- `:og_type` — `og:type` when present. Otherwise `"website"`.
- `:og_url` — `og:url` when present. Otherwise `request.original_url`.

`FlatPack::PageTitle` still uses `:title`. `<meta name="description">` still uses `:seo_description` only. When neither `:og_description` nor `:seo_description` is present, `og:description` stays omitted.

```erb
<% content_for :title, "Field notes" %>
<% content_for :document_title, "Field notes · Studio" %>
<% content_for :og_title, "Packing list for the next shoot" %>
<% content_for :og_description, "A short share description" %>
<% content_for :og_type, "article" %>
<% content_for :og_url, "https://example.test/notes" %>
<% recording_studio_seo_description("Workspaces overview for your team") %>
```

A page that sets none of the new slots renders the same HTML as 7.14.0.

A host layout that copied `app/views/recording_studio/shared/_default_layout.html.erb` and wants the same overrides reads those slots with `recording_studio_layout_content`.

## Upgrading To 7.14.0

No migration for recordings.

The default layout passes `page_transition` to `FlatPack::PageLayout`. `RecordingStudio.configuration.layout_page_transition` is `:none` or `:clear`. The default is `:none`, which adds no controller. `:clear` renders `data-controller="flat-pack--page-transition"`.

A page overrides the config:

```erb
<% content_for :page_transition, "clear" %>
```

`"none"` turns the transition off on that page. The slot wins. Any other value uses the config.

```ruby
RecordingStudio.configure do |config|
  config.layout_page_transition = :clear
end
```

`:none` and `:clear` are the only config values. A string of either name is stripped and accepted. Anything else raises `ArgumentError`. `merge!` accepts `layout_page_transition` from `config/recording_studio.yml`.

This release requires `flat_pack` >= 0.5.12. `PageLayout` gained `page_transition:` in that release. An older tag raises `ArgumentError` when the layout renders. Development and dummy Gemfiles pin tag `v0.5.12`.

```ruby
gem "flat_pack", git: "https://github.com/bowerbird-app/flatpack.git", tag: "v0.5.12"
```

Then `bundle update flat_pack`.

A host layout that copied `app/views/recording_studio/shared/_default_layout.html.erb` and should fade the column on a Turbo visit passes the same keyword. Omit it and that copy stays as it is.

The dummy Tailwind entry scans the `v0.5.12` checkout. A host that copied the old `@source` path should point it at that checkout.

## Upgrading To 7.13.2

No migration is required.

The default layout passes `size: :md` for every `page_nav_button_group` role. `primary`, `secondary`, and `destructive` stay `style: :ghost`. `variant` stays `:outlined` and `collapse` stays `:menu`. Those buttons match the `:md` PageNav back button.

A host that copied `app/views/recording_studio/shared/_default_layout.html.erb` and still passes `size: :sm` keeps the shorter buttons. Change those three entries to `size: :md`.

Development and dummy Gemfiles pin `flat_pack` tag `v0.3.8`. The gemspec floor stays `>= 0.1.315`. A host can stay on an older tag that meets that floor. `size: :md` is valid on 0.2.0.

The dummy Tailwind entry scans that checkout. A host that copied the old `@source` path should point it at the `v0.3.8` checkout so `px-[var(--control-padding-x-md)]` and `py-[var(--control-padding-y-md)]` are emitted.

## Upgrading To 7.13.1

No migration. Pages that set `:title` and `:subtitle` with `content_for` stay the same, except an apostrophe or `&` now renders as that character in the heading, the subtitle, `<title>`, `og:title`, and `og:site_name`.

`recording_studio_layout_content(slot)` returns `content_for(slot)` with surrounding space removed. `content_for` escapes on store and returns a SafeBuffer. `String#strip` drops that flag, so the layout used to escape the text a second time. The helper marks the stripped slot HTML-safe because it already came from `content_for`. A blank slot is nil. The default layout uses it for `:title`, `:subtitle`, `:background_image`, `:page_width`, and `:flash_style`.

Pass plain strings to `content_for`. The helper does not unescape them. A title of `<script>alert(1)</script>` stays escaped.

A host layout that copied `content_for(:title).to_s.strip` should call `recording_studio_layout_content(:title)` instead.

## Upgrading To 7.13.0

No migration. A layout that adds neither partial, and pages that leave `:body_end` blank, render the same HTML as 7.12.0.

`app/views/recording_studio/_default_layout_before.html.erb` runs at the top of the shared layout, after the page template and before any slot is read. The layout discards that partial's own output. `content_for` inside it is kept, so a host can set `:background_image`, `:page_nav_right`, `:title`, and the other slots without copying `layouts/recording_studio/default_layout`.

The page template runs first. The before partial runs second and appends. For `:page_nav_left`, `:page_nav_left_after`, and `:page_nav_right`, the page HTML comes first and the partial's HTML follows. For a one-value slot (`:title`, `:subtitle`, `:background_image`, `:page_width`, `:flash_style`), set it only when the page left it blank, or pass `flush: true` to replace the page value.

```erb
<% content_for :background_image, "/photos/cover.jpg" unless content_for?(:background_image) %>
<% content_for :page_nav_right do %>
  <%= render FlatPack::Button::Component.new(
    text: "Admin",
    style: :ghost,
    size: :sm,
    href: admin_root_path
  ) %>
<% end %>
```

`app/views/recording_studio/_default_layout_body_end.html.erb` renders after the page layout and before `</body>`. `content_for :body_end` from the page or a gem renders after that partial.

```erb
<% content_for :body_end do %>
  <%= render FlatPack::Alert::Component.new(description: "Saved.", style: :info) %>
<% end %>
```

A gem may ship either partial. The first one on the view path wins, same as `_default_layout_head`.

To drop a host copy of `app/views/layouts/recording_studio/default_layout.html.erb`: move the slot assignments that had to run before the reads into `_default_layout_before`, move the markup that followed the page into `_default_layout_body_end` or `content_for :body_end`, then delete the copy. Screens keep using `recording_studio/default_layout`.

The dummy app shows a backdrop, a Notes link, and both end lines at `/layout_demo_hooks`.

## Upgrading To 7.12.0

No migration. `GateDecision.deny` still takes `redirect_to`, `reason`, `gate`, `check`, `code`, and `details`. Equality is unchanged. Nothing calls the new helper unless you do.

`recording_studio_deny(location, decision: nil)` is included on `ActionController::Base`. Use it where a controller used to `redirect_to` a deny location, and the action can open inside a Turbo frame.

```ruby
decision = RecordingStudio.check_gate("embargo.manage", actor: current_user, root_recording: root)
return if decision.allowed?

recording_studio_deny(decision.redirect_to, decision: decision)
```

A request with no `Turbo-Frame` header, or with `Turbo-Frame: _top`, redirects to `location`. A blank `location` returns 403. `redirect_to` still raises `ActionController::Redirecting::UnsafeRedirectError` for another host when Rails is set to raise on open redirects.

Inside a frame, the display is `decision.details[:display]` when that value is `:auto`, `:page`, `"auto"`, or `"page"`. Otherwise it is `RecordingStudio.configuration.gate_deny_display`, which defaults to `:auto`. Any other `details[:display]` is ignored. Set the site default with `config.gate_deny_display = :page`. A string is stripped and accepted. Anything else raises `ArgumentError`. `merge!` accepts the same key.

`:auto` returns 200 and a `<turbo-frame>` whose id is the request's frame id. The status stays 200 because a navigable Flatpack modal treats any other status as a failed load. A form submit inside the frame receives the same HTML, and Turbo renders the matching frame.

The panel locals are `title`, `subtitle`, `button`, and `location`. A gate supplies the words on the deny:

```ruby
GateDecision.deny(
  redirect_to: plans_path,
  details: {
    title: "Upgrade to use embargoes",
    subtitle: "Embargoes are on the Pro plan.",
    button: "See plans"
  }
)
```

A missing field, a blank string, or any value that is not a string uses the English fallback. `recording_studio.gates.denied.title` is "You can't open this yet". `subtitle` is "Your account doesn't include this." `button` is "See options". The strings are rendered as plain text.

`details[:partial]` renders that partial with the same locals when the value is a plain path such as `"billing/upgrade_prompt"`. A blank value, a non-string, a leading slash, or any `.` stays on `recording_studio/gates/_denied`. That shipped partial is a Flatpack empty state, a lock icon, and a primary button with `data-turbo-frame="_top"` when `location` is safe.

`:page` returns 200 and a document with `<meta name="turbo-visit-control" content="reload">`. Turbo treats that response as a full-page visit and requests the action URL again with GET and no `Turbo-Frame` header. That second request takes the redirect above. A route that accepts only POST does not complete it. When `location` is not a safe link, `:page` renders the panel instead, with no button.

A path is safe when it starts with `/` and not `//`. An absolute URL is safe when the scheme is `http` or `https`, the host matches the request host, and the port is omitted or matches the request port. A hash still works on a full-page `redirect_to`. It is not linked from the frame.

Replace every panel with `app/views/recording_studio/gates/_denied.html.erb`. One deny replaces only itself with `details: { partial: "billing/upgrade_prompt" }`. Both partials receive `title`, `subtitle`, `button`, and `location`. `location` is nil when there is nothing safe to link.

The dummy app at `/gate_deny` shows a full page, a `:page` breakout, and three frame panels: gate words, the fallback, and a host partial.

## Upgrading To 7.11.0

No migration. Pages that do not set `:page_nav_left_after` stay the same.

`recording_studio_page_nav_left_after` writes `content_for :page_nav_left_after` and returns `nil`. A view can set the same slot with `content_for :page_nav_left_after`. The default layout renders that HTML in `nav.left` after the back row. The order there is `:page_nav_left`, then the back row, then `:page_nav_left_after`. Any one of those three draws the top nav. An empty slot adds no wrapper.

To put HTML after back and close:

```erb
<% recording_studio_page_nav_left_after do %>
  <%= render FlatPack::Button::Component.new(
    text: "Open notes",
    style: :ghost,
    size: :sm,
    href: notes_path
  ) %>
<% end %>
```

A host layout that replaces the default reads `content_for(:page_nav_left_after)` and renders it in `nav.left` after `flat_pack_page_nav_tag`.

## Upgrading To 7.10.1

No migration. No public API change.

`descendant_ids`, `subtree_recordings`, and `recordings_query` read `root_recording_id` on the recording you called. The same stored id is what `recordings_for`, a root-wide `events_query`, and a paged `recordings_with_descendants` use. Those reads no longer load the root recording to get its id. The rows that come back are unchanged. An unsaved recording, with no id and no `root_recording_id`, still produces a nil root id.

`root_recording_or_self` still returns the root recording object. Callers that need that object still load the row.

The dummy app locks `image_processing` 2.3.1 (`~> 2.0`) and `rack` 3.2.9. Development locks `rack` 3.2.9. That clears GHSA-jm85-wxjw-3vv5 and GHSA-v99p-m5vm-fqqc in `image_processing` 1.14.0, and GHSA-frgv-948x-h96g, GHSA-r243-pfwh-7rpx, and GHSA-58mf-c3jj-277p in `rack` 3.2.8. The engine does not depend on `image_processing`. A host lock still on `image_processing` 1.x or `rack` 3.2.8 should take the same bump.

## Upgrading To 7.10.0

No migration.

Development and the dummy app lock `websocket-driver` 0.9.2 and `websocket-extensions` 0.3.0. That clears GHSA-pf93-24xc-xgxc in `websocket-driver` 0.8.2. A host lock still on 0.8.x should take the same bump. The engine does not call `websocket-driver` directly.

The default layout `<html>` now sets `lang` and `dir`. `lang` is `I18n.locale` in BCP 47 form: underscores become hyphens, so `pt_BR` renders `pt-BR`. `dir` comes from the locale key `recording_studio.direction`. English ships `ltr`. The only accepted values are `ltr`, `rtl`, and `auto`. A missing key or any other value renders `ltr`. `data-theme` stays `rounded`.

`recording_studio_html_attributes` returns that attribute string. Controllers that call `recording_studio_layout` already include `RecordingStudio::LayoutHelper`. A host layout that should match includes the helper and uses the same call:

```ruby
class ApplicationController < ActionController::Base
  helper RecordingStudio::LayoutHelper
end
```

```erb
<html <%= recording_studio_html_attributes %>>
```

To render a locale right to left, set the key in that locale file:

```yaml
ar:
  recording_studio:
    direction: rtl
```

## Upgrading To 7.9.1

No migration.

`RecordingStudio.configuration.enabled_recordable_types_for` loads configured recordable classes before it returns the types that enable that capability. A call from `to_prepare`, before eager load, includes those types.

Capability gems can remove their own `RecordingStudio::RecordableDeclarations.ensure_loaded!` call. The method signature is unchanged.

Development and the dummy app pin Ruby `3.3.14`. The gemspec still allows `>= 3.3.0`. The dummy lockfile updates `brakeman` to 8.1.1, `puma` to 8.1.2, and `net-ssh` to 7.3.10.

## Upgrading To 7.9.0

No migration.

The default layout now renders `flash` as toasts. `FlatPack::Flash` with
`as: :toast` puts notice and alert in a toast region. Each toast dismisses
after 5 seconds. Pages that used to show those messages above the title
will show them at the top right instead.

To keep inline alerts on one page:

```erb
<% content_for :flash_style, "inline" %>
```

`recording_studio_flash_style(:inline)` sets the same slot. `"toast"` forces
toasts on that page. The slot wins over the config. An unknown slot value
uses the config.

To keep inline alerts for the whole host:

```ruby
RecordingStudio.configure do |config|
  config.layout_flash_style = :inline
end
```

The default is `:toast`. `:inline` is the other accepted value. Anything
else raises `ArgumentError`.

Use inline on sign-in and other auth pages. A toast can dismiss before the
person reads it, and it is not next to the form. Inline mode still stacks
the messages above the title. A notice is a success Notice. The box matches
the old success alert. An alert is still a danger alert.

A host layout that replaces `recording_studio/default_layout` is unchanged.
Copy `FlatPack::Flash::Component.new(flash: flash, as: :toast)` there when
that shell should match.

## Upgrading To 7.8.0

No migration. The gemspec floor stays `>= 0.1.315`.

Development and dummy Gemfiles pin `flat_pack` tag `v0.2.0`. Hosts may stay on a 0.1.x tag that satisfies `>= 0.1.315`.

flat_pack 0.2.0 is allowed; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration. Icons render on the server. There is no alias for the removed controller, and `data-flat-pack--icon-name-value` is no longer emitted. Select and picker items that draw an icon need `icon_svg`.

## Upgrading To 7.7.2

No migration. No public API change.

The default layout backdrop image no longer sets `loading="lazy"`.
The `image_tag` sets `decoding="async"` and `fetchpriority="low"`.
`recording_studio_background_image`, `content_for :background_image`, and `configuration.default_background_image` are unchanged.
A host that replaces the default layout and copied the old tag can drop `loading: "lazy"` and pass those two options.

## Upgrading To 7.7.1

No migration. No public API change.

The development Gemfile pins `flat_pack` tag `v0.1.377`. The dummy app was already on that tag. The gemspec floor stays `>= 0.1.315`.

The lock now resolves `tailwind_merge` 1.5.x via `flat_pack` 0.1.377. The engine does not call `tailwind_merge` directly. Hosts should rebuild Tailwind and spot-check flat_pack-rendered pages after upgrading.

## Upgrading To 7.7.0

Host apps must run the migration. It replaces `index_rs_recordings_on_root_recording` (`root_recording_id`) with `index_rs_recordings_on_root_created_at_id` on `recording_studio_recordings (root_recording_id, created_at, id)`, with `created_at` and `id` newest first. There is no `WHERE` clause and no `recordable_type`.

`Recording.for_root(root).newest_first` and `Recording.within(root).newest_first` on a root can use this index and stop at `LIMIT`. A root plus type page still uses `index_rs_recordings_on_root_type_created_at_id`. `index_rs_recordings_on_root_and_recordable` stays for `recordable_id` lookups under a root.

The new index leads with `root_recording_id`, so the foreign key on `root_recording_id` keeps an index. `index_rs_recordings_on_id_and_root` on `(id, root_recording_id)` and `fk_rs_recordings_on_parent_and_root` are unchanged. The composite foreign key's referencing columns still have `index_recording_studio_recordings_on_parent_recording_id`.

Fresh installs copy the same migration from `db/install_migrate`.

No public API change.

## Upgrading To 7.6.0

No migration. `RecordingStudio::GateDecision.deny` takes optional `code:` and `details:`. Both default to nil, so a gate that omits them still denies the same way. `GateDecision.allow` keeps `code` nil and `details` nil.

`RecordingStudio.check_gate` copies `code` and `details` from a denied `GateDecision` and still sets `gate` and `check`. A check that returns `false`, returns anything else, or raises still denies with both fields nil.

`code` is a symbol. A string is converted with `to_sym`. Any other type raises `ArgumentError`. `details` is a hash or nil. Keys become symbols. Values must be JSON-safe: String, Symbol, Integer, Float, `true`, `false`, `nil`, and nested Array or Hash of those. Non-finite floats raise `ArgumentError`. The hash is deep-frozen.

A gem error can include `RecordingStudio::Denial` and call `denial(code:, details:)`. `details` then defaults to a frozen empty hash. Callers must use `is_a?(RecordingStudio::Denial)`. `respond_to?(:code)` is the wrong check, because `Stripe::StripeError` defines `#code`.

Core stores the fields and does not interpret them. It defines no codes. A consumer such as the API gem owns its registry and allowlist.

## Upgrading To 7.5.0

Run the migration before trusting `root_recording_id`. From 7.5.0 `root_recording_id` is DB-enforced: every child's root equals its parent's root; parentless rows are their own root. Readers may trust it.

No public API changed. A root is still a recordable declared `root: true`, created with `create_root_recording!`. A missing parent does not make a root.

### What changed

- The root INSERT assigns `id` in Ruby when it is blank (`SecureRandom.uuid`) and writes `root_recording_id = id` in that same INSERT. The old `after_create` update is gone.
- Children still copy `root_recording_id` from the parent before insert.
- The migration repairs existing rows first. A parentless row gets `root_recording_id = id`. Every other row takes the root of the parentless recording at the top of its parent chain. A cycle with no parentless row is not given a made-up root; the migration stops.
- Then `recording_studio_recordings.root_recording_id` is `NOT NULL`.
- Unique index `index_rs_recordings_on_id_and_root` on `(id, root_recording_id)`.
- Foreign key `fk_rs_recordings_on_parent_and_root` on `(parent_recording_id, root_recording_id)` references `(id, root_recording_id)`. It is `DEFERRABLE INITIALLY DEFERRED` and `MATCH SIMPLE`. A null parent skips it. `ON DELETE` and `ON UPDATE` stay `NO ACTION`, so a move that forgets its descendants fails at commit instead of cascading.
- Check `chk_rs_recordings_parentless_own_root`: `parent_recording_id IS NOT NULL OR root_recording_id = id`.
- No triggers.

### Upgrade steps

1. Run `bin/rails db:migrate`. Fresh installs copy the same migration from `db/install_migrate` via `rails g recording_studio:migrations`.
2. Keep cross-root moves in one transaction: `lock_for_move!`, `update_all` the returned `descendant_ids`, then `update!` the recording. The deferred foreign key is what makes that order commit.
3. Test suites can `require "recording_studio/test_helpers"`, include `RecordingStudio::TestHelpers`, and call `assert_root_invariant!`.

## Upgrading To 7.4.0

Run the new migration. It adds `index_rs_recordings_on_root_type_created_at_id` on `recording_studio_recordings (root_recording_id, recordable_type, created_at, id)`, with `created_at` and `id` newest first. There is no `WHERE` clause.

`index_rs_recordings_on_root_and_recordable` stays. Recordable lookups under a root filter `(root_recording_id, recordable_type, recordable_id)`. The new index has `created_at` in that position, so it cannot serve `recordable_id`.

Fresh installs copy the same migration from `db/install_migrate`.

`Recording.within`, `newest_first`, `older_than_cursor`, `newer_than_cursor`, `cursor_for`, and `cursor_point` are new. Existing calls are unchanged. `within` includes the recording. A root does not walk the tree. A nested recording joins the subtree walk, and later `of_type`, `kept`, and `order` still apply. `newest_first` is `created_at DESC, id DESC`. `older_than_cursor` is the next page in that order. A blank cursor does not filter. An invalid cursor raises `ArgumentError`.

## Upgrading To 7.3.0

No migration. A `RecordingStudio::Services::BaseService` subclass that calls neither `handles` nor `reraises` still returns the same results and still lets the same exceptions leave `call`.

`handles` names exception classes that `perform` turns into a failure. `failure` accepts `value:`. `handled_failure` builds the failure for a handled exception and defaults to `failure(exception)`. `reraises` names exception classes that keep propagating. A match on `reraises` wins, including a subclass of a handled class. A subclass adds its own classes to the lists it inherits from ancestors. The parent and other subclasses keep the classes they declared.

```ruby
class ImportFile < RecordingStudio::Services::BaseService
  handles ImportError
  reraises ImportError::StorageLimit

  private

  def perform
    success(read_file)
  end

  def handled_failure(exception)
    failure(exception, value: exception.partial_import)
  end
end
```

A gem that moves an outer rescue around `call` into `handles` changes hook timing for those failures. `after_service` runs. `around_service` receives the Result. RecordingStudioLibrary's outer `call` rescue is one of those. A transaction `around_service` hook commits that failure unless the hook rolls the transaction back itself.

## Upgrading To 7.2.0

Run the new migration. It adds `index_rs_events_on_timeline` on `recording_studio_events (occurred_at, created_at, id)`, newest first. That is the order `RecordingStudio::Event.recent` and `RecordingStudio::Event.timeline` use when the read is not limited to one root.

`Recording#recordables` returns the same snapshots in the same order as 7.1.0. `all: true` reads that distinct list in SQL.

Fresh installs copy the same migration from `db/install_migrate`.

## Upgrading To 7.1.0

No migration. A `RecordingStudio::Services::BaseService` call returns the same result as 7.0.0 unless the subclass overrides `hook_result` or `hook_subject`.

Override `hook_result` when `result.value` holds a secret and a global `after_service` or `around_service` hook must not see it. The caller still receives the real result. Override `hook_subject` when the service holds a secret in an instance variable. `around_service` then receives that object instead of the service. The object must return true for `is_a?` and `kind_of?` with the real service class, because global listeners filter by service class.

Details and examples are in [the services guide](gem_template/SERVICES.md#hide-secrets-from-hooks).

## Upgrading To 7.0.0

Two breaking changes. `root_recording_for` no longer creates a root recording.
Creating a root goes through `create_root_recording!`, which uses the same
actor, authorization, hook, and event path as `record!`. A recordable can
also declare at most one recording of a child type directly under a parent.
No core migration until a host declares a type that is single under every
parent, then generates the index below.

### What changed

- `RecordingStudio.root_recording_for(recordable)` still requires a persisted recordable and still calls `assert_root_allowed!`. It returns the existing root recording, or `nil`. It does not insert a recording or an event.
- `RecordingStudio.create_root_recording!(recordable, actor: nil, impersonator: nil, metadata: {})` returns the existing root unchanged when one is already there. That return does not authorize, run hooks, or append an event.
- When the root is missing, creation resolves the actor the same way `record!` does (`actor:` or `config.actor`). It calls `authorize_write!` with `action: "created"`, `recordable:`, and `recording:`, `root_recording:`, and `parent_recording:` all `nil`, so the app can decide who may create roots. It then runs `before_record`, inserts the root, appends one `created` event whose `root_recording_id` is the new root id, instruments that event, and runs `after_record`.
- A denied authorizer raises `AuthorizationError` and inserts nothing. A missing actor raises `ActorRequired` under the same rules as `record!`.
- Two concurrent creates still produce one root. The loser of the unique-index race returns the winner and does not append a second event.

- `recording_studio_recordable ..., one_per_parent: true` means at most one
  recording of that child type under each direct parent. `one_per_parent:
  ["Workspace"]` limits only those parent types. The child must declare
  `root: false`. A list has to be a subset of `allowed_parent_types` when
  those are declared.
- `RecordingStudio.declare_single_child(child_type, under:, key:)` registers
  the same rule for a child class this gem does not own. `under: true` means
  every parent. `under:` as a type or a list means those parent types. The
  same `key` replaces that rule. Register from an initializer. Leave
  `to_prepare` alone. The registry survives code reload.
- `RecordingStudio.remove_single_child(key)` drops one key.
  `RecordingStudio.single_child?(child_type, under:)` is the check.
- A create of a declared child locks that parent `FOR UPDATE` instead of
  `FOR SHARE`, in the same place `record!` already locks the parent. The root
  is still read with no row lock. Two such creates wait on each other. The
  loser raises `RecordingStudio::SlotTaken`. Other creates still take
  `FOR SHARE` and still share the parent.
- The occupancy read is every row under that parent with that
  `recordable_type`. Core does not know about trash and does not call `kept`
  or `kept_sql`. A trashed child still holds the slot.
- `revise` and any other `record!` that passes the existing recording replace
  that occupant's recordable. That is how a logo or image is replaced.
- `lock_for_move!` already holds the target parent `FOR UPDATE`. It raises
  `SlotTaken` when the moved recording's type is declared single under the
  target parent's type and another row already occupies it. Moving the
  occupant onto its current parent is allowed.
- `record_events!` only appends events to recordings that exist. It does not
  check the slot.
- `rails generate recording_studio:single_child_index` writes a migration:

```ruby
add_index :recording_studio_recordings,
          [:parent_recording_id, :recordable_type],
          unique: true,
          name: "index_recording_studio_recordings_on_single_child",
          where: "recordable_type IN ('Cover')"
```

  The `IN` list is the configured child types that are single under every
  parent (`one_per_parent: true` or `under: true`), quoted into the file when
  the generator runs. A child type that is single only under named parent
  types is enforced in `record!` and `lock_for_move!` and left out of the
  index. The index cannot see the parent recording's type, so including that
  child type would make it unique under every parent. The generator writes
  those pairwise limits as comments. The `WHERE` clause is static SQL. It
  does not call `kept_sql` and it does not exclude trashed rows.

### Upgrade steps

Apps that declare no single child keep the 6.11 locks. Generate the index
after adding `one_per_parent: true`.

#### Company

Drop the `to_prepare` hook that includes `Slots::Validation` into
`RecordingStudio::Recording`, and drop the
`RecordingStudioAttachable::Attachment` include of
`RecordingStudio::Capabilities::Trashable`. Delete `Slots.lock_parent!`.
It takes the root `FOR UPDATE` and then the parent `FOR UPDATE` inside
`record!`, which already holds the parent, and deadlocks with
`lock_for_move!`.

Declare the limits from an initializer, not `to_prepare`:

```ruby
initializer "recording_studio_company.single_children" do
  RecordingStudio.declare_single_child(
    "RecordingStudioAttachable::Attachment",
    under: "RecordingStudioCompany::Company",
    key: "recording_studio_company.logo"
  )
end
```

A logo is an attachment. Do not pass `under: true` for that type. The index
would then allow only one attachment under every parent. The pairwise rule
above is enforced in Ruby: one attachment directly under a company, and many
attachments under other parents.

On `RecordingStudioCompany::Company`, set `one_per_parent: true` only when
every parent type that holds companies uses `allow: :one`. That puts Company
in the generated index. When some parents use `allow: :many`, declare only
the `:one` parent types:

```ruby
RecordingStudio.declare_single_child(
  "RecordingStudioCompany::Company",
  under: ["Workspace"],
  key: "recording_studio_company.company"
)
```

Leave Company out of `one_per_parent: true` in that case so `:many` parents
can still hold many companies. The old `allow:` option no longer needs a
validation included into `Recording`.

Replace a logo by revising the existing logo recording. Creating a second
attachment under the company raises `RecordingStudio::SlotTaken`. Trashing
the logo does not free the slot.

#### Identity

Same shape. Drop the `Slots::Validation` include and the
`RecordingStudioAttachable::Attachment` Trashable override.

```ruby
initializer "recording_studio_identity.single_children" do
  RecordingStudio.declare_single_child(
    "RecordingStudioAttachable::Attachment",
    under: "RecordingStudioIdentity::Identity",
    key: "recording_studio_identity.image"
  )
end
```

Company and Identity can both register. Different keys union. An attachment
is then single under a company and under an identity, and still repeats under
other parents.

Declare `one_per_parent: true` on `RecordingStudioIdentity::Identity` only
when every parent uses `allow: :one`. Otherwise `declare_single_child` with
those parent types and a distinct key.

Replace an image by revising the existing image recording (the current
replace-file path). Do not record a second attachment under the identity.

#### Publishable

Declare `one_per_parent: true` on `RecordingStudioPublishable::Publishable`.
Drop `index_rs_publishable_child_per_parent`. That index is unique on
`parent_recording_id` where `recordable_type` is the publishable type, and
the later form also requires `trashed_at IS NULL`. Core's index counts every
row, including trashed ones.

Run `rails generate recording_studio:single_child_index` and migrate. Do not
keep the publishable index beside the generated one.

#### Embeddable

Leave the active-embed index alone. One active embed per parent is a
different rule from one recording of a child type.

#### Roots

Gems and host apps split lookup from creation.

Lookup-only call sites stay on `root_recording_for` and handle `nil`:

```ruby
root = RecordingStudio.root_recording_for(workspace)
return unless root
```

Creating call sites — seeds, setup, and request paths that used to create a root the first time they looked it up — call `create_root_recording!` with an actor:

```ruby
root = RecordingStudio.create_root_recording!(workspace, actor: Current.actor)
```

A second call returns the same root and does not write another event.

## Upgrading To 6.15.0

`Recording#kept?` answers "is this recording kept?" for one record. No migration.

### What changed

- `RecordingStudio::Recording#kept?` is true when no filters are registered.
- `RecordingStudio.register_recording_filter` takes an optional `predicate:`.
  The callable receives the recording and returns `true` or `false`.
  Registering the same name still replaces that filter and keeps its place.
- When every registered filter has a predicate, `kept?` runs them in memory
  and does not query. When any filter has no predicate, a saved recording
  runs one query: `self.class.kept.where(id: id).exists?`.
- A new, unsaved recording uses the predicates when every filter has one.
  When any filter has no predicate, `kept?` returns true and does not query.
- `kept_sql` is for runtime queries only. Never use it in migrations, index
  definitions, or anything evaluated once at boot or migrate time. It reflects
  only the filters registered at that moment. With none registered it is
  `1=1`.

### Upgrade steps

Pass `predicate:` from the addon that owns the rule when `kept?` should skip
the query. A filter without a predicate still works. Saved recordings then
fall back to one `Recording.kept` existence check.

Call `kept_sql` from a request, job, or other runtime path after initializers
have registered filters. Leave it out of migrations, index definitions, and
boot-time code.

## Upgrading To 6.14.0

`Recording.kept` is how core asks "is this recording kept?". No migration.
Core does not register a filter, so the scope returns every recording until
an addon fills it in.

### What changed

- `RecordingStudio.register_recording_filter(name, sql:, &block)` stores one
  filter under a symbol name. The block receives a relation and returns a
  relation. `sql:` receives a quoted table name or alias and returns a SQL
  fragment. Registering the same name replaces that filter and keeps its
  place in registration order.
- `RecordingStudio.unregister_recording_filter(name)` removes one filter.
  Tests use it to clear a name they registered.
- `RecordingStudio::Recording.kept` runs every filter in registration order.
- `RecordingStudio.kept_sql(table = "recording_studio_recordings")` joins the
  SQL fragments with `AND`, each wrapped in parentheses. With no filters it
  returns `1=1`. The table argument has to be a plain SQL identifier. Core
  quotes it before the `sql:` callable sees it.
- Subtree walks, hierarchy reads, locks, `record_events!`, and event root
  sync do not apply these filters. There is no `default_scope`.

### Upgrade steps

Addon gems that used to repeat `where(trashed_at: nil)` register the condition
they own from an engine initializer:

```ruby
initializer "recording_studio_trashable.recording_filter" do
  RecordingStudio.register_recording_filter(
    :trashable,
    sql: ->(table) { "#{table}.trashed_at IS NULL" }
  ) { |recordings| recordings.where(trashed_at: nil) }
end
```

Use the engine initializer. Leave `to_prepare` alone. The registry survives
code reload, and `to_prepare` runs again on every reload.

Call `RecordingStudio::Recording.kept` for relation queries. Call
`RecordingStudio.kept_sql("parents")` when the condition has to sit on a
join alias. Host apps that have not installed a gem which registers a filter
see no change.

## Upgrading To 6.13.0

`RecordingStudio.record_events!(entries)` appends events onto recordings that
already exist. No migration.

### What changed

- One call inserts every event in the batch. The return value is an Array of
  `RecordingStudio::Event` in input order.
- The call locks those recordings with `FOR UPDATE` in id order, the same lock
  `record!` takes for an update. It does not take `FOR UPDATE` on the root.
- It resolves `actor` and `impersonator`, normalizes `metadata`, and runs
  `authorize_write!` and `before_record` for every row before the insert.
  `after_record` and the `recordings.event_created` notification run after the
  insert, one event at a time, in input order.
- `recordable` must be the recording's current recordable. The call does not
  create a recording and does not swap the recordable.
- A row that is invalid or unauthorized raises, and the batch inserts nothing.
- Omitted `occurred_at` values start at one `Time.current` and increase by a
  microsecond per row, so the default timeline follows input order. A given
  `occurred_at` is stored as given.
- `events_count` is incremented once per recordable after the outermost
  transaction commits. `insert_all` does not run the event counter callback.
- The call joins an open transaction, or opens one when the caller has none.
- `idempotency_key` raises. This version has no batch dedupe.

### Upgrade steps

Callers of `record!` stay as they are.

Accessible's deleted-access path should drop the private insert:

1. Delete `RecordingStudioAccessible::Services::DeletedAccessEventInsert`.
   That removes `Event.insert_all!`, `RecordingStudio.send(:instrument_event, event)`,
   the reload-by-id publish, and the hand-rolled `events_count` update.
2. In `DeletedAccessEvents#write!`, delete `lock!` and `authorize!`.
   `lock!` takes `FOR UPDATE` on the root. `authorize!` runs `authorize_write!`
   and `before_record`, which `record_events!` now does. Leaving either in place
   locks the root again or runs the hook twice.
3. Keep building the plans, including the actor, impersonator, and metadata.
   Pass the recording's current recordable. Do not pass `idempotency_key`.
4. Replace the insert with:

```ruby
RecordingStudio.record_events!(plans.map { |plan|
  {
    action: "deleted",
    recording: plan[:target],
    recordable: plan[:recordable],
    actor: plan[:actor],
    impersonator: plan[:impersonator],
    metadata: plan[:metadata]
  }
})
```

Omit `occurred_at` unless a caller needs a specific time. The batch assigns
increasing defaults.

## Upgrading To 6.12.0

No migration.

### What changed

- `recordings_query` preloads `:recordable`. `name`, `title`, `type_label`, and `summary` read that preloaded record. A list pays one query for the recordings and one query per recordable type, whether the page has 5 rows or 40.
- `recording.recordables(limit: nil, cursor: nil, all: false)` reads `RecordingStudio::Recording::RECORDABLES_LIMIT` (50) events. Order is `occurred_at`, `created_at`, then `id`, oldest first.
- The returned array keeps the distinct snapshots from that event window, in that order, and includes the current recordable. It responds to `next_cursor`.
- `next_cursor` is the same `occurred_at`, `created_at`, `id` cursor as `RecordingStudio::Event.cursor_for`. Pass it as `recordables(cursor:)`. The next page is events newer than that point (`RecordingStudio::Event.newer_than_cursor`).
- A full page can be the last page. The following call returns an empty array and `next_cursor` is `nil`.
- `recordables(all: true)` returns the full distinct history, including the current recordable. It raises `ArgumentError` if you also pass `limit:` or `cursor:`.
- An invalid `cursor:` raises `ArgumentError`.

### Upgrade steps

```ruby
page = recording.recordables
recording.recordables(cursor: page.next_cursor) if page.next_cursor
recording.recordables(all: true)
```

A screen that listed every snapshot and has no pager should pass `all: true`.

## Upgrading To 6.11.0

Write locks no longer serialise a whole tree. No migration.

### What changed

- A create locks the parent row `FOR SHARE` and reads the root with no row lock.
  `FOR SHARE` conflicts with the `FOR UPDATE` a move holds on that parent, so the
  parent's root cannot change between the check and the insert. Two creates can
  share the parent. They do not wait on each other.
- An update, including `revise` and `log_event!`, locks that recording `FOR UPDATE`
  and does not lock the root or the parent.
- `RecordingStudio.lock_for_move!(recording, to_parent:, to_root:)` is the way to
  change a parent or a root. It runs inside the caller's transaction. It locks
  the recording's current root and `to_root` in id order, then the recording,
  `to_parent`, and the current descendants in id order. The return hash includes
  reloaded `recording`, `to_parent`, `to_root`, `source_root`, and `descendant_ids`.
- `RecordingStudio::MoveConflict` means the tree changed while those locks were
  being taken. Roll back the transaction and retry the move.

### Upgrade steps

Gems that write `parent_recording_id` or `root_recording_id` themselves, including
Moveable, replace that lock sequence with:

```ruby
attempts = 0
begin
  attempts += 1
  RecordingStudio::Recording.transaction do
    locks = RecordingStudio.lock_for_move!(recording, to_parent: new_parent, to_root: new_root)
    if locks[:descendant_ids].any?
      RecordingStudio::Recording.where(id: locks[:descendant_ids]).update_all(root_recording_id: new_root.id)
    end
    locks[:recording].update!(parent_recording: locks[:to_parent], root_recording_id: new_root.id)
  end
rescue RecordingStudio::MoveConflict
  retry if attempts < 5
  raise
end
```

Use the ids returned by the helper for `update_all`. A later descendant query filters
on the old root and will miss rows whose root was just updated. The `update!` rewrites
event `root_recording_id` for the saved recording and its descendants. `update_all`
does not.

Plain `record`, `revise`, and `log_event!` need no call-site change.

## Upgrading To 6.10.0

Tree reads stay in SQL. No migration for this change. 6.9.0 still requires the events migration.

### What changed

- Descendant walks filter `root_recording_id` on the first step only. Later steps follow `parent_recording_id`.
- Ancestor and descendant walks stop when a recording repeats or the walk passes depth 1000, and raise `RecordingStudio::TreeWalkError`.
- `subtree_recordings` stays ordered by depth, then id. With a limit, it reads one level at a time and stops when the page is full. The page raises if it reaches a cycle or depth 1000.
- `recordings_with_descendants` with a descendant filter still walks ancestors in SQL. With a limit and no descendant filter, it returns recordings that have a child, ordered by id, and does not walk the rest of the tree.
- `ancestor_ids` stays nearest-first, and `ancestors` stays root-first.

### Upgrade steps

None for a tree that is already acyclic and shallower than 1000. A cycle written outside the normal save path, or a chain deeper than 1000, now raises instead of running until the statement times out. A limited subtree page raises only when that page reaches the cycle or the depth cap.

## Upgrading To 6.9.0

Breaking change for root event timelines. Run the migration before booting
app code that creates events.

### What changed

- `recording_studio_events.root_recording_id` is `NOT NULL` and references
  `recording_studio_recordings`. Writes set it from the recording's root.
- Saving a recording with a new `root_recording_id` updates `root_recording_id`
  on events for that recording and every descendant in one statement, in the
  same transaction. Descendant recording rows can still be updated with
  `update_all` before that save. `update_all` on recordings does not touch
  events by itself.
- `events_query` with no recording filters reads events by `root_recording_id`.
  The page size is 50 unless you pass `limit:`. Order is `occurred_at`,
  `created_at`, then `id`, newest first.
- `offset:` is removed from `events_query`. Pass `cursor:` with the value from
  `RecordingStudio::Event.cursor_for(event)`.
- A root timeline does not expose a total count. Keep paging until a page
  comes back short.
- Filtered `events_query` calls (a type, recording, parent, or recordable
  filter) still select through recordings and do not apply the default limit.
- `RecordingStudio::Event.for_root` filters `root_recording_id` and does not
  join recordings. It stays unlimited so callers can compose it. Pass `limit:`
  when you only need a page.
- Indexes: `(root_recording_id, occurred_at DESC, created_at DESC, id DESC)`
  and `(impersonator_type, impersonator_id, occurred_at)`.

### Upgrade steps

1. Run `bin/rails db:migrate`. Fresh installs pick this up from
   `recording_studio:migrations`. Historical installs use `--full_history`.
2. Replace offset paging:

```ruby
page = root.events_query
next_cursor = RecordingStudio::Event.cursor_for(page.last) if page.size == page.limit_value
root.events_query(cursor: next_cursor)
```

A full page can be the last page. The following request returns an empty
relation. That empty page is how you know the timeline is finished.

## Upgrading To 6.7.1

Development reload applies `extend_model` and `extend_controller` on the new class. No migration.

### What changed

- `Recording`, `Event`, and `RecordingStudio::ApplicationController` receive those extensions again after a code reload.
- The same extension still runs once on a class that was not reloaded.
- Development and dummy Gemfiles pin `flat_pack` tag `v0.1.356`. The gemspec floor stays `>= 0.1.315`.

### Upgrade steps

None.

## Upgrading To 6.7.0

This release adds named allow and deny checks, called gates. No migration.
`authorize_write` and hooks stay as they are.

### What changed

- `RecordingStudio.register_gate` stores a named check on a gate.
- `RecordingStudio.check_gate` returns a `RecordingStudio::GateDecision`.
- A gate allows when it has no enabled checks, or when every enabled check allows.
- The first deny stops the run. That decision carries the check's redirect and reason.
- Core does not redirect. The caller reads `redirect_to` and redirects itself.
- An unexpected return value or a raised error denies, and the log names the gate and the check.
- `config.gate_overrides` sets a check's `priority` or `enabled: false` without editing the gem.
- A check name in that map that is not registered is ignored and logged. It does not raise.
- Registering the same gate and check again replaces that check and logs a warning.
- A raised error or an unexpected return still denies. When `Rails.error` is available, that failure is also sent to `Rails.error.report` with `handled: true` and context `gate` and `check`.
- `RecordingStudio::Gates.reset!` clears registered checks and sets `config.gate_overrides` back to `{}`.
- A gate name should match `<gem>.<gate>` (`/\A[a-z0-9_]+(\.[a-z0-9_]+)+\z/`). Any other non-blank name warns once and still runs.

### Upgrade steps

No steps for an app that does not call `check_gate`.

A gem that already has its own allow method can keep the method name and delegate:

```ruby
def self.stats_allowed?(actor:, recording: nil, **context)
  RecordingStudio.check_gate(
    "downloadable.stats",
    actor: actor,
    recording: recording,
    **context
  ).allowed?
end
```

Move the old check into a registration. Use a gate name of the form `"<gem>.<gate>"`.

```ruby
RecordingStudio.register_gate("downloadable.stats", "paywall") do |actor:, recording: nil, **|
  if paid?(actor)
    true
  else
    RecordingStudio::GateDecision.deny(redirect_to: "/upgrade", reason: "paywall")
  end
end
```

`paid?` stands in for the gem's existing rule. Return `true` to allow, `false` to deny with no redirect, or a `GateDecision`.

A host can run `paywall` earlier, or turn off a check named `legacy`, without editing the gem:

```ruby
RecordingStudio.configure do |config|
  config.gate_overrides = {
    "downloadable.stats" => {
      "paywall" => { priority: 10 },
      "legacy" => { enabled: false }
    }
  }
end
```

The same hash can live under `gate_overrides` in `config/recording_studio.yml`.

To send the actor somewhere else, read the decision where the gem or the host already handles the request. Core will not call `redirect_to`.

```ruby
decision = RecordingStudio.check_gate(
  "downloadable.stats",
  actor: current_actor,
  recording: recording
)
redirect_to(decision.redirect_to) if decision.denied? && decision.redirect_to
```

## Upgrading To 6.6.0

This release adds a custom left-side slot on the default layout. No
migration.

### What changed

- `RecordingStudio::LayoutHelper#recording_studio_page_nav_left` writes
  `content_for :page_nav_left` and returns `nil`. A view can set the same
  slot with `content_for :page_nav_left`.
- The default layout draws `FlatPack::TopNav` when the back row,
  `:page_nav_left`, `page_nav_button_group`, or `:page_nav_right` is
  present.
- `nav.left` renders `:page_nav_left` first and the back row second.
  TopNav's left section is `flex items-center gap-2`, so the two siblings
  sit side by side. One item has no extra wrapper.
- `register_page_nav` and `:page_nav_right` behavior is unchanged.

### Upgrade steps

No steps for hosts that already use `recording_studio/default_layout`.

To add custom HTML before back and close:

```erb
<% recording_studio_page_nav_left do %>
  <%= render FlatPack::Button::Component.new(
    text: "Studio",
    style: :ghost,
    size: :sm,
    href: root_path
  ) %>
<% end %>
```

A host layout that replaces the default reads
`content_for(:page_nav_left)` and renders it in `nav.left` before the
back row.

## Upgrading To 6.5.0

This is a breaking default for hosts that never set `config.authorize_write`.
Writes through `RecordingStudio.record!` now fail closed. A missing write
authorizer raises `RecordingStudio::AuthorizationError`. A missing actor
raises `RecordingStudio::ActorRequired`. Hosts that already set an authorizer
and supply an actor do not need to change.

The one opt-out is `config.allow_unauthorized_writes`. It defaults to `false`.
Set it `true` only when you deliberately want the old open writes.

`config.require_actor` still works. When `allow_unauthorized_writes` is `true`,
missing actors are allowed unless `require_actor` is `true`. When the new
default is in force, a missing actor is refused either way.

### What changed

- `RecordingStudio::Authorization.assert_actor!` requires an actor unless
  `allow_unauthorized_writes` is `true` and `require_actor` is `false`.
- `RecordingStudio::Authorization.authorize_write!` requires
  `config.authorize_write` unless `allow_unauthorized_writes` is `true`.
- The install initializer comments out a sample `authorize_write` that allows
  a write when an actor is present. Uncomment it, or set your own authorizer.
- `root_recording_for` still creates the root `Recording` row without this
  gate. Child writes still go through `record!`.

### Upgrade steps

1. Set a write authorizer and an actor resolver.

```ruby
RecordingStudio.configure do |config|
  config.actor = -> { Current.actor }
  config.authorize_write = lambda { |root_recording:, actor:, **|
    actor.present? && Current.user&.can_write?(root_recording)
  }
end
```

Pass `actor:` on background jobs and other writes that have no `Current.actor`.

2. Only if you must keep the old open writes during a migration:

```ruby
RecordingStudio.configure do |config|
  config.allow_unauthorized_writes = true
end
```

The same key works in `config/recording_studio.yml`.

An app that upgrades without an authorizer or actor will see
`AuthorizationError` or `ActorRequired` on `record`, `revise`, and
`log_event!`.

## Upgrading To 6.4.0

`instrumentation_enabled` is gone. Use `event_notifications_enabled`.

### What changed

- `RecordingStudio::Configuration` no longer defines
  `instrumentation_enabled` or `instrumentation_enabled=`.
- The install YAML template writes `event_notifications_enabled`.
- Loading YAML (or any `merge!` hash) with `instrumentation_enabled` warns
  through `RecordingStudio::Warnings.warn` and does not copy the value.

### Upgrade steps

Rename the key:

```yaml
event_notifications_enabled: true
```

Or in the initializer:

```ruby
config.event_notifications_enabled = true
```

## Upgrading To 6.3.2

This release raises the Rails floor and adds a security CI workflow. No
migration.

### What changed

- `recording_studio.gemspec` requires `rails` >= 8.1.4.1.
- `flat_pack` stays `>= 0.1.315`. The development Gemfiles still pin
  tag `v0.1.315`.
- `.github/workflows/security.yml` runs `bin/bundler-audit`,
  `bin/brakeman`, and `bin/importmap audit` in `test/dummy`.

### Upgrade steps

Move the host app to Rails 8.1.4.1 or newer, then `bundle update rails`.
Keep the existing `flat_pack` pin unless a later release raises that
floor.

## Upgrading To 6.3.1

This release reports config load errors through `RecordingStudio::Warnings.warn`.
No migration. Boot still does not raise, and defaults stay in place.

### What changed

- `config_for(:recording_studio)` and `config.x.recording_studio` still rescue
  `StandardError`. The rescue now warns with the config source, error class,
  and message instead of ignoring the error. A missing
  `config/recording_studio.yml` does not warn.

### Upgrade steps

None. Watch logs for `[RecordingStudio] Could not load` if a present YAML file
or `config.x.recording_studio` fails to read.

## Upgrading To 6.3.0

This release adds a built-in backdrop the host can share, and a way for a
page to opt into it. No migration.

### What changed

- The gem ships `app/assets/images/recording_studio/default_background.svg`.
  `RecordingStudio::DEFAULT_BACKGROUND_IMAGE` is that logical path.
- `RecordingStudio.configuration.default_background_image` starts as that
  path. `RecordingStudio.configure`, `config/recording_studio.yml`, and
  `config.x.recording_studio` can replace it. Every gem that reads the
  setting sees the host value.
- `recording_studio_default_background_image` returns the configured path,
  stripped. A blank configuration returns `nil`.
- `recording_studio_background_image` with no argument, `true`, or `:default`
  writes that path to `content_for :background_image`. A string writes that
  string. `nil`, `false`, and `""` write nothing and return `nil`.
- The default layout still skips `layout.background` when the slot is
  missing or blank. The strings `"true"` and `"default"` resolve to the
  configured image. The string `"false"` resolves to no image. Any other
  non-blank string is used as the image path.
- The engine appends `app/assets/images` when `config.assets` exists, and
  appends `"recording_studio/default_background.svg"` to
  `config.assets.precompile` when that list exists.

### Upgrade steps

No steps for hosts that already use `recording_studio/default_layout` and
do not want a backdrop. Those pages stay as they are.

To share one image across gems:

```ruby
RecordingStudio.configure do |config|
  config.default_background_image = "/backgrounds/studio.webp"
end
```

The same key works in `config/recording_studio.yml`:

```yaml
default_background_image: "/backgrounds/studio.webp"
```

To use the shared image on one page:

```erb
<% recording_studio_background_image %>
```

`recording_studio_background_image(true)` and
`recording_studio_background_image(:default)` do the same thing.
`content_for :background_image, "default"` does too.

To use a different image on one page:

```erb
<% recording_studio_background_image("/photos/cover.png") %>
```

## Upgrading To 6.2.0

This release adds an optional background image and a page width on the
default layout. No migration.

### What changed

- `RecordingStudio::LayoutHelper#recording_studio_background_image` writes
  `content_for :background_image` and returns `nil`. A view can set the same
  slot with `content_for :background_image, url`.
- When the URL is present, the default layout calls `layout.background` with
  `image_tag` (`alt=""`, `loading="lazy"`). `FlatPack::PageLayout` paints
  that image as the blurred backdrop (`fp-backdrop`, with a tint layer).
- A blank or missing URL leaves the page as it was. The layout does not
  render `layout.background`.
- `RecordingStudio::LayoutHelper#recording_studio_page_width` writes
  `content_for :page_width` and returns `nil`. A view can set the same slot
  with `content_for :page_width, :wide`.
- The layout passes that value to `FlatPack::PageLayout` as `width:`.
  Flatpack accepts `:narrow`, `:default`, `:wide`, and `:full`. A blank
  value stays `:default`.

### Upgrade steps

No steps for hosts that already use `recording_studio/default_layout`.

To set a backdrop and a wider column:

```erb
<% recording_studio_background_image("/photos/cover.png") %>
<% recording_studio_page_width(:wide) %>
```

The same slots, without the helpers:

```erb
<% content_for :background_image, "/photos/cover.png" %>
<% content_for :page_width, :wide %>
```

A host layout that replaces the default and wants these slots reads
`content_for(:background_image)` and `content_for(:page_width)`. Render the
image inside `FlatPack::PageLayout`'s `background` slot, and pass the width
to `FlatPack::PageLayout::Component.new`.

## Upgrading To 6.1.0

This release adds a custom right-side slot on the default layout. No
migration.

### What changed

- `RecordingStudio::LayoutHelper#recording_studio_page_nav_right` writes
  `content_for :page_nav_right` and returns `nil`. A view can set the same
  slot with `content_for :page_nav_right`.
- The default layout draws `FlatPack::TopNav` when the back row,
  `page_nav_button_group`, or `:page_nav_right` is present.
- `nav.right` renders `:page_nav_right` first and the button group second.
  TopNav's right section is `flex items-center justify-end gap-2`, so the
  two siblings sit side by side. One item has no extra wrapper.
- `register_page_nav` behavior is unchanged.

### Upgrade steps

No steps for hosts that already use `recording_studio/default_layout`.

To add a custom control:

```erb
<% recording_studio_page_nav_right do %>
  <%= render FlatPack::Button::Component.new(
    text: "New note",
    icon: "plus",
    icon_only: true,
    round: true,
    style: :default,
    size: :sm,
    href: new_note_path
  ) %>
<% end %>
```

A host layout that replaces the default and wants this slot reads
`content_for(:page_nav_right)` and renders it beside
`page_nav_button_group`.

## Upgrading To 6.0.3

This release requires `flat_pack` 0.1.315. The default layout top nav uses
`size: :lg`. Round back and close buttons use Flatpack's default style.

### What changed

- `flat_pack` >= 0.1.315 is required. Pin tag `v0.1.315`.
- The default layout top nav is `FlatPack::TopNav::Component.new(padding: :none, size: :lg)`.
  The header carries `data-fp-top-nav-padding="none"` and `data-fp-top-nav-size="lg"`.
- Round back and close buttons pass `style: :default`. The rendered buttons
  carry `data-fp-style="default"`.
- An outlined `page_nav_button_group` uses Flatpack's default surface fill and border.
- `FlatPack::Flash` can render a flash hash you pass in. The default layout
  still uses `FlatPack::Alert` for notice and alert. Adopt `FlatPack::Flash`
  only where you want that component.
- `DateInput` and `DateRangeInput` keep the same public kwargs, HTML, data
  attributes, and Stimulus identifiers.

### Upgrade steps

```ruby
gem "flat_pack", git: "https://github.com/bowerbird-app/flatpack.git", tag: "v0.1.315"
```

Then `bundle update flat_pack`.

```erb
<% flat_pack_page_nav(round: true, style: :default, anchor_href: root_path, anchor_tooltip: "Home") %>
```

Add `style: :default` to every existing `flat_pack_page_nav(round: true, ...)` call.

## Upgrading To 6.0.2

Install wiring and dummy screens now follow Flatpack v0.1.311. The default
layout shell is unchanged: `PageLayout` (`width: :default`), `TopNav`
(`padding: :none`), round back and anchor buttons, and one outlined
`page_nav_button_group` with `collapse: :menu`.

### What changed

- Stylesheets load Flatpack first and the host Tailwind sheet last. The
  viewport meta includes `viewport-fit=cover`.
- The dummy Tailwind entry scans the installed gem. It does not copy
  `--font-*` or `--radius-*`. Those tokens stay in `flat_pack/variables`.
- The JavaScript entry calls `initLocalTimes` on `DOMContentLoaded` and
  `turbo:load`.
- A card header uses the card padding. `padding: :none` insets nothing in
  the header. Section titles inside a card use `size: :md, spacing: :none`.
- Flashes are plain `FlatPack::Alert` calls. Stack them with `Grid`
  `gap: :lg`. Alert has no spacing prop, so hosts do not pass a margin class.
  Form actions use `Collection` `layout: :wrap, gap: :sm`.

### Upgrade steps

1. Put `stylesheet_link_tag` for `flat_pack/variables`, `flat_pack/application`,
   and `flat_pack/rich_text` before the host Tailwind tag.
2. Set the viewport meta to `width=device-width,initial-scale=1,viewport-fit=cover`.
3. Point Tailwind `@source` at the installed gem's `app/components` (and
   helpers). Do not add `--color-fp-*`, and do not re-declare `--font-*` or
   `--radius-*` in the host sheet.
4. Call `initLocalTimes` from the JavaScript entry, and pin any TipTap
   packages from the current `flat_pack:install` list that the importmap lacks.
5. Remove `padding: :none` from cards that have a header. Replace
   `SectionTitle` `class: "my-0"` with `spacing: :none` (`size: :md` inside
   a card). Drop margin utilities such as `class: "mb-4"` on Alert,
   Breadcrumb, and the other Flatpack components.

## Upgrading To 6.0.1

This is a dependency upgrade. The page shell is unchanged.

### What changed

- `flat_pack` >= 0.1.311 is required. Pin tag `v0.1.311`.
- `view_component` must be `>= 4.14` and `< 5`. This release resolves 4.19.0.
  A component instance renders once. A second render raises
  `ViewComponent::ReusedInstanceError`.
- `ViewComponent::ExperimentallyCacheable` is now `ViewComponent::Cacheable`,
  and caching is on for every component. Remove
  `include ViewComponent::ExperimentallyCacheable`.

### Upgrade steps

```ruby
gem "flat_pack", git: "https://github.com/bowerbird-app/flatpack.git", tag: "v0.1.311"
```

Then `bundle update view_component`. Build a new component instance for each
render. Do not keep an instance and render it again.

## Upgrading To 6.0.0

This is a breaking upgrade. The default layout uses Flatpack's page layout,
top nav, and page-nav registry. There is no compatibility shim.

### What changed

- The shell is `FlatPack::PageLayout` (`width: :default`). `top_nav_width`
  stays `:content` and `content_scroll` stays `:below`, so the bar matches
  the column and sits above the title. When the view sets back, close, or
  page actions, the layout renders `FlatPack::TopNav` with `padding: :none`.
  Back and close are two round buttons on the left (`flat_pack_page_nav(round: true)`
  and `flat_pack_page_nav_tag`). Page actions are one button group on the
  right (`page_nav_button_group` with `variant: :outlined`, ghost `sm` for
  every role, and `collapse: :menu`). Below 768px that group is the phone
  menu. Back and close stay visible. `<html>` is `data-theme="rounded"`.
- `FlatPack::PageTitle` reads `content_for :title` and `content_for :subtitle`.
  Flash alerts render above the title.
- `recording_studio_page_nav` and `recording_studio_page_nav_right` are
  removed, along with the `page_nav_*` content_for slots. The layout does
  not read `recording_studio.core.navigation` for back and close labels.
  Pass `back_tooltip` and `anchor_tooltip` to `flat_pack_page_nav`, or leave
  Flatpack's labels.
- `flat_pack` >= 0.1.311 is required. Pin tag `v0.1.311`. Do not pass
  `floating_top_nav:` or `mobile_menu:`. Both raise. Card no longer sets
  `h-full`. A `collapse: :menu` trigger with no `menu_label` is the bars glyph.

### Upgrade steps

```ruby
gem "flat_pack", git: "https://github.com/bowerbird-app/flatpack.git", tag: "v0.1.311"
```

In each view that used the old helper:

```erb
<% content_for :title, "Field notes" %>
<% content_for :subtitle, "Packing list for the next shoot." %>
<% flat_pack_page_nav(round: true, back_href: notes_path, back_tooltip: "Notes", anchor_href: root_path, anchor_tooltip: "Home") %>
<% register_page_nav "New page", new_note_path, role: :primary, icon: :plus %>
<% register_page_nav "Delete", note_path, role: :destructive, icon: :trash, overflow: true %>
```

`role` is `:primary`, `:secondary`, or `:destructive`. `overflow: true`
parks that action in the group's More menu. Skip `register_page_nav` when
the screen has no page actions. The layout does not render an empty group.

A host layout that replaces the default must call `flat_pack_page_nav_tag`
and `page_nav_button_group` itself, render `FlatPack::PageTitle` from
`:title` and `:subtitle`, and keep the Flatpack stylesheets
(`flat_pack/variables`, `flat_pack/application`, `flat_pack/rich_text`) and
flash alerts.

Load Flatpack CSS with Tailwind `@source` globs for `app/components` and
`app/helpers`. Do not fork `--color-fp-*`. Re-set kit radii on unlayered
`:root` so Tailwind's `--radius-md` does not win. Pin `flat_pack/copy`,
`flat_pack/clipboard`, and `flat_pack/local_time` on the importmap along
with the controller pins.

## Upgrading To 5.0.0

This is a breaking upgrade. `RecordingStudio::UsesDefaultLayout` is removed.
There is no compatibility shim.

### What Changed

- Controllers opt in with the class macro `recording_studio_layout`. The block
  returns that gem's layout setting and is evaluated in the controller with no
  arguments. The macro defines `recording_studio_resolved_layout`, declares
  `layout :recording_studio_resolved_layout`, and adds
  `helper RecordingStudio::LayoutHelper`. Subclasses inherit the declaration
  through Rails, including when a parent class already opted in.
- Lookup order: the block's setting when it is not `nil`, then
  `RecordingStudio.configuration.layout` when that is not `nil`, then
  `RecordingStudio::DEFAULT_LAYOUT` (`"recording_studio/default_layout"`).
- A setting may be a layout name, `false` (no layout), `nil` (try the next
  level), or a callable. Call the callable as `call(controller:)`. It returns
  a String, `nil`, or `false` with the same meaning. A positional parameter
  raises `ArgumentError`. A callable that returns `nil` now falls through; it
  no longer selects a nil layout.
- `layout "name"` or `layout false` on a gem or host subclass still wins.
- `RecordingStudio::ApplicationController` uses the same lookup. An unset
  `configuration.layout` selects `RecordingStudio::DEFAULT_LAYOUT`, not
  `"application"`.
- `recording_studio/action_layout` is removed, including its shared partial,
  the `page_nav` partial, and the dummy `/action_layout_demo` route. Show,
  new, and edit screens use the default layout. The view generator no longer
  emits TopNav slots.
- The default layout is one minimal page shell: back and anchor only. It no
  longer reads `:body_theme`, `:seo_image`, `:page_nav_back_icon`,
  `:page_nav_back_style`, `:page_nav_back_size`, or `:page_nav_anchor_icon`.
  `recording_studio_seo_image` is removed. Back stays `chevron-left` /
  secondary / md. The anchor stays `x-mark` and appears only when
  `page_nav_anchor_url` is set. `:title`, `:head`, `:seo_description`,
  back and anchor URL and label, `:page_nav_right`, Flatpack stylesheets,
  and flash alerts stay. See
  [docs/layouts/default_layout.md](layouts/default_layout.md#host-layout-contract).
- Give each gem surface its own setting (default `nil`) and its own base
  controller block. A host sets `RecordingStudio.configuration.layout` for
  every nil block, or sets one gem setting to override that surface.
- `flat_pack` (>= 0.1.311) is a required runtime dependency. See
  [Upgrading to 6.0.0](#upgrading-to-600) for the current page shell.
  `flat_pack` is not on RubyGems. Add the git source in the host Gemfile:

  ```ruby
  gem "flat_pack", git: "https://github.com/bowerbird-app/flatpack.git", tag: "v0.1.311"
  ```

### Upgrade Steps

On the gem's base controller, replace the concern and any hard-coded
`layout "recording_studio/default_layout"`:

```ruby
class ApplicationController < ActionController::Base
  recording_studio_layout { RecordingStudioX.configuration.layout }
end
```

Leave the block returning `nil` when the gem has no layout of its own. Core
`configuration.layout` and then `RecordingStudio::DEFAULT_LAYOUT` apply.

To force the host application layout for every controller that reaches core:

```ruby
RecordingStudio.configure do |config|
  config.layout = "application"
end
```

A controller that renders with no layout declares that itself:

```ruby
class PreviewsController < ApplicationController
  layout false
end
```

`RecordingStudio::Layout.hardcoded_layout_paths(root)` lists remaining
`layout "recording_studio/..."` calls. `rake recording_studio:check_layouts`
exits non-zero when the app tree still has one. Pass `ignore:` for a file
that should stay.

## Upgrading To 4.7.1

This is a patch upgrade. The default layout name is unchanged.

### What Changed

- The shared default layout renders `FlatPack::PageNav` with the ordered row
  API: `with_back`, `with_close`, and `with_item`. `page_nav_back_url` is the
  back control href. `page_nav_back_label` and `page_nav_anchor_label` are
  tooltips. The right-hand cluster is a `with_item` block pushed with
  `ml-auto`.
- Development and test depend on `flat_pack` tag v0.1.311. Page nav keywords
  removed in Flatpack 0.1.274 raise if a host still passes them. The dummy
  sign-in card uses style `:shaded` because `:elevated` is no longer a card
  style.
- `RecordingStudio.configuration.layout` lets a host set the layout used by
  core controllers. A String names the layout. A lambda or proc is called as
  `call(controller:)`. `nil` keeps the previous layout: `"application"` on
  `RecordingStudio::ApplicationController`, and
  `"recording_studio/default_layout"` when a controller includes
  `RecordingStudio::UsesDefaultLayout`.

### Upgrade Steps

No migration is required. Hosts that use the shared layouts as-is need no
change.

Hosts that override the core layout or the page nav partial must render
`FlatPack::PageNav` with the Flatpack >= 0.1.274 API. Do not pass `back_icon`,
`back_label`, `back_style`, `back_size`, `anchor_icon`, `anchor_label`,
`anchor_href`, or `right_slot` into `FlatPack::PageNav::Component`. Do not
pass raw `params` into `with_close`. A close href comes from
`page_nav_anchor_url`. When a screen needs the safe return URL, use
`flat_pack_return_to` or `FlatPack::ReturnTo.origin_url`.

To select a layout from the host, set `layout` in the Recording Studio
initializer:

```ruby
RecordingStudio.configure do |config|
  config.layout = "application"
end
```

```ruby
RecordingStudio.configure do |config|
  config.layout = ->(controller:) { "recording_studio/default_layout" }
end
```

## Upgrading To 4.7.0

This is a minor upgrade. Default English interface text is unchanged.

### What Changed

- Addon engines can register additional English locale files for the final
  shipped-English fallback via
  `RecordingStudio::Translation.register_shipped_english(path)`.
- Registration is boot-time only (engine initializer). Missing or malformed
  registered files are skipped; `nil`/blank paths raise `ArgumentError`.
- The fallback table deep-merges base `config/locales/en.yml` with every
  registered file (de-duplicated by expanded path). Registrations persist
  across Rails code reload; the table is rebuilt on `to_prepare`.
- Fallback order is unchanged: loaded `:en`, then caller `default:`, then the
  merged shipped table. Present keys remain byte-identical to `I18n.t`.

### Upgrade Steps

No migration is required for hosts.

Addon gems that ship `recording_studio.<gem>.*` keys need RecordingStudio
`>= 4.7` (or a `respond_to?(:register_shipped_english)` guard) and should
register their `config/locales/en.yml` from an engine initializer at boot so
English remains available when the loaded `:en` backend no longer has those
keys:

```ruby
initializer "recording_studio_example.register_shipped_english",
            before: "recording_studio.load_shipped_english" do
  next unless RecordingStudio::Translation.respond_to?(:register_shipped_english)

  RecordingStudio::Translation.register_shipped_english(
    root.join("config/locales/en.yml")
  )
end
```

## Upgrading To 4.6.0

This is a minor upgrade. Default English interface text is unchanged.
Gem-shipped `recording_studio.*` keys now fall back when the active locale has
no translation: loaded `:en` (host English overrides included), then the
caller's `default:`, then an eager-loaded, deep-frozen copy of the gem's own
`config/locales/en.yml` (reset on Rails code reload).

### What Changed

- New `RecordingStudio.t` / `RecordingStudio::Translation.t` helper looks up a
  key in the active locale and, when missing, uses the loaded `:en` value via
  `I18n.t(..., locale: :en)`, then the caller's `default:`, then the
  gem-shipped English table (eager-loaded and deep-frozen at boot; reset on
  Rails code reload). Non-gem keys and present locale values pass through like
  `I18n.t`. `_html` keys escape interpolation args like view `t`. A missing
  `_html` key with a non-interpolating caller `default:` stays unsafe like
  view `t`; an interpolating caller `default:` is stricter (args escaped,
  result `html_safe`).
- Default layout, shared page-nav, and `Labels.empty_label` call
  `RecordingStudio.t` instead of `t(...)` / `I18n.t(...)` with hand-copied
  English `default:` strings.
- `en.yml` is byte-identical to 4.5.0. No new keys.

### Upgrade Steps

No migration is required. English hosts need no change.

Hosts that set raise-on-missing translations will no longer raise for
gem-shipped keys resolved through `RecordingStudio.t` (including the layout /
Labels call sites) when loaded `:en` or the gem-shipped table has the key.
Host overrides in the active locale still win.

Partial pluralization in a non-English locale (for example French with only
`one` and a `count` of 5) still raises `I18n::InvalidPluralizationData`, the
same as bare `I18n.t` — the English fallback does not fill missing plural
keys.

To override or add another language, set the existing
`recording_studio.core.navigation.*` and `recording_studio.core.labels.empty`
keys in the host's `config/locales`.

## Upgrading To 4.5.0

This is a minor upgrade. Default English interface text is unchanged. Empty
label helpers now resolve through Rails I18n at call time.

### What Changed

- `RecordingStudio::Labels` empty markers use
  `recording_studio.core.labels.empty` via `Labels.empty_label` (and the
  existing blank-input paths on `name_for` / `label_for` / `type_label_for` /
  `type_plural_label_for` / `title_for`).
- The public constant `Labels::EMPTY_LABEL` remains the English `"—"` string
  for direct references; it is not locale-aware.
- Label helpers return an unfrozen I18n string (not the frozen `EMPTY_LABEL`
  constant object). Do not use `equal?` / `frozen?` against the constant;
  compare with `Labels.empty_label`.
- `Recording#name` / `Recording#label` detect the empty marker via
  `Labels.empty_label` so translated empty markers still fall back to the
  type label.
- Layout / page-nav `t(...)` calls pass English `default:` values so a host
  locale with no fallback never shows “translation missing”.
- `.release-please-manifest.json` matches `RecordingStudio::VERSION`.
- `RecordingStudio::Labels.label_for` works as a module function (previously
  the alias was instance-only after `module_function`).

Keys added:

| Key | English |
| --- | --- |
| `recording_studio.core.labels.empty` | — |

Left untranslated on purpose: developer `ArgumentError` / authorization /
capability exceptions, generator CLI text, log lines, AR validation messages
that name internal hierarchy fields (`parent_recording_id`, root recording),
config default `app_name` (`"RecordingStudio"`), the developer placeholder
`CHANGE_APP_NAME_IN_DEFAULT_LAYOUT`, icon/style tokens, and dynamic
recordable/user content.

### Upgrade Steps

No migration is required. English hosts need no change.

If you compared helper output to `RecordingStudio::Labels::EMPTY_LABEL`
(including `equal?` or `frozen?` checks), switch to `Labels.empty_label`.
That comparison stays correct when the active locale translates
`recording_studio.core.labels.empty`.

To override or add another language, set the key above (and the existing
`recording_studio.core.navigation.*` keys) in the host's `config/locales`.

## Upgrading To 4.4.0

This is a non-breaking upgrade. Rendered English interface text is unchanged.
Callers that pass their own PageNav labels via `content_for` keep working.

### What Changed

- Static layout/page-nav copy in the gem's own views uses Rails I18n keys under
  `recording_studio.core.navigation`.
- The gem ships English only in `config/locales/en.yml` (Rails engines load
  that path by default). There is no dependency on
  `recording_studio_internationalization`.

Keys added:

| Key | English |
| --- | --- |
| `recording_studio.core.navigation.back` | Back |
| `recording_studio.core.navigation.go_back` | Go back |
| `recording_studio.core.navigation.close` | Close |
| `recording_studio.core.navigation.page` | Page navigation |
| `recording_studio.core.navigation.action_page` | Action page navigation |

Left untranslated on purpose: the developer placeholder
`CHANGE_APP_NAME_IN_DEFAULT_LAYOUT`, icon/style tokens, flash/user content, and
caller-provided titles/labels.

### Upgrade Steps

No migration is required. English hosts need no change. To override or add
another language, set the keys above in the host's `config/locales`.

## Upgrading To 4.3.0

This is a non-breaking upgrade. Existing `UsesDefaultLayout` hosts keep the
same PageNav-rendered output.

### What Changed

- Public `recording_studio/default_layout` is a thin wrapper around
  `recording_studio/shared/_default_layout`. Markup and slots are unchanged.
- `rails g recording_studio:views RESOURCE` scaffolds FlatPack templates.

### Upgrade Steps

No migration is required for a 4.3.0 install. 5.0.0 removes the TopNav
layout this release added. Follow [Upgrading to 5.0.0](#upgrading-to-500).

## Upgrading To 4.2.1

This is a non-breaking upgrade. Recording, recordable, and host APIs are unchanged.

### What Changed

Cloud Agent Builds run `.cursor/install.sh`, then `.cursor/fetch-skills.sh`.
On a warm snapshot the install hook skips apt, ruby-build, db:prepare, and
tailwind when Ruby, bundle, and Postgres are already usable. A skippable
provision failure does not fail the Build. Fetch-skills always runs last.

The repository gitignores `.cursor/skills/` and `.cursor/rules/`. It does not
vendor `SKILL.md` or plugin `*.mdc` files. The gemspec still packages only
`app`, `config`, `db`, and `lib`, plus the license, Rakefile, and README.

See [Cursor skills in Cloud Agents](cursor-skills.md).

### Upgrade Steps

No migration is required.

Rebuild the Cloud Agent environment with Draft off so Build loads the pack.

## Upgrading To 4.2.0

This is a non-breaking upgrade. Existing `enable_capability` / `set_capability_options` call sites keep working.

### What Changed

- Core adds `RecordingStudio::Capabilities.include_for(:name, **options, &block)`.
- On include, the factory enables the named capability and stores options. It does not register the capability.
- The factory lives on `RecordingStudio::Capabilities`, not on the `RecordingStudio::Capability` concern mixed into `Recording`.
- Hosts enable a mixin with one verb: `include RecordingStudio::Capabilities::<Name>.to(**opts)`.
- Installing a mixin gem still does not enable it. Parent rules stay on `recording_studio_recordable`.

### Upgrade Steps

No migration is required.

Mixin authors can wrap the factory without moving option schemas into core:

```ruby
module RecordingStudio
  module Capabilities
    module Reviewable
      def self.to(**options)
        RecordingStudio::Capabilities.include_for(:reviewable, **options)
      end
    end
  end
end
```

Keep `register_capability` at boot, outside `.to` / `include_for`.

Hosts opt each recordable type in explicitly:

```ruby
class Page < ApplicationRecord
  recording_studio_recordable label: "Page", root: false, allowed_parent_types: ["Workspace"]

  include RecordingStudio::Capabilities::Reviewable.to(approval_class: "Approval")
end
```

## Upgrading To 4.1.0

This is a non-breaking upgrade. Existing root types stay owned buckets unless you opt a type into `shared: true`.

### What Changed

- `recording_studio_recordable` accepts `shared:` (default `false`).
- `shared: true` is only valid with `root: true` and cannot be combined with a non-empty `allowed_parent_types`.
- Shared roots remain valid `root_recording_for` targets and write/query boundaries.
- Capability-owned children cannot use a shared root as a direct parent, even if that type is also listed in
  `allowed_parent_types:`. Domain children still can, by listing the shared root type in `allowed_parent_types:`.
- New helpers: `shared_root_type?`, `shared_root_types`, `shared_root_declarations`, `shared_root?`,
  `shared_root_tree?`, plus `recording.shared_root?` and `recording.shared_root_tree?`.

### Upgrade Steps

No migration is required. Existing declarations omit `shared:` and keep the previous meaning.

To add a shared domain forest such as messages:

```ruby
class MessagesRoot < ApplicationRecord
  recording_studio_recordable label: "Messages", root: true, shared: true
end

class MessageGroup < ApplicationRecord
  recording_studio_recordable label: "Message group",
                              root: false,
                              allowed_parent_types: ["MessagesRoot"]
end
```

Then:

1. Register the types in `config.recordable_types`.
2. Persist the Messages root recordable and call `RecordingStudio.root_recording_for`.
3. Enable Accessible (and other capability-owned children) on `MessageGroup`, not on `MessagesRoot`.
4. Keep the shared root out of Root Switchable and Billing; those addons should treat `shared_root_types` as
   non-switchable, non-billable buckets.

Access grants on the shared root itself remain an Accessible follow-up. Core already rejects capability-owned children
as direct children of a shared root, including `record!` bypasses.

Helpful checks:

```ruby
RecordingStudio.shared_root_types
RecordingStudio.shared_root?(messages_root)
RecordingStudio.parent_allowed?(child_type: "MessageGroup", parent_recording: messages_root)
```

## Upgrading To 4.0.0

This guide covers the breaking changes between `3.x` and `4.0.0`: integrity hardening, Event append-only history,
query safety defaults, and removal of Recording's implicit default order.

## Upgrade Impact

This is a breaking upgrade for:

- callers that relied on `RecordingStudio::Recording` returning newest-first without `.recent` or an explicit `order:`
- code that updated or destroyed `RecordingStudio::Event` rows through ActiveRecord
- query call sites that pass `recordable_scope:`, Relation/Arel `recordable_filters:`, or subtree `scope:` procs
- `revert` call sites that pointed a recording at a snapshot outside that recording's event history
- apps that depended on `RecordingStudio::Services::ExampleService`

## What Changed

- `Recording` no longer has a `default_scope` order. Prefer `Recording.recent` or pass `order:` to query helpers.
- Events are append-only at the ActiveRecord layer. Intentional retention purges must use SQL `delete_all` (recording
  destruction uses `dependent: :delete_all` for events).
- Relation/Arel/proc recordable query escape hatches require
  `config.allow_unsafe_recordable_queries = true` or per-call `allow_unsafe_recordable_query: true`.
- `revert` validates that `to_recordable` appears in the target recording's history.
- Unique root index prevents duplicate root recordings for the same recordable.
- New optional production controls: `require_actor`, `authorize_write`, and `max_metadata_bytes`.
- `RecordingStudio.record!` fires `before_record` / `after_record` hooks.
- Template `ExampleService` was removed; keep using `Services::BaseService` for host/addon commands.

## Upgrade Steps

1. Install and run the harden migration.

```bash
rails g recording_studio:migrations
rails db:migrate
```

If you already installed from the fresh-install set, the generator should copy
`harden_recording_studio_indexes_and_constraints`. Resolve any duplicate root recordings before migrating if the unique
index cannot be created.

2. Replace implicit recording ordering.

```ruby
# before
RecordingStudio::Recording.where(root_recording_id: root.id).first

# after
RecordingStudio::Recording.recent.where(root_recording_id: root.id).first
# or
root.recordings_query(order: { updated_at: :desc }).first
```

3. Opt in where trusted code needs unsafe query escape hatches.

```ruby
RecordingStudio.configure do |config|
  config.allow_unsafe_recordable_queries = true # host-wide trusted mode
end

root.recordings_query(
  type: Page,
  recordable_scope: ->(scope) { scope.where(pages: { published: true }) },
  allow_unsafe_recordable_query: true # per-call opt-in
)
```

Hash `recordable_filters:` remain column-whitelisted and do not need the flag.

4. Ensure revert targets come from history.

```ruby
original = page_recording.recordable
root.revise(page_recording) { |page| page.title = "Updated" }
root.revert(page_recording, to_recordable: original) # ok: original is in history
```

5. Recommended production write hardening.

```ruby
RecordingStudio.configure do |config|
  config.require_actor = true
  config.authorize_write = lambda { |root_recording:, actor:, **|
    actor.present? && Current.user&.can_write?(root_recording)
  }
  config.max_metadata_bytes = 16_384
end
```

6. Replace any `ExampleService` usage with your own `BaseService` subclass.

## Compatibility Notes

- Idempotency keys and `root_recording_for` are race-safer under concurrency via unique indexes plus `RecordNotUnique`
  rescue.
- Counter caches may not decrement when events are purged with `delete_all`; recompute or adjust counters in retention
  jobs when needed.

---

# Upgrading To 3.0.0

This guide covers the breaking changes between `2.0.0` and `3.0.0`: declaration-enforced recordable hierarchies and
capability-owned child recordables.

## Upgrade Impact

This is a breaking upgrade for:

- host apps with configured ActiveRecord recordable types that do not declare `recording_studio_recordable(...)`
- apps that previously treated child-only recordables as roots
- addons that own internal child recordables but do not register them through
  `RecordingStudio.register_capability(..., source:, child_recordables:)`

## What Changed

- Every configured ActiveRecord recordable type is expected to call `recording_studio_recordable(...)`.
- Declarations now define the type label, optional plural label, root eligibility, and declared parent types.
- `config.require_recordable_declarations` defaults to `true`; missing declarations raise
  `RecordingStudio::MissingRecordableDeclaration`.
- Capability-owned child recordables fail closed when undeclared, even if
  `config.require_recordable_declarations = false`.
- Non-root recordables must declare `allowed_parent_types:` unless their parent allowance is derived from an enabled
  capability.
- `RecordingStudio.root_recording_for(recordable)` only accepts recordables declared with `root: true`.
- New child recordings must have an allowed `parent_recording`; invalid parent/child combinations raise
  `RecordingStudio::InvalidParent` before the recordable is saved.
- Direct `RecordingStudio::Recording` saves also validate declaration rules, so bypassing `record!` does not create valid
  orphan recordings.
- Parent recordings with children are restricted from destruction by the `child_recordings` association.
- Type labels now prefer declaration `label:` and `plural_label:` before legacy label methods.

## Upgrade Steps

1. List every configured recordable type and any addon-owned child recordables.

```ruby
RecordingStudio.configure do |config|
  config.recordable_types = ["Workspace", "Page", "Comment"]
end
```

Inventory any addon-owned child recordables that should no longer be expressed as host-app-specific
`allowed_parent_types:` declarations.

2. Add `recording_studio_recordable` to every configured ActiveRecord model.

```ruby
class Workspace < ApplicationRecord
  recording_studio_recordable label: "Workspace", plural_label: "Workspaces", root: true
end

class Page < ApplicationRecord
  recording_studio_recordable label: "Page", root: false, allowed_parent_types: ["Workspace", "Page"]
end

class Comment < ApplicationRecord
  recording_studio_recordable label: "Comment", root: false, allowed_parent_types: ["Page"]
end
```

Keep `allowed_parent_types:` on domain recordables. Only omit it for addon-owned child recordables whose parents are
derived from capability enablement.

3. Keep root creation and child creation separate.

```ruby
workspace = Workspace.find_or_create_by!(name: "Studio")
root_recording = RecordingStudio.root_recording_for(workspace)

page_recording = root_recording.record(Page) do |page|
  page.title = "Getting started"
end

comment_recording = root_recording.record(Comment, parent_recording: page_recording) do |comment|
  comment.body = "Looks good"
end
```

Use `root_recording_for` only for declared roots. Use `root_recording.record(..., parent_recording: ...)` for child
recordables whose declarations use `root: false`.

4. If you ship addon-owned child recordables, register them with their capability.

```ruby
RecordingStudio.register_capability(
  :accessible,
  RecordingStudioAccessible::RecordingMethods,
  source: "recording_studio_accessible",
  child_recordables: ["RecordingStudio::Access"]
)
```

Host recordables should enable capabilities through mixins:

```ruby
class Page < ApplicationRecord
  include RecordingStudioAccessible::Accessible
end
```

The mixin should call `RecordingStudio.enable_capability(:accessible, on: name)`. Core then derives the effective parent
allowance for `RecordingStudio::Access` under `Page`. Capability-owned child recordables must be registered, declared,
and non-root. `source:` is required when `child_recordables:` is present and is provenance metadata, not an authentication
boundary.

5. If you need a staged migration, temporarily disable strict missing-declaration enforcement.

```ruby
RecordingStudio.configure do |config|
  config.require_recordable_declarations = false
end
```

This only softens missing declarations into warnings. Invalid declarations and invalid hierarchy writes still raise.
It does not relax capability-owned child validation; undeclared capability children still fail closed.
Re-enable the default `true` setting after every configured type has a declaration.

6. Replace legacy type-label methods with declarations where practical.

```ruby
class Workspace < ApplicationRecord
  recording_studio_recordable label: "Workspace", plural_label: "Workspaces", root: true

  def recordable_name
    name
  end
end
```

`recordable_name` remains the preferred instance display-name hook. `recording_studio_label`,
`recordable_type_label`, and `recording_studio_type_label` remain compatibility fallbacks but are no longer the primary
type-label surface.

7. Run the focused validation tests for declaration, hierarchy, and capability-owned child behavior.

```bash
bundle exec ruby -Itest test/recordable_declarations_test.rb
bundle exec ruby -Itest test/capability_owned_recordables_test.rb
bundle exec ruby -Itest test/models/recording_api_methods_test.rb
bundle exec ruby -Itest test/dummy/test/models/commentable_capability_test.rb
```

## Common Upgrade Errors

| Error | Meaning | Fix |
| --- | --- | --- |
| `RecordingStudio::MissingRecordableDeclaration` | A configured ActiveRecord recordable type has no declaration. | Add `recording_studio_recordable(...)` to that model or temporarily set `require_recordable_declarations = false`. |
| `RecordingStudio::InvalidRecordableDeclaration` | A declaration is malformed, references an unregistered parent type, sets `shared: true` without `root: true`, or leaves a non-root type without any valid parent allowance. | Register the parent type in `config.recordable_types`, ensure labels/root/shared flags are valid, and declare `allowed_parent_types:` unless the type is capability-owned. |
| `RecordingStudio::RootNotAllowed` | A child-only recordable was used as a root. | Declare the type with `root: true` if it really is a root, or create it under an allowed parent recording. |
| `RecordingStudio::InvalidParent` | A child was recorded without a parent or under a disallowed parent type. | Pass `parent_recording:` and include that parent's recordable type in `allowed_parent_types:`. |
| `RecordingStudio::OrphanRecording` | A low-level new recording was attempted under an existing root without a parent. | Use `create_root_recording!` for root creation or pass `parent_recording:` for child creation. |
| `ArgumentError` | A capability registration declared `child_recordables:` without `source:`. | Add `source:` when registering capability-owned child recordables. |

## Helpful Introspection

```ruby
RecordingStudio.validate_recordable_declarations!
RecordingStudio.recordable_declarations
RecordingStudio.root_recordable_types
RecordingStudio.root_recordable_declarations
RecordingStudio.shared_root_types
RecordingStudio.shared_root_declarations
RecordingStudio.declared_parent_types_for("Page")
RecordingStudio.declared_allowed_parent_types_for("Page")
RecordingStudio.capability_parent_types_for("Comment")
RecordingStudio.capability_allowed_parent_types_for("Comment")
RecordingStudio.recordable_parent_allowances_for("Comment")
RecordingStudio.allowed_parent_types_for("Page")
RecordingStudio.child_recordable_types_for("Page")
RecordingStudio.parent_capabilities_for(child_type: "Comment", parent_type: "Page")
RecordingStudio.parent_allowed?(child_type: "Page", parent_recording: root_recording)
```

Use these helpers in upgrade tests or console checks to confirm that the configured hierarchy matches the app's intended
recording tree.

## Addon Capability Migration

RecordingStudio `3.0.0` makes capability-owned child recordables a core contract. Addons that own internal child
recordables should register them with their capability instead of asking host apps to call implementation-specific child
APIs.

```ruby
RecordingStudio.register_capability(
  :accessible,
  RecordingStudioAccessible::RecordingMethods,
  source: "recording_studio_accessible",
  child_recordables: ["RecordingStudio::Access"]
)
```

Host recordables should enable capabilities through mixins:

```ruby
class Page < ApplicationRecord
  include RecordingStudioAccessible::Accessible
end
```

The mixin should call `RecordingStudio.enable_capability(:accessible, on: name)`. Core then derives the effective parent
allowance for `RecordingStudio::Access` under `Page`. Capability-owned child recordables must be registered, declared,
and non-root. `source:` is required when `child_recordables:` is present and is provenance metadata, not an authentication
boundary.

## Adopting the Shared Default Layout

The page shell is `recording_studio/default_layout`. It renders
`FlatPack::PageLayout` (`width: :default`) and
`FlatPack::TopNav::Component.new(padding: :none, size: :lg)`. `top_nav_width`
stays `:content` and `content_scroll` stays `:below`. Back and close sit on
the left as two round buttons. One outlined page-action button group sits on
the right. The bar shares the column and sits above the title. `<html>` is
`data-theme="rounded"`.

`flat_pack` >= 0.5.19 is required. It is not on RubyGems. The development
Gemfile pins `https://github.com/bowerbird-app/flatpack.git` tag `v0.5.42`.
`PageLayout` takes `page_transition:` (`:none` or `:clear`) and
`page_transition_loader:` (`true` or `false`). The default layout reads
`content_for :page_transition` and falls back to
`configuration.layout_page_transition`, which starts as `:none`. The
loader stays off unless the transition is `:clear` and either
`configuration.layout_page_transition_loader` is `true` or the page,
helper, or `recording_studio/_default_layout_page_transition_loader`
partial supplies markup. Hosts that still have a manual
`flat_pack/heroicons` importmap pin, or a `flat-pack--icon` controller
registration, remove both. Icons render on the server.

```erb
<% content_for :title, "Workspaces" %>
<% content_for :subtitle, "Pick one to open." %>
<% flat_pack_page_nav(round: true, style: :default, anchor_href: root_path, anchor_tooltip: "Home") %>
<% register_page_nav "New workspace", new_workspace_path, role: :primary, icon: :plus %>
<% recording_studio_seo_description("Workspaces for your team") %>
```

Opt in with `recording_studio_layout`. Set `RecordingStudio.configuration.app_name`
for the document-title fallback. Head content uses `default_layout_head` or
`app/views/recording_studio/_default_layout_head.html.erb`.
`_default_layout_before` can set slots before they are read.
`_default_layout_body_end` and `content_for :body_end` append markup after
the page layout.

Full contract, slots, and the phone menu: [docs/layouts/default_layout.md](layouts/default_layout.md).
The dummy `/layout_demo` route, `/layout_demo_hooks`, and workspace show page are the working examples.
