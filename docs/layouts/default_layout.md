# RecordingStudio Default Layout

`recording_studio/default_layout` is the shared page shell. It does not
assume a sidebar or a page kind. The public layout file wraps
`app/views/recording_studio/shared/_default_layout.html.erb`.

The shell is `FlatPack::PageLayout`. Width defaults to `:default`. A view
can set `:narrow`, `:wide`, or `:full`. Nothing else wraps
that component. `top_nav_width` stays `:content` and `content_scroll` stays
`:below`, so the bar matches the column and sits above the title. When the
view sets back, close, page actions, `:page_nav_left`, `:page_nav_left_after`,
or `:page_nav_right`, the layout draws one
`FlatPack::TopNav::Component.new(padding: :none, size: :lg)`.
`:page_nav_left` sits before back and close. `:page_nav_left_after` sits
after them. Page actions and custom right-side HTML sit on the right.

> **Prerequisite:** `flat_pack` >= 0.5.19 is required. The layout renders
> Flatpack components directly and passes `page_transition:` and
> `page_transition_loader:` to `FlatPack::PageLayout`. `flat_pack` is not
> on RubyGems. The gemspec declares the dependency, and the host Gemfile
> supplies the git source (`https://github.com/bowerbird-app/flatpack.git`,
> tag `v0.5.19`). Hosts that still pin a manual `flat_pack/heroicons`
> importmap entry, or register `flat-pack--icon`, remove both. Icons
> render on the server.

## What it provides

- Back and close from `flat_pack_page_nav(round: true, style: :default, ...)` /
  `flat_pack_page_nav_tag`. They are two round buttons with `data-fp-style="default"`, not a group or a card.
- `content_for :page_nav_left`, set with `recording_studio_page_nav_left`
  or `content_for` directly. The layout places that HTML before the back
  row inside `nav.left`.
- `content_for :page_nav_left_after`, set with
  `recording_studio_page_nav_left_after` or `content_for` directly. The
  layout places that HTML after the back row, still inside `nav.left`.
  The order is `:page_nav_left`, then the back row, then
  `:page_nav_left_after`. TopNav's left section is
  `flex items-center gap-2`, so those siblings sit side by side. Any one
  of the three is enough to draw the left side and the top nav. An empty
  slot renders nothing, and a single item has no extra wrapper.
- One `page_nav_button_group` (`variant: :outlined`, ghost `md` for every
  role, `collapse: :menu`) for `register_page_nav` entries. An empty bucket
  renders nothing. Outlined does not restyle the children, so primary stays
  ghost, the same as the other roles. The group uses Flatpack's default
  surface fill and border.
- `content_for :page_nav_right`, set with `recording_studio_page_nav_right`
  or `content_for` directly. The layout places that HTML before the button
  group inside `nav.right`. TopNav's right section is
  `flex items-center justify-end gap-2`, so the group and the custom HTML
  sit side by side. Either one is enough to draw the right side. An empty
  slot renders nothing, and a single item has no extra wrapper.
- `TopNav` uses `size: :lg` (`data-fp-top-nav-size="lg"`). It does not fold.
  Below 768px the button group is the only phone menu. Back and close stay
  visible. Omit `menu_label`, so the trigger is the bars glyph.
- `FlatPack::PageTitle` from `:title` and `:subtitle`, with `class: "fp-on-backdrop"`. The layout reads those slots with `recording_studio_layout_content`, which strips them and keeps the HTML-safe flag `content_for` set when it escaped the string. `.fp-on-backdrop` recolours the heading and subtitle only inside `[data-flat-pack-layout-background]`. Without a backdrop the class does nothing. `TopNav` does not get that class: the outlined page-action group keeps its surface fill, and ghost labels stay on `--button-ghost-text-color`.
- The page body via `yield`.
- `<title>`, optional description, and OpenGraph title, type, url,
  description, and site name. `:document_title` overrides `<title>`
  without changing the visible heading. `:og_title`, `:og_description`,
  `:og_type`, and `:og_url` override those Open Graph tags.
- `yield :head`, and `recording_studio/_default_layout_head` when that
  partial is on the view path.
- `recording_studio/_default_layout_before` when that partial is on the
  view path. It runs before the slot reads. Anything it prints is discarded.
  `content_for` inside it is kept.
- `recording_studio/_default_layout_body_end` when that partial is on the
  view path, then `yield :body_end`. Both sit after the page layout and
  before `</body>`.
- Stylesheets `flat_pack/variables`, `flat_pack/application`, and
  `flat_pack/rich_text`, then the host Tailwind sheet, plus the importmap
  when the host defines `javascript_importmap_tags`.
- Viewport meta `width=device-width,initial-scale=1,viewport-fit=cover`.
- CSRF and CSP meta tags. When `publishable_document_security_tags` is defined, the layout renders that helper so Recording Studio Publishable can omit the tags on a public HTTP-cached page. When the helper is not defined, the layout renders `csrf_meta_tags` and `csp_meta_tag`.
- Flash uses `FlatPack::Flash`. The default is toasts. A toast region
  holds the notice and the alert, and each toast dismisses after 5 seconds.
  `content_for :flash_style, "inline"` or
  `RecordingStudio.configuration.layout_flash_style = :inline` keeps the
  messages in the page. Inline mode stacks them with `FlatPack::Flash`
  `as: :alert` above the title. A `Grid` `gap: :lg` separates that stack,
  the title, and the page. An empty flash renders neither.
- Page transitions stay off. `content_for :page_transition, "clear"` or
  `RecordingStudio.configuration.layout_page_transition = :clear` passes
  `:clear` to `FlatPack::PageLayout`, which connects
  `flat-pack--page-transition`. `"none"` and the default `:none` add
  nothing. The page slot wins. Any other slot value uses the config.
- The page-transition loader stays off.
  `RecordingStudio.configuration.layout_page_transition_loader = true`
  shows Flatpack's default spinner, and only when the resolved transition
  is `:clear`. `content_for :page_transition_loader` or
  `recording_studio_page_transition_loader` replaces that spinner.
  When the slot is blank, `recording_studio/_default_layout_page_transition_loader`
  fills it if that partial is on the view path. The slot wins over the
  partial. A `:none` transition never renders the loader.
- `<html>` `lang` from `I18n.locale` in BCP 47 form (`pt_BR` becomes `pt-BR`), `dir` from `recording_studio.direction` (`ltr`, `rtl`, or `auto`; anything else is `ltr`), and `data-theme="rounded"`. `recording_studio_html_attributes` returns those attributes. English ships `recording_studio.direction: ltr`.
- Document title and site-name fallback from
  `RecordingStudio.configuration.app_name`.

## Opting in from a controller

Call the class macro on the gem's base controller. Subclasses inherit it
through Rails.

```ruby
class ApplicationController < ActionController::Base
  recording_studio_layout { RecordingStudioX.configuration.layout }
end
```

The macro stores the block, defines `recording_studio_resolved_layout`,
declares `layout :recording_studio_resolved_layout`, and adds
`helper RecordingStudio::LayoutHelper`. The block is evaluated in the
controller with no arguments and returns that surface's layout setting.

Lookup uses the first value that is not `nil`:

1. The block's setting.
2. `RecordingStudio.configuration.layout`.
3. `RecordingStudio::DEFAULT_LAYOUT` (`"recording_studio/default_layout"`).

`false` means no layout and does not fall through. A callable is invoked as
`call(controller:)` and returns a String, `nil`, or `false`. A positional
parameter raises `ArgumentError`.

`layout "name"` or `layout false` on a subclass replaces the inherited
resolver. `RecordingStudio::ApplicationController` calls the macro with no
block, so core screens use the same lookup.

Do not hard-code `layout "recording_studio/default_layout"`.
`RecordingStudio::Layout.hardcoded_layout_paths(root)` and
`rake recording_studio:check_layouts` report those calls.

## Gem adoption

One setting per surface, defaulting to `nil`. Each surface has its own base
controller and its own block. A `nil` setting lets the host's core layout,
then `RecordingStudio::DEFAULT_LAYOUT`, decide.

```ruby
module Library
  class ApplicationController < ActionController::Base
    recording_studio_layout { RecordingStudioLibrary.configuration.library_layout }
  end
end
```

## Hosts

Set the core default for every gem whose block returns `nil`:

```ruby
RecordingStudio.configure do |config|
  config.layout = "application"
  config.app_name = "My App"
end
```

A callable is invoked as `call(controller:)`.

The dummy app loads Flatpack the way `bin/rails generate flat_pack:install`
and the Flatpack demo do. The layout links `flat_pack/variables`,
`flat_pack/application`, and `flat_pack/rich_text`, then the host Tailwind
sheet. The Tailwind entry uses `source(none)` and `@source` paths for the
installed gem's components and helpers, plus the dummy and engine views.
Do not fork `--color-fp-*`, and do not copy `--font-*` or `--radius-*`
into the host file. Those tokens live on unlayered `:root` in
`flat_pack/variables`, which wins over Tailwind's `@layer theme`. The
viewport meta includes `viewport-fit=cover`. `app/javascript/application.js`
calls `initLocalTimes` on `DOMContentLoaded` and `turbo:load`. The dummy
importmap does not pin `flat_pack/heroicons`, and it does not register
`flat-pack--icon`. Icons render on the server.

## Host layout contract

Gem views set `content_for` slots and call Flatpack page-nav helpers. They
do not draw the shell. A host layout that replaces the default has to
provide the same surroundings.

| Slot | How views set it | What the layout does |
| --- | --- | --- |
| `:title` | `content_for :title` | `FlatPack::PageTitle`. Also `<title>` and `og:title` when the override slots below are blank. |
| `:document_title` | `content_for :document_title` | Document `<title>` when present. The visible heading stays `:title`. |
| `:og_title` | `content_for :og_title` | `og:title` when present. Otherwise the document title. |
| `:subtitle` | `content_for :subtitle` | Page title subtitle |
| `:head` | `default_layout_head` or `content_for :head` | Rendered in `<head>` |
| `:seo_description` | `recording_studio_seo_description` | `<meta name="description">`. Also `og:description` when `:og_description` is blank. |
| `:og_description` | `content_for :og_description` | `og:description` when present. Otherwise `:seo_description`. |
| `:og_type` | `content_for :og_type` | `og:type` when present. Otherwise `"website"`. |
| `:og_url` | `content_for :og_url` | `og:url` when present. Otherwise `request.original_url`. |
| `:background_image` | `recording_studio_background_image` or `content_for :background_image` | Decorative image in `layout.background`. No argument, `true`, `:default`, `"true"`, or `"default"` uses the shared image. A path uses that image. `false`, `nil`, `""`, and `"false"` skip it. |
| `:page_width` | `recording_studio_page_width` or `content_for :page_width, width` | `FlatPack::PageLayout` `width:` (`:narrow`, `:default`, `:wide`, `:full`) |
| `:flash_style` | `recording_studio_flash_style` or `content_for :flash_style, "inline"` | `"toast"` or `"inline"`. The page slot wins over `configuration.layout_flash_style`. Any other value uses that config, which defaults to `:toast`. |
| `:page_transition` | `content_for :page_transition, "clear"` | `"none"` or `"clear"`. The page slot wins over `configuration.layout_page_transition`. Any other value uses that config, which defaults to `:none`. `:clear` connects `flat-pack--page-transition`. `:none` adds nothing. |
| `:page_transition_loader` | `recording_studio_page_transition_loader` or `content_for :page_transition_loader` | Custom loader markup. Used only when the resolved transition is `:clear`. The slot wins over `recording_studio/_default_layout_page_transition_loader`. A blank slot and no partial uses `configuration.layout_page_transition_loader`, which defaults to `false`. |
| `:page_nav_left` | `recording_studio_page_nav_left` or `content_for :page_nav_left` | Before the back row in `nav.left` |
| `:page_nav_left_after` | `recording_studio_page_nav_left_after` or `content_for :page_nav_left_after` | After the back row in `nav.left` |
| `:page_nav_right` | `recording_studio_page_nav_right` or `content_for :page_nav_right` | Before the button group in `nav.right` |
| `:body_end` | `content_for :body_end` | After the page layout, inside `<body>`, following `default_layout_body_end` when that partial exists |

Back, close, and registered actions are not `content_for` slots:

- `flat_pack_page_nav(...)` in the view. `flat_pack_page_nav_tag` in the layout.
- `register_page_nav "Label", path, role: :primary|:secondary|:destructive`.
  The layout calls `page_nav_button_group` once.

The view renders before the layout, so registrations and `content_for` are
already stored when the layout reads them.

Also required:

- Stylesheets `flat_pack/variables`, `flat_pack/application`, and
  `flat_pack/rich_text`, plus the importmap.
- `flash` rendered with `FlatPack::Flash::Component`. `:toast` uses a toast
  region. `:inline` uses in-page notices and alerts.

`FlatPack::SidebarLayout` is the application shell when a host wants a
sidebar. This default layout is the page shell without one.

## Host hooks

Two optional partials let a host set slots and append markup without
replacing `layouts/recording_studio/default_layout`. When neither partial
is on the view path, and the page does not set `:body_end`, the HTML matches
a layout that has no hooks.

Order:

1. The page template renders. Its `content_for` is stored.
2. `app/views/recording_studio/_default_layout_before.html.erb` renders when
   that partial is found. The layout discards the partial's own output, so
   it cannot print above `<!DOCTYPE html>`. `content_for` in the partial is
   kept.
3. The layout reads `:title`, `:document_title`, `:og_title`,
   `:og_description`, `:og_type`, `:og_url`, `:subtitle`,
   `:background_image`, `:page_width`, `:flash_style`, and
   `:page_transition` with `recording_studio_layout_content`.
   It also reads `:seo_description`, `:page_nav_left`,
   `:page_nav_left_after`, `:page_nav_right`, and
   `:page_transition_loader`. When that last slot is blank, it renders
   `recording_studio/_default_layout_page_transition_loader` if that
   partial is on the view path.
4. The page body is placed in the shell.
5. `app/views/recording_studio/_default_layout_body_end.html.erb` renders
   when that partial is found.
6. `yield :body_end` renders what the page or a gem stored with
   `content_for :body_end`.

The before partial runs after the page, so a later `content_for` appends.
`:page_nav_left`, `:page_nav_left_after`, and `:page_nav_right` compose that
way: the page HTML, then the partial's HTML. The layout then places the
combined `:page_nav_right` before the button group.

`:title`, `:document_title`, `:og_title`, `:og_description`, `:og_type`,
`:og_url`, `:subtitle`, `:background_image`, `:page_width`, `:flash_style`,
and `:page_transition` hold one value. Set one from the before partial only
when the page left it blank. `content_for :title, "Host", flush: true`
replaces the page value.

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

```erb
<% content_for :body_end do %>
  <%= render FlatPack::Alert::Component.new(description: "Saved.", style: :info) %>
<% end %>
```

A gem may ship either partial. The first match on the view path wins, the
same rule as `_default_layout_head`. There is no registry. A host that also
ships the partial owns that spot.

A host that copied `app/views/layouts/recording_studio/default_layout.html.erb`
to set slots before they are read, or to append markup after the page, can
move those pieces into these two partials and delete the copy. The public
layout stays `recording_studio/default_layout`.

The dummy app shows both hooks at `/layout_demo_hooks`.

![Shared shell with a backdrop, a Notes link, and two lines after the page](default-layout-hooks.png)

## Helper API

Recording Studio still provides:

- `default_layout_head { ... }`
- `recording_studio_page_nav_left { ... }`
- `recording_studio_page_nav_left_after { ... }`
- `recording_studio_page_nav_right { ... }`
- `recording_studio_seo_description(text)`
- `recording_studio_default_background_image`
- `recording_studio_background_image(url = :default)`
- `recording_studio_page_width(width)`
- `recording_studio_flash_style(style)`
- `recording_studio_layout_content(slot)` — `content_for(slot)` stripped, still HTML-safe, or `nil` when blank. The layout uses it for `:title`, `:document_title`, `:og_title`, `:og_description`, `:og_type`, `:og_url`, `:subtitle`, `:background_image`, `:page_width`, `:flash_style`, and `:page_transition`.

Flatpack provides the page nav:

- `flat_pack_page_nav(round: true, style: :default, back_href:, back_tooltip:, anchor_href:, anchor_tooltip:)`
- `register_page_nav "Label", path, role:, icon:, overflow:`
- `page_nav_button_group(styles:, variant:, collapse:)` — the layout calls this

`recording_studio_page_nav` is removed. Use `flat_pack_page_nav` for back
and close. `recording_studio_page_nav_left` is the slot before that row.
`recording_studio_page_nav_left_after` is the slot after it.
`recording_studio_page_nav_right` is the custom right-side slot.

## Defaults

| Piece | Default |
| --- | --- |
| Document title | `recording_studio_layout_content(:document_title)` → `recording_studio_layout_content(:title)` → `RecordingStudio.configuration.app_name` → `"CHANGE_APP_NAME_IN_DEFAULT_LAYOUT"` |
| Visible title | `FlatPack::PageTitle` with `class: "fp-on-backdrop"` when `:title` is present. `:subtitle` is optional. `:document_title` does not change this heading. Over a backdrop the heading and subtitle use the backdrop content colours. |
| Language | `lang` from `I18n.locale` in BCP 47 form. `pt_BR` renders `pt-BR`. |
| Direction | `dir` from `recording_studio.direction`. Allowed values are `ltr`, `rtl`, and `auto`. A missing key or any other value is `ltr`. English ships `ltr`. |
| Theme | `data-theme="rounded"` |
| Description | Omitted when blank |
| Background | Omitted when `:background_image` is blank or `"false"`. `"true"` and `"default"` use `configuration.default_background_image`. Any other value is one decorative image in `layout.background` (`decoding="async"`, `fetchpriority="low"`, no `loading`). |
| Page width | `:default` when `:page_width` is blank. Otherwise `:narrow`, `:default`, `:wide`, or `:full`. |
| Flash | Toasts when `:flash_style` is blank or `"toast"`, and when `configuration.layout_flash_style` is `:toast`. Inline alerts when the slot or the config is `inline`. An unknown slot value uses the config. An empty flash renders nothing. |
| Page transition | Off when `:page_transition` is blank or `"none"`, and when `configuration.layout_page_transition` is `:none`. `flat-pack--page-transition` when the slot or the config is `clear`. An unknown slot value uses the config. |
| Page transition loader | Off when the resolved transition is `:none`, even if the loader config or custom markup is set. When the transition is `:clear`, custom markup from `:page_transition_loader` or the optional partial replaces the spinner. Otherwise `configuration.layout_page_transition_loader` chooses Flatpack's default spinner (`true`) or no loader (`false`, the default). |
| `og:title` | `:og_title` when present, otherwise the same as `<title>` |
| `og:site_name` | `RecordingStudio.configuration.app_name` → document title |
| Back and close | Whatever `flat_pack_page_nav` stored. No call and no `return_to` means no row. Flatpack's own labels apply unless the view passes a tooltip. `:page_nav_left` renders before that row when the slot is set. `:page_nav_left_after` renders after it when that slot is set. |
| Page actions | One button group when the default bucket has entries. `overflow: true` parks that entry in the group's More menu. The phone menu lists every entry once. `:page_nav_right` renders before the group when that slot is set. |

## Example

```erb
<% content_for :title, "Field notes" %>
<% content_for :subtitle, "Packing list for the next shoot." %>
<% flat_pack_page_nav(round: true, style: :default, anchor_href: root_path, anchor_tooltip: "Home") %>
<% register_page_nav "New page", new_page_path, role: :primary, icon: :plus %>
<% register_page_nav "Share", share_page_path, role: :secondary %>
<% register_page_nav "Delete", page_path, role: :destructive, icon: :trash, overflow: true %>
<% recording_studio_page_nav_left do %>
  <%= render FlatPack::Button::Component.new(
    text: "Studio",
    style: :ghost,
    size: :sm,
    href: root_path
  ) %>
<% end %>
<% recording_studio_page_nav_left_after do %>
  <%= render FlatPack::Button::Component.new(
    text: "Open notes",
    style: :ghost,
    size: :sm,
    href: notes_path
  ) %>
<% end %>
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

Back link and close together:

```erb
<% content_for :title, "New workspace" %>
<% flat_pack_page_nav(round: true, style: :default,
  back_href: workspaces_path,
  back_tooltip: "Workspaces",
  anchor_href: root_path,
  anchor_tooltip: "Home"
) %>
```

A screen with no `register_page_nav`, no `:page_nav_left`, no
`:page_nav_left_after`, and no `:page_nav_right` shows the back row only.
The layout does not render an empty button group. A screen with only
`:page_nav_left`, only `:page_nav_left_after`, or only `:page_nav_right`
still draws the top nav.

## Background

The shared image is `RecordingStudio.configuration.default_background_image`.
It starts as `RecordingStudio::DEFAULT_BACKGROUND_IMAGE`
(`"recording_studio/default_background.svg"`). Opt in on a page:

```erb
<% recording_studio_background_image %>
```

`true` and `:default` opt in the same way. A path replaces the shared image
for that page only:

```erb
<% recording_studio_background_image("/photos/cover.png") %>
```

`content_for :background_image, "default"` opts in without the helper.
`content_for :background_image, "/photos/cover.png"` sets a custom path.
`"false"`, `nil`, `false`, and `""` leave the slot empty.
The layout renders one decorative `image_tag` inside `layout.background`.
The tag sets `alt=""`, `decoding="async"`, and `fetchpriority="low"`.
It does not set `loading`.
The image stays on screen.
`FlatPack::PageLayout` pins `[data-flat-pack-layout-background] > .fp-backdrop` to the viewport with `position: fixed` and `inset: 0`.
The image uses `object-fit: cover`.
`decoding="async"` decodes the image off the main thread.
`fetchpriority="low"` fetches the backdrop after text and controls.
Flatpack blurs the image and lays a tint over it.
`FlatPack::PageTitle` carries `fp-on-backdrop`, so the heading and subtitle switch to `--backdrop-content-color` and `--backdrop-muted-content-color` over that wash. `TopNav` does not carry the class.
A blank slot skips the backdrop.

## Page width

```erb
<% recording_studio_page_width(:wide) %>
```

`content_for :page_width, :wide` sets the same slot. `:narrow` and `:full`
work the same way. A blank value stays `:default`. Flatpack rejects any
other name.

## Flash

The layout calls `FlatPack::Flash::Component` with the controller `flash`.
`:toast` passes `as: :toast`. `:inline` passes `as: :alert`.

Toasts render in `.fp-toast-region`, fixed at the top right, under the top
nav. Flatpack's toast timeout is 5000 ms, so each toast dismisses after 5
seconds. A Turbo visit that includes the region connects the same toast
controller. There is no separate flash controller.

Inline mode keeps the message on the page, above the title. A notice is a
success Notice. The box matches a success alert, and the role is `status`.
An alert is a danger alert. Use inline on sign-in and other auth pages so
the message stays with the form.

```erb
<% content_for :flash_style, "inline" %>
```

```erb
<% recording_studio_flash_style(:inline) %>
```

`"toast"` forces toasts on that page. A blank slot uses
`RecordingStudio.configuration.layout_flash_style`, which starts as `:toast`.
Any other slot value uses that config too.

```ruby
RecordingStudio.configure do |config|
  config.layout_flash_style = :inline
end
```

`:toast` and `:inline` are the only config values. A string of either name
is accepted. Anything else raises `ArgumentError`. `merge!` accepts
`layout_flash_style` from `config/recording_studio.yml`.

The title and the page body render once. They do not move when the flash
is empty. Inline messages sit in a `Grid` `gap: :lg` with the title and the
page. Toast messages do not, because the region is fixed.

## Page transition

`FlatPack::PageLayout` takes `page_transition:`. The layout passes `:none`
or `:clear`. `:none` adds nothing. `:clear` connects
`flat-pack--page-transition`, so a Turbo visit hides the column while the
next page loads. The top bar stays.

```erb
<% content_for :page_transition, "clear" %>
```

`"none"` turns it off on that page. A blank slot uses
`RecordingStudio.configuration.layout_page_transition`, which starts as
`:none`. Any other slot value uses that config too.

```ruby
RecordingStudio.configure do |config|
  config.layout_page_transition = :clear
end
```

`:none` and `:clear` are the only config values. A string of either name
is accepted. Anything else raises `ArgumentError`. `merge!` accepts
`layout_page_transition` from `config/recording_studio.yml`.

## Page transition loader

`FlatPack::PageLayout` takes `page_transition_loader:` and a
`layout.page_transition_loader` slot. The loader is valid only when
`page_transition` is `:clear`. Flatpack raises `ArgumentError` if the
flag is `true` or the slot is filled while the transition is `:none`.

The layout therefore fills the loader only when the resolved transition
is `:clear`:

- Custom markup from `content_for :page_transition_loader` or
  `recording_studio_page_transition_loader` fills
  `layout.page_transition_loader`. The layout passes
  `page_transition_loader: false` because the slot is enough.
- When that slot is blank, `recording_studio/_default_layout_page_transition_loader`
  fills it if that partial is on the view path. The page slot wins.
- When both are blank, the layout passes
  `page_transition_loader:` from
  `RecordingStudio.configuration.layout_page_transition_loader`, which
  starts as `false`. `true` renders Flatpack's default spinner.

```erb
<% recording_studio_page_transition_loader do %>
  <p>Still working</p>
<% end %>
```

```ruby
RecordingStudio.configure do |config|
  config.layout_page_transition = :clear
  config.layout_page_transition_loader = true
end
```

`true` and `false` are the only config values. Anything else raises
`ArgumentError`. `merge!` accepts `layout_page_transition_loader` from
`config/recording_studio.yml`.

When the resolved transition is `:none`, the layout passes
`page_transition_loader: false` and does not fill the slot. A page that
sets `content_for :page_transition, "none"` stays safe even if the host
turned the loader on or set custom markup.

## SEO

| Tag | Source |
| --- | --- |
| `<title>` | `recording_studio_layout_content(:document_title)` → heading → app name |
| `og:title` | `recording_studio_layout_content(:og_title)` → document title |
| `og:type` | `recording_studio_layout_content(:og_type)` → `"website"` |
| `og:url` | `recording_studio_layout_content(:og_url)` → `request.original_url` |
| `og:description` | `recording_studio_layout_content(:og_description)` → `content_for(:seo_description)` when present |
| `og:site_name` | `RecordingStudio.configuration.app_name` → document title |
| `<meta name="description">` | `content_for(:seo_description)` when present |

The layout reads the new slots with `recording_studio_layout_content`, so a value from `content_for` stays HTML-safe and is not escaped twice. Each tag renders once. A page that sets none of `:document_title`, `:og_title`, `:og_description`, `:og_type`, and `:og_url` keeps the previous output.

```erb
<% content_for :title, "Field notes" %>
<% content_for :document_title, "Field notes · Studio" %>
<% recording_studio_seo_description("Workspaces overview for your team") %>
<% content_for :og_title, "Packing list for the next shoot" %>
<% content_for :og_description, "A short share description" %>
<% content_for :og_type, "article" %>
<% content_for :og_url, "https://example.test/notes" %>
```

A gem can ship `app/views/recording_studio/_default_layout_head.html.erb`.
The layout renders it before `yield :head` when the partial is found.

## Interface text

Back and close copy come from Flatpack unless the view passes `back_tooltip`
or `anchor_tooltip`. The layout does not read
`recording_studio.core.navigation`.

The developer placeholder `CHANGE_APP_NAME_IN_DEFAULT_LAYOUT` is not
translated. It is the document title only. It is not a visible page heading.

## Testing

```ruby
get workspace_path(workspace)

assert_select "header nav[aria-label='Page navigation']", count: 1
assert_select "header .fp-button-group-menu__row a", text: "New Page", count: 1
assert_select "header .fp-button-group-menu[data-controller='flat-pack--button-group-menu']", count: 1
```

When `:page_nav_left` is set with the back row, that HTML is the earlier
sibling in `.fp-top-nav__left`. `:page_nav_left_after` is the later sibling.
The order is the left slot, the back row, then the after slot.

```ruby
left = css_select("header .fp-top-nav__left").first.to_html
assert_operator left.index("Studio"), :<, left.index("Page navigation")
assert_operator left.index("Page navigation"), :<, left.index("Open notes")
```

When both left slots are absent, the left section's only child is the back row.

```ruby
assert_select "header .fp-top-nav__left > nav[aria-label='Page navigation']", count: 1
assert_select "header .fp-top-nav__left > *", count: 1
```

`data-recording-studio-default-layout="true"` on `<body>` confirms the
layout is active. `collapse: :menu` keeps each action in the wide row and
again in the phone panel. Assert each place once, and assert the group is
not repeated in `<main>`.
