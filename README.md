# RecordingStudio

RecordingStudio is a Rails engine foundation that implements Basecamp-style **Recordings**, **Recordables**, and **Events**
using `delegated_type`. It provides an append-only event timeline with polymorphic actors, a root recording API, and a
stable mixin surface for capabilities like comments, attachments, and reactions.

**Requirements:** Ruby 3.3+ and Rails 8.1.4.1+.

## Contents

- [Why RecordingStudio](#why-recordingstudio)
- [Naming Convention for Extensions](#naming-convention-for-extensions)
- [Recordable Table Names](#recordable-table-names)
- [Recordable Table Shape](#recordable-table-shape)
- [Installation](#installation)
- [Quick Start: Root Recording Setup](#quick-start-root-recording-setup)
- [Identity vs State vs History](#identity-vs-state-vs-history)
- [Data Model](#data-model)
- [Recording Hierarchy](#recording-hierarchy)
- [Delegated Type Registration](#delegated-type-registration)
- [Labeling Recordables](#labeling-recordables)
- [Addon Author API Surface](#addon-author-api-surface)
- [Registering shipped English for addon engines](#registering-shipped-english-for-addon-engines)
- [Full API Reference for AI Agents](#full-api-reference-for-ai-agents)
- [Configuration](#configuration)
- [Denial codes](#denial-codes)
- [Responding to a deny](#responding-to-a-deny)
- [Upgrade Guide](#upgrade-guide)
- [Root Recording API](#root-recording-api)
- [Root Selection and Authorization](#root-selection-and-authorization)
- [Actors](#actors)
- [Query API](#query-api)
- [Generators](#generators)
- [Instrumentation](#instrumentation)
- [Dummy Sandbox](#dummy-sandbox)
- [Cloud Agent boot](#cloud-agent-boot)
- [Shared Default Layout](#shared-default-layout)
- [Testing Guidance](#testing-guidance)
- [Release Process](#release-process)
- [Extension Philosophy](#extension-philosophy)
- [Glossary](#glossary)
- [Limitations](#limitations)
- [Plugins / Addon Gems](#plugins--addon-gems)
- [Maintainer Docs](#maintainer-docs)

## Why RecordingStudio

RecordingStudio separates identity, state, and history so you can build durable collaboration features without mutating
history or coupling mixins to specific recordable models. It supports immutable snapshots, a stable capability surface,
and a consistent event timeline with polymorphic actors.

## Naming Convention for Extensions

Gems built on top of RecordingStudio should use the prefix **recording-studio-** followed by the feature name.

Examples:
- `recording-studio-pages`
- `recording-studio-comments`
- `recording-studio-attachments`

## Recordable Table Names

Recordable models should use namespaced table names to avoid collisions with your app or other engines.
Prefix tables with `recording_studio_` so recordables are clearly scoped.

Examples:
- `RecordingStudio::Comment` -> `recording_studio_comments`
- `RecordingStudio::Page` -> `recording_studio_pages`

## Recordable Table Shape

Recordable tables should stay lean. Following the Basecamp approach, recordables are immutable snapshots, so there is
no need for `updated_at`. Keep only the columns required to represent the snapshot state, and put activity or metadata
on `Event` instead of expanding the recordable schema.

## Installation

Add the gem to your Gemfile:

```ruby
gem "recording_studio"
```

Install and set up:

```bash
bundle install
rails g recording_studio:install
rails g recording_studio:migrations
rails db:migrate
```

The install generator creates an initializer and mounts the engine routes.

## Quick Start: Root Recording Setup

If you want a fast path for host gems/apps to start using RecordingStudio, use this minimal flow.

1. Define a top-level recordable (for example `Workspace`) and declare that it can be a root:

```ruby
class Workspace < ApplicationRecord
  recording_studio_recordable label: "Workspace", root: true
end
```

2. Define child recordables with their allowed parents:

```ruby
class Page < ApplicationRecord
  recording_studio_recordable label: "Page", root: false, allowed_parent_types: ["Workspace", "Page"]
end
```

3. Ensure your app sets `Current.actor` (so APIs can infer actor automatically):

```ruby
class ApplicationController < ActionController::Base
  before_action :current_actor

  private

  def current_actor
    Current.actor = current_user
  end
end
```

4. Create the root recording for that top-level recordable:

```ruby
workspace = Workspace.find_or_create_by!(name: "Studio Workspace")

root_recording = RecordingStudio.create_root_recording!(workspace, actor: Current.actor)
```

5. Create your first recording under that root:

```ruby
recording = root_recording.record(Page) do |page|
  page.title = "Getting started"
end
```

At this point, you can use `root_recording.revise(...)`, `root_recording.log_event(...)`, and
`recording.log_event!(...)` for history-aware workflows.

## Identity vs State vs History

| Layer | Model | Responsibility |
| --- | --- | --- |
| Identity | `Recording` | Stable handle for mixins and lifecycle operations |
| State | Recordable | Immutable, versioned snapshot of state |
| History | `Event` | Append-only timeline of activity |

Recordables are immutable snapshots. Recordings repoint to newer recordables. Events are append-only.
Event timelines rely on `occurred_at` and `created_at`; `updated_at` is not required for event behavior.

## Data Model

- `Recording` holds identity and points at the current recordable snapshot.
- Recordings can form hierarchies via `parent_recording_id` (nullable).
- Recordables are immutable snapshots (versioned state).
- `Event` is the append-only timeline tied to a `Recording`.
- Root recordings (often wrapping a top-level recordable like `Workspace`) own descendant recordings and provide the primary API.
- Shared roots (`shared: true`) are still that API boundary, but they mark a domain forest rather than an owned bucket.

## Recording Hierarchy

Recordings can be arranged in a tree via `parent_recording_id`. Roots have `parent_recording_id = nil` and children
point at their parent recording. Use `recording.child_recordings` to traverse children.

For richer traversal, `RecordingStudio::Recording` also exposes:

```ruby
recording.parent_recording
recording.child_recordings
recording.root_recording_or_self
recording.root?
recording.shared_root?
recording.shared_root_tree?
recording.parentless?
recording.orphan?
recording.leaf?
recording.depth
recording.level
recording.ancestors
recording.self_and_ancestors
recording.descendants
recording.self_and_descendants
```

`parentless?` checks for a blank `parent_recording_id`. `orphan?` is true when a recording is parentless but is not a
valid declared root. `shared_root?` is true when this recording is a root whose type declared `shared: true`.
`shared_root_tree?` is true for any recording whose tree root is shared. `ancestors` is ordered from the root recording
down to the direct parent. `descendants` returns the
full nested subtree in parent-before-child order. These traversal helpers return `RecordingStudio::Recording` objects,
so callers can read `id`, `recordable_type`, `recordable_id`, `recordable_type_name`, or `name` from each returned node.

Example hierarchy:

- Workspace
  - Page (recording)
    - Comment (recording)
    - Comment (recording)
    - Comment (recording)

## Delegated Type Registration

RecordingStudio uses `delegated_type` but cannot know your recordable classes ahead of time. Register types at runtime:

```ruby
RecordingStudio.configure do |config|
  config.recordable_types = ["Workspace", "Page"]
end

RecordingStudio.register_recordable_type("Workspace")
RecordingStudio.register_recordable_type("Page")

class Workspace < ApplicationRecord
  recording_studio_recordable label: "Workspace", root: true
end

class Page < ApplicationRecord
  recording_studio_recordable label: "Page", root: false, allowed_parent_types: ["Workspace", "Page"]
end
```

Each entry is an ActiveRecord model class name (as a String). RecordingStudio constantizes these names and registers them
with `delegated_type`, so the class must be loadable in your app.

The engine applies `delegated_type` on boot and reload via a Railtie, and registration is idempotent. By default,
configured ActiveRecord types must also declare their RecordingStudio hierarchy rules with
`recording_studio_recordable`.

`recording_studio_recordable` declares the hierarchy rules and display labels for a recordable type. `label:` is
required, `plural_label:` is optional and defaults to the pluralized label, and `root:` must be `true` or `false`.
Non-root recordables must provide `allowed_parent_types:`. Root recordables may also provide `allowed_parent_types: []`
to make it explicit that they are roots only and cannot be nested under another recording.

Root recordables can be top-level recordings. Non-root recordables must list allowed parents; an empty list is valid but
means the type cannot currently be recorded under any parent. `RecordingStudio.root_recording_for(recordable)` only
accepts recordables that declare `root: true` and returns the existing root or `nil`. `RecordingStudio.create_root_recording!`
creates that root. Child creation checks `allowed_parent_types` before saving.

From 7.5.0 `root_recording_id` is DB-enforced: every child's root equals its parent's root; parentless rows are their own root. Readers may trust it.

A recording is a root only when its type declares `root: true` and it is created with `create_root_recording!`. A missing parent does not make a root. The insert for a parentless row still sets `root_recording_id` to that row's `id`, which is what the check requires. Host apps must run the 7.5.0 migration. Fresh installs get the same constraints from `db/install_migrate`.

A root type may also declare `shared: true`. Shared roots are still roots and still provide the write/query boundary,
but they mark a domain forest that nobody owns through the root node itself. Domain children declare the shared root in
`allowed_parent_types:`. Capability-owned children (for example Access grants) cannot attach directly under a shared
root; enable those capabilities on the objects below it instead.

```ruby
class Workspace < ApplicationRecord
  recording_studio_recordable label: "Workspace", root: true
end

class MessagesRoot < ApplicationRecord
  recording_studio_recordable label: "Messages", root: true, shared: true
end

class Page < ApplicationRecord
  recording_studio_recordable label: "Page", root: false, allowed_parent_types: ["Workspace", "Page"]
end

class MessageGroup < ApplicationRecord
  recording_studio_recordable label: "Message group",
                              root: false,
                              allowed_parent_types: ["MessagesRoot"]
end
```

Useful declaration helpers:

```ruby
RecordingStudio.recordable_declaration_for("Page")
RecordingStudio.recordable_declaration_defined?("Page")
RecordingStudio.recordable_declarations
RecordingStudio.validate_recordable_declarations!
RecordingStudio.root_allowed?("Workspace")
RecordingStudio.root_recordable_type?("Workspace")
RecordingStudio.root_recordable_types
RecordingStudio.root_recordable_declarations
RecordingStudio.shared_root_type?("MessagesRoot")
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
RecordingStudio.assert_root_allowed!("Workspace")
RecordingStudio.assert_parent_allowed!(child_type: "Page", parent_recording: root_recording)
```

Missing declarations raise `RecordingStudio::MissingRecordableDeclaration` by default. Invalid declarations or
unregistered `allowed_parent_types` raise `RecordingStudio::InvalidRecordableDeclaration`.

Normal domain recordables should continue to declare their native structural hierarchy with `allowed_parent_types:`.
Addon-owned internal children can instead be attached through capability registration:

```ruby
RecordingStudio.register_capability(
  :accessible,
  source: "recording_studio_accessible",
  child_recordables: ["RecordingStudio::Access"]
)

class Page < ApplicationRecord
  include RecordingStudioAccessible::Accessible
end
```

The mixin should call `RecordingStudio.enable_capability(:accessible, on: name)`. Core then treats `Page` as an allowed
parent for `RecordingStudio::Access` without the addon knowing host-app parent types. Capability-derived parents are
unioned with declared parents for `allowed_parent_types_for`; use `declared_allowed_parent_types_for` to inspect only the
model declaration.

## Labeling Recordables

Recordable naming now lives in the engine, so callers can ask `RecordingStudio` or a `RecordingStudio::Recording`
for the current display `name` and `type_label` without re-implementing UI helper logic.

Host apps should put type labels in the declaration and can opt into custom instance names with `recordable_name`:

```ruby
class Workspace < ApplicationRecord
  recording_studio_recordable label: "Workspace", plural_label: "Workspaces", root: true

  def recordable_name
    name
  end
end
```

Preferred caller-facing helpers are:

```ruby
RecordingStudio.recordable_name(recordable)
RecordingStudio.recordable_type_label(recordable_or_type)
RecordingStudio.recordable_type_plural_label(recordable_or_type)

recording.name
recording.type_label
```

Resolution order for `RecordingStudio.recordable_name(recordable)` and `recording.name` is:

1. Registered `RecordingStudio::Labels` `name` formatter
2. `recordable.recordable_name`
3. `recordable.recording_studio_label` (deprecated compatibility alias)
4. Engine fallbacks: `title`, `name`, built-in comment formatting, then class-and-id
5. The type label fallback

`RecordingStudio::Labels.label_for(recordable)` and `recording.label` remain as compatibility aliases for
`recordable_name` and `name`.

`RecordingStudio.recordable_type_label(...)`, `RecordingStudio::Labels.type_label_for(...)`, and `recording.type_label`
use a registered `type_label` formatter first, then the declaration `label:`, then legacy model methods, the model's
human name, or a humanized class name. `RecordingStudio.recordable_type_plural_label(...)` uses the declaration
`plural_label:` when present and otherwise pluralizes the resolved type label.
`RecordingStudio::Labels.title_for(...)`, `RecordingStudio::Labels.summary_for(...)`, `recording.title`, and `recording.summary`
remain available for optional presentation metadata, but they are not the preferred identity surface.
Root recordings use the same APIs as any other recording because their names come from the root recordable.

## Addon Author API Surface

RecordingStudio core is now explicitly addon-first. Addons should prefer these public helpers instead of reimplementing
low-level type, root, duplication, or counter-cache logic.

### Public identity helpers

```ruby
RecordingStudio.recordable_type_name(recordable_or_type)
RecordingStudio.resolve_recordable_type(recordable_or_type)
RecordingStudio.recordable_identifier(recordable)
RecordingStudio.recordable_global_id(recordable)
RecordingStudio.recordable_name(recordable)
RecordingStudio.recordable_type_label(recordable_or_type)
RecordingStudio.recordable_type_plural_label(recordable_or_type)
```

`RecordingStudio::Recording` also exposes:

```ruby
recording.name
recording.type_label
```

### Public root/relationship helpers

```ruby
RecordingStudio.root_recording_for(recordable)
RecordingStudio.create_root_recording!(recordable, actor:)
RecordingStudio.root_recording_or_self(recording)
RecordingStudio.root_recording_id_for(recording)
RecordingStudio.root_recording?(recording)
RecordingStudio.root_allowed?(recordable_or_type)
RecordingStudio.root_recordable_type?(recordable_or_type)
RecordingStudio.root_recordable_types
RecordingStudio.root_recordable_declarations
RecordingStudio.shared_root_type?(recordable_or_type)
RecordingStudio.shared_root?(recording)
RecordingStudio.shared_root_tree?(recording)
RecordingStudio.shared_root_types
RecordingStudio.shared_root_declarations
RecordingStudio.declared_parent_types_for(recordable_or_type)
RecordingStudio.declared_allowed_parent_types_for(recordable_or_type)
RecordingStudio.capability_parent_types_for(recordable_or_type)
RecordingStudio.capability_allowed_parent_types_for(recordable_or_type)
RecordingStudio.recordable_parent_allowances_for(recordable_or_type)
RecordingStudio.allowed_parent_types_for(recordable_or_type)
RecordingStudio.child_recordable_types_for(recordable_or_type)
RecordingStudio.parent_capabilities_for(child_type: "Page", parent_recording: recording)
RecordingStudio.parent_allowed?(child_type: "Page", parent_recording: recording)
RecordingStudio.assert_root_allowed!(recordable_or_type)
RecordingStudio.assert_recording_belongs_to_root!(root_recording, recording)
RecordingStudio.assert_root_recording!(recording)
RecordingStudio.assert_parent_recording_belongs_to_root!(parent_recording, root_recording)
RecordingStudio.assert_parent_allowed!(child_type: "Page", parent_recording: recording)
```

`RecordingStudio::Recording#root_recording_or_self` is the instance-level compatibility helper for addons that
previously used `root_recording || self`.

`RecordingStudio::Recording` also exposes tree traversal helpers for addon and host-app code:

```ruby
recording.root?
recording.shared_root?
recording.shared_root_tree?
recording.parentless?
recording.orphan?
recording.leaf?
recording.depth
recording.level
recording.ancestors
recording.self_and_ancestors
recording.descendants
recording.self_and_descendants
```

`ancestors` returns `RecordingStudio::Recording` objects ordered from the root down to the direct parent.
`self_and_ancestors` appends the current recording object. `descendants` returns all nested child recording objects in
parent-before-child order, and `self_and_descendants` prepends the current recording.
`orphan?` identifies parentless recordings that are not valid declared roots.

### Public duplication/counter helpers

```ruby
RecordingStudio.duplicate_recordable(recordable)
RecordingStudio.update_polymorphic_counter("Page", page.id, :recordings_count, 1)
```

For trusted addon code, prefer explicit registration over monkey-patching:

```ruby
RecordingStudio.configure do |config|
  config.register_recordable_dup_strategy("Page") do |recordable|
    Page.new(title: recordable.title)
  end
end

RecordingStudio::Labels.register_formatter(
  "Page",
  name: ->(page) { page.title },
  type_label: ->(_page) { "Page" }
)
```

### Public vs internal boundaries

- **Public/stable for addons:** `RecordingStudio` helper methods above, `RecordingStudio::Labels`,
  `RecordingStudio::GateDecision`, `RecordingStudio::Denial`, `RecordingStudio.kept_sql`, `RecordingStudio::Recording.kept`,
  `RecordingStudio::Recording#kept?`, and `RecordingStudio::Recording` identity/presentation helpers.
- **Trusted extension points only:** `config.register_recordable_dup_strategy`, `RecordingStudio::Labels.register_formatter`,
  `recordable_scope`, the private `extend_recordings_query` hook, `RecordingStudio.register_gate`,
  `RecordingStudio.check_gate`, `RecordingStudio.register_recording_filter`, and `config.gate_overrides`.
  These should only be wired with code-defined callables, never user input.
- **Internal/private:** delegated type registrar internals, callback ordering, concern module layout, and direct mutation
  of counter caches outside the helper API.

## Registering shipped English for addon engines

Addon engines that ship `recording_studio.<gem>.*` keys in their own
`config/locales/en.yml` should register that file so
`RecordingStudio.t` can still resolve English after the key is gone from the
loaded `:en` backend.

Registration is **boot-time only**. Call
`RecordingStudio::Translation.register_shipped_english` from the addon engine
initializer (before RecordingStudio loads the merged table), not during a
request. Addons need RecordingStudio `>= 4.7`, or guard with
`respond_to?(:register_shipped_english)` when supporting older hosts:

```ruby
module RecordingStudio
  module Example
    class Engine < ::Rails::Engine
      isolate_namespace RecordingStudio::Example

      initializer "recording_studio_example.register_shipped_english",
                  before: "recording_studio.load_shipped_english" do
        next unless RecordingStudio::Translation.respond_to?(:register_shipped_english)

        RecordingStudio::Translation.register_shipped_english(
          root.join("config/locales/en.yml")
        )
      end
    end
  end
end
```

The final fallback table deep-merges RecordingStudio's own `en.yml` with every
registered file (de-duplicated by expanded path). Missing or malformed
registered files are skipped. Registrations persist across Rails code reload;
the table is rebuilt on `to_prepare`. Lookup order stays loaded `:en`, then
the caller's `default:`, then the shipped table — present keys are unchanged.

## Full API Reference for AI Agents

For the complete public method surface, including arguments, return values, and the reason each method exists, use
[docs/API_REFERENCE.md](docs/API_REFERENCE.md).

That reference is the best starting point for AI agents and addon authors because it is organized by API surface:

- top-level `RecordingStudio` helpers
- configuration, hooks, and gates
- `RecordingStudio::Recording` write/query/tree methods
- event scopes
- labels, capabilities, duplication, and counter-cache helpers

### AI Write-Path Checklist

When an AI agent needs to write through RecordingStudio, use this sequence before guessing:

1. Normalize the type and declaration with `RecordingStudio.recordable_type_name(...)` and
  `RecordingStudio.recordable_declaration_for(...)`.
2. If the write is for a top-level object, confirm `RecordingStudio.root_allowed?(type)`. Look up an existing root
  with `RecordingStudio.root_recording_for(persisted_recordable)` and handle `nil`. Create one with
  `RecordingStudio.create_root_recording!(persisted_recordable, actor:)`.
3. If the write is for a child, resolve the intended `parent_recording` first and verify
  `RecordingStudio.parent_allowed?(child_type:, parent_recording:)`.
4. If the child is capability-owned and its parents are derived from enablement, inspect
  `RecordingStudio.recordable_parent_allowances_for(...)` and
  `RecordingStudio.parent_capabilities_for(child_type:, parent_recording:)` to explain why the parent is valid.
5. Prefer the high-level entry points on `RecordingStudio::Recording` (`record`, `revise`, `log_event!`) and drop to
  `RecordingStudio.record!` only when you need the returned event object or lower-level control.
6. Writes fail closed. Set `config.authorize_write` and supply an actor (argument or `config.actor`).
  Missing authorizer raises `RecordingStudio::AuthorizationError`. Missing actor raises
  `RecordingStudio::ActorRequired`. Set `config.allow_unauthorized_writes = true` only to keep the old open writes.

## Configuration

```ruby
RecordingStudio.configure do |config|
  config.recordable_types = []
  config.require_recordable_declarations = true
  config.actor = -> { Current.actor }
  config.impersonator = -> { Current.impersonator }
  config.event_notifications_enabled = true
  config.idempotency_mode = :return_existing # or :raise (avoids duplicates when using idempotency keys; see below)
  config.authorize_write = ->(actor:, **) { actor.present? } # placeholder; replace with real policy
  config.allow_unauthorized_writes = false # set true only to keep the old open writes
  config.require_actor = false # redundant with the fail-closed default; still used when opting out
  config.max_metadata_bytes = 16_384
  config.allow_unsafe_recordable_queries = false
  config.recordable_dup_strategy = :dup
  config.register_recordable_dup_strategy("Page") { |recordable| Page.new(title: recordable.title) }
  config.gate_overrides = {}
  config.gate_deny_display = :auto
end
```

### Configuration Notes

- `recordable_types`: Array of delegated recordable class names. Use `register_recordable_type` for incremental runtime registration.
- `require_recordable_declarations`: Requires each configured ActiveRecord type to call
  `recording_studio_recordable`; set false only while migrating older apps, where missing declarations warn.
- `actor`: Callable used when callers omit `actor:` from write APIs.
- `impersonator`: Callable used when callers omit `impersonator:` from write APIs.
- `authorize_write`: Callable invoked inside `record!` and `record_events!`. Return truthy to allow the write. When unset, writes raise
  `RecordingStudio::AuthorizationError` unless `allow_unauthorized_writes` is true. The `actor.present?` example above
  is a placeholder. Replace it with a real policy.
- `allow_unauthorized_writes`: When false (default), writes need an authorizer and an actor. Set true only to restore
  the old fail-open behavior.
- `require_actor`: When true, writes without an actor raise `RecordingStudio::ActorRequired`. When
  `allow_unauthorized_writes` is false, a missing actor is refused even if this flag is false.
- `max_metadata_bytes`: Maximum JSON byte size for event metadata (default `16384`).
- `allow_unsafe_recordable_queries`: Allows Relation/Arel/proc recordable query escape hatches. Prefer per-call
  `allow_unsafe_recordable_query: true` when needed.
- `idempotency_mode`: Controls how duplicate `idempotency_key` values are handled. `:return_existing` returns the
  original event when the key matches, so retries are safe and do not create duplicates. `:raise` raises an error when
  the key matches, so callers must handle duplicates explicitly.
- `event_notifications_enabled`: Emits `recordings.event_created` ActiveSupport notifications when true.
- `recordable_dup_strategy`: `:dup` clones attributes on revision; you can supply a callable for custom duplication.
- `register_recordable_dup_strategy`: lets trusted addon code override duplication for one recordable type without
  changing the global fallback.
- `hooks`: Global hook registry exposed as `RecordingStudio.configuration.hooks`. Write path hooks include
  `before_record` and `after_record`. Hooks run for side effects and swallow errors unless `raise_on_error` is set.
- `gate_overrides`: Host map of per-check `priority` and `enabled` flags for `RecordingStudio.check_gate`.
  Default `{}`. `nil` clears the map. Unknown check names are ignored and logged. `RecordingStudio::Gates.reset!`
  clears this map and the registered checks. Name a gate `<gem>.<gate>`
  (`downloadable.stats`). Any other non-blank name warns once and still runs. Gates are a separate
  registry from hooks and from `authorize_write`. Core returns the decision and does not redirect.
  A controller calls `recording_studio_deny` when it wants the response. See
  [Responding to a deny](#responding-to-a-deny).
  A deny can carry `code` and `details`. See [Denial codes](#denial-codes).

## Denial codes

`code` and `details` tell a caller why a gate or a gem refused something. They are generic machine fields.
Core defines no codes. A consumer such as the API gem owns its registry and allowlist.
`recording_studio_deny` reads `details[:display]` when the value is `auto` or `page`. It also reads `title`, `subtitle`, `button`, and `partial` for the frame panel. Any other key stays opaque.
See [Responding to a deny](#responding-to-a-deny).

`GateDecision.deny` takes optional `code:` and `details:`. Both default to nil, so existing gates stay the same.
`GateDecision.allow` leaves both nil. `code` is a symbol. Pass a string and it is stored with `to_sym`.
Any other type raises `ArgumentError`. `details` is a hash or nil. Keys become symbols. Values must be
JSON-safe: String, Symbol, Integer, Float, `true`, `false`, `nil`, and nested arrays and hashes of those.
The hash is deep-frozen. A non-finite float or any other value raises `ArgumentError`.

`check_gate` copies `code` and `details` from the first denied `GateDecision` and still sets `gate` and `check`.
`false`, an unexpected return, and a raised error deny with both fields nil.

A gem that raises, instead of returning a decision, includes `RecordingStudio::Denial`:

```ruby
class ExportDenied < StandardError
  include RecordingStudio::Denial

  def initialize(message = "Export denied", code:, details: nil)
    super(message)
    denial(code: code, details: details)
  end
end
```

`denial` uses the same checks as `GateDecision.deny`. On the error, `details` defaults to a frozen empty hash.

Consumers must check `is_a?(RecordingStudio::Denial)` before reading `code`. Do not duck-type
`respond_to?(:code)`. `Stripe::StripeError` already defines `#code`.

## Responding to a deny

`check_gate` returns a decision. It does not redirect. A controller that should send the person on calls `recording_studio_deny`.

```ruby
decision = RecordingStudio.check_gate("embargo.manage", actor: current_user, root_recording: root)
return if decision.allowed?

recording_studio_deny(decision.redirect_to, decision: decision)
```

The helper is included on `ActionController::Base`. Calling it is the opt-in. Callers that still `redirect_to` the location stay on that behavior.

A request with no `Turbo-Frame` header, or with `Turbo-Frame: _top`, redirects to `location`. A blank `location` returns 403. `redirect_to` still applies Rails' other-host protection.

Inside a frame, the display comes from `decision.details[:display]` when that value is `:auto`, `:page`, `"auto"`, or `"page"`. Otherwise it is `RecordingStudio.configuration.gate_deny_display`, which defaults to `:auto`.

`:auto` returns 200 and a `<turbo-frame>` with the request's frame id. The status is 200 because a navigable Flatpack modal treats any other status as a failed load. A form submit inside the frame receives the same HTML.

The panel takes `title`, `subtitle`, and `button` from `details`. A missing, blank, or non-string field uses `recording_studio.gates.denied.title`, `subtitle`, and `button`. The shipped words are "You can't open this yet", "Your account doesn't include this.", and "See options". The text is escaped. `recording_studio/gates/_denied` is a Flatpack empty state and, when `location` is a same-origin path or URL, a primary button with `data-turbo-frame="_top"`.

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

`details: { partial: "billing/upgrade_prompt" }` renders that host partial with the same locals. The path has to be a plain partial name. A leading slash or a `.` keeps the shipped panel.

`:page` returns 200 and a document with `<meta name="turbo-visit-control" content="reload">`. Turbo loads the action URL again as a full page, with GET and no frame header, and that request redirects. A route that accepts only POST does not complete the redirect. An unsafe `location` stays in the frame as the panel, with no button.

A path is safe when it starts with `/` and not `//`. An absolute URL is safe when the scheme is `http` or `https`, the host matches the request host, and the port is omitted or matches the request port.

A host replaces every panel with `app/views/recording_studio/gates/_denied.html.erb`. The locals are `title`, `subtitle`, `button`, and `location`. `location` is nil when there is nothing safe to link.

The dummy app at `/gate_deny` shows a full page, a `:page` breakout, and three frame panels: gate words, the fallback, and a host partial.

## Upgrade Guide

For existing apps upgrading across major versions, see [docs/UPGRADING.md](docs/UPGRADING.md). For `4.0.0`, the short
version is: install the harden migration, replace implicit Recording ordering with `.recent`, opt in to unsafe query
escape hatches only where trusted, and ensure `revert` targets come from recording history.

## Root Recording API

Create a root `RecordingStudio::Recording` for your top-level recordable and call APIs on that root recording:

```ruby
class Workspace < ApplicationRecord
end
```

Preferred write helpers:

| Method | Takes | Returns | Use it when |
| --- | --- | --- | --- |
| `RecordingStudio.root_recording_for(workspace)` | persisted top-level recordable | root `RecordingStudio::Recording` or `nil` | You need the existing root boundary. This does not create one. |
| `RecordingStudio.create_root_recording!(workspace, actor:)` | persisted top-level recordable, optional actor, impersonator, and metadata | root `RecordingStudio::Recording` | You are creating the root, or returning the one that already exists. |
| `root_recording.record(Page, actor: ..., parent_recording: nil) { |page| ... }` | class or recordable instance, optional actor context, optional parent | `RecordingStudio::Recording` | You are creating a new recording and want a `created` event. |
| `root_recording.revise(recording, actor: ...) { |page| ... }` | existing recording plus changes | `RecordingStudio::Recording` | You are creating a new immutable snapshot and an `updated` event. |
| `root_recording.log_event(recording, action: ..., metadata: ...)` | target recording plus event fields | `RecordingStudio::Event` | You want history without changing the current snapshot. |
| `recording.log_event!(action: ..., metadata: ...)` | event fields | `RecordingStudio::Event` | Same as above when you already have the target recording. |
| `root_recording.revert(recording, to_recordable: previous_snapshot, actor: ...)` | recording and prior recordable snapshot | `RecordingStudio::Recording` | You need to move the recording back to a prior snapshot and log `reverted`. |
| `RecordingStudio.record!(...)` | low-level write parameters | `RecordingStudio::Event` | You need the canonical event-writing primitive directly. |
| `RecordingStudio.record_events!(entries)` | array of event entries for existing recordings | `Array<RecordingStudio::Event>` | You are appending many events and want one INSERT. |
| `RecordingStudio.lock_for_move!(recording, to_parent:, to_root:)` | recording being moved, target parent, target root | frozen Hash | You are about to change a recording's parent or root. |

### Moving a recording

A create locks the parent `FOR SHARE` and reads the root with no row lock, unless the
child is declared single under that parent's type. That create locks the parent
`FOR UPDATE` instead, still before the unlocked root read. An update locks that
recording `FOR UPDATE` and does not lock the root. `FOR SHARE` is the parent lock
for every other create because it conflicts with a move's `FOR UPDATE` on the same
row, so the parent's root cannot change before the insert, and a second create can
take `FOR SHARE` on that parent at the same time. Two single-child creates wait on
the parent's `FOR UPDATE`.

Moveable and any other code that changes `parent_recording_id` or `root_recording_id` calls
`lock_for_move!` inside the move transaction before those writes. The helper locks the
current root and `to_root` in id order, then the recording, `to_parent`, and the current
descendants in id order. Use the returned `descendant_ids` for `update_all`. Saving the
returned recording rewrites event roots for that subtree. `update_all` does not.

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

The database checks that write at commit. `fk_rs_recordings_on_parent_and_root` is `DEFERRABLE INITIALLY DEFERRED` and `MATCH SIMPLE`. A child with a parent must store the same `root_recording_id` as that parent. A parentless row must store its own `id`. Update `descendant_ids` and the moved recording in the same transaction. A move that changes the recording and forgets the descendants rolls back at commit. There is no trigger.

`RecordingStudio::MoveConflict` means the tree changed while the locks were taken. The
rescue has to sit outside the transaction so the row locks are released before the retry.
`RecordingStudio::SlotTaken` means the recording being moved is declared single under
the target parent's type and that parent already has one. Roll back. The occupant
stays where it is.

### One recording per parent

Declare this on the child when each direct parent should hold at most one recording
of that type:

```ruby
class Cover < ApplicationRecord
  recording_studio_recordable label: "Cover",
                              root: false,
                              allowed_parent_types: ["Workspace"],
                              one_per_parent: true
end
```

`one_per_parent: ["Workspace"]` is the same rule for those parent types only. The
child must be `root: false`. A list has to sit inside `allowed_parent_types` when
that option is set.

When another gem owns the child class, register the rule once at boot:

```ruby
RecordingStudio.declare_single_child(
  "RecordingStudioAttachable::Attachment",
  under: "RecordingStudioCompany::Company",
  key: "recording_studio_company.logo"
)
```

`under: true` means every parent. The same `key` replaces that rule. Call this from
an initializer, not `to_prepare`. `RecordingStudio.remove_single_child(key)` drops
one key. `RecordingStudio.single_child?(child_type, under: parent)` is the check.

`record!` raises `RecordingStudio::SlotTaken` when a second recording of that type
would land directly under the parent. The read includes every row. A trashed child
still holds the slot. `revise` of the existing recording is the replacement. It
swaps the recordable and keeps the recording.

`record_events!` does not create recordings and does not check the slot.

The database backstop is generated, not shipped as a core migration:

```bash
rails generate recording_studio:single_child_index
```

That writes a partial unique index on `(parent_recording_id, recordable_type)`
`WHERE recordable_type IN (...)`. The list is the configured types that are single
under every parent, written into the migration as SQL when you run the generator.
A type that is single only under named parent types is enforced in `record!` and
`lock_for_move!` and left out of the index, with a comment in the migration. Putting
that type in the index would make it unique under every parent. Run the generator
again after the declarations change, then migrate.

### Querying Recordings (Filters & Ordering)

`recordings_query` supports optional filters and ordering. For safety, **filters must be provided as a Hash, Relation, or Arel node**.
Raw SQL strings are ignored. Ordering is allowlisted to actual columns on the target model.

```ruby
# Filter by recordable attributes
root_recording.recordings_query(type: "Page", recordable_filters: { title: "Quarterly Plan" })

# Order by recordable attributes (sanitized to allowed columns)
root_recording.recordings_query(type: "Page", recordable_order: "title desc, created_at asc")

# Order recordings table columns (sanitized)
root_recording.recordings_query(order: "updated_at desc")
```

For advanced cases, pass a Relation/Arel node as `recordable_filters`.
`recordable_scope` should only be used with trusted, code-defined callables (never user-provided),
since it can inject arbitrary query logic.

If an addon extends `recordings_query`, prefer the private `extend_recordings_query(scope)` hook. The older
`apply_recordings_query_extensions(scope)` name is still honored as a compatibility fallback.

Common root-level lookup helpers build on top of the same root scope:

```ruby
# Find one recording wrapper for a persisted recordable.
root_recording.recording_for(page)

# Find many recording wrappers in the input order.
root_recording.recordings_for([page, folder])

# Return raw current recordable models instead of recording wrappers.
root_recording.recordables_of(Page, include_children: true)

# Read direct children for a parent recording under the same root.
root_recording.child_recordings_of(folder_recording, type: Page)
```

For root-scoped history queries, use the event and touched-recording helpers:

```ruby
root_recording.events_query(actions: %w[published reviewed], type: Page)
root_recording.recordings_with_events(actions: "published", actor: current_user)

page = root_recording.events_query
next_cursor = RecordingStudio::Event.cursor_for(page.last) if page.size == page.limit_value
root_recording.events_query(cursor: next_cursor)

snapshots = page_recording.recordables
page_recording.recordables(cursor: snapshots.next_cursor) if snapshots.next_cursor
page_recording.recordables(all: true)
```

### Record

Create a new recording (like `new`/`create`, but for recordings). This creates a new recordable snapshot and appends a `created` event.

```ruby
recording = root_recording.record(Page, actor: current_user) do |page|
  page.title = "Quarterly Plan"
  page.summary = "Initial snapshot"
end
```

To create a child recording under a parent:

```ruby
child = root_recording.record(Page, actor: current_user, parent_recording: recording)
```

### Revise

Create a new recording version (like `edit`/`update`, but for recordings). This creates a new recordable snapshot and appends an `updated` event.

```ruby
recording = root_recording.revise(recording, actor: current_user) do |page|
  page.title = "Updated title"
end
```

### Log Event Without Revising

Append an event without replacing the current recordable snapshot.

```ruby
event = recording.log_event!(
  action: "review_requested",
  actor: current_user,
  metadata: { reviewer_id: reviewer.id }
)
```

Use this for workflow transitions, comments, reactions, or audit-only actions where the current snapshot should stay the same.

### Revert

Point an existing recording back to a chosen recordable snapshot and append a `reverted` event.

```ruby
reverted = root_recording.revert(
  recording,
  to_recordable: old_snapshot,
  actor: current_user,
  metadata: { reason: "undo accidental change" }
)
```

`revert` returns the updated `RecordingStudio::Recording`, not the event.

### Idempotency Keys (Avoid duplicates)

Use `idempotency_key` to safely retry the *same* request without creating duplicates. Think of it as a dedupe key you
attach to an action. If the same key is seen again, RecordingStudio treats it as a retry of the original request instead
of a new event.

Simple example: if a client retries a “comment” request due to a timeout, you can pass a stable key so RecordingStudio
does not create a second comment event.

```ruby
recording.log_event!(
  action: "commented",
  actor: current_user,
  metadata: { body: "Nice work!" },
  idempotency_key: "comment-#{comment.id}"
)
```

Behavior is controlled by `idempotency_mode`:
- `:return_existing` returns the original event when the key is reused (default retry-safe behavior).
- `:raise` raises an error when the key is reused (forces explicit duplicate handling).

If you don’t pass a key, every call creates a new event.

## Root Selection and Authorization

RecordingStudio core no longer ships built-in access-control recordables, actor-based authorization services, or
device-session workspace persistence.

Core is responsible for recording state and history. Your host app or addon gem is responsible for:

- choosing the current root recording
- authorizing reads and writes
- handling workspace switching or per-device persistence

Minimal host app wiring:

```ruby
class ApplicationController < ActionController::Base
  before_action :current_actor

  private

  def current_actor
    Current.actor = current_user
  end
end

class PagesController < ApplicationController
  def create
    workspace = Workspace.find(params[:workspace_id])
    root_recording = RecordingStudio.create_root_recording!(workspace, actor: Current.actor)

    root_recording.record(Page, actor: Current.actor) do |page|
      page.title = params[:title]
    end
  end
end
```

## Mixin / Capability Pipeline

Mixins attach to `Recording`. Use `recording.log_event!` to append events without creating a new recordable:

```ruby
recording.log_event!(action: "commented", actor: current_user, metadata: { body: "Nice work!" })
```

Idempotency keys are supported through `idempotency_key` and respect `idempotency_mode`.

## Service Layer

All entry points delegate to:

```ruby
RecordingStudio.record!(
  action: "created",
  recordable: page,
  recording: recording,
  root_recording: root_recording,
  actor: current_user
)
```

## Capabilities (Mixins)

Mixins should attach to `Recording` and emit events instead of writing to `Event` directly. Example:

```ruby
module HasComments
  def comment!(body:, actor:)
    log_event!(action: "commented", actor: actor, metadata: { body: body })
  end
end

RecordingStudio::Recording.include(HasComments)
```

## Actors

Actors identify who performed an action. Events record a polymorphic actor (User, SystemActor, AI agent, etc.) so
your timeline can attribute activity to the right identity.

Actors referenced by events must be persisted records (the event stores `actor_type` + `actor_id`). That means
system actors live in the `system_actors` table and **must** have a row there to be referenced in events. You can
create them via seeds, migrations, or lazy creation on first use. A simple pattern for extensions is to keep a
configured name and `find_or_create_by!` the corresponding record when needed.

RecordingStudio expects your app to define `current_actor` and assign it to `Current.actor` in the application
controller. If you use Devise with a single actor, `current_actor` can just return `current_user`. If you support
multiple actor types, implement the selection logic inside `current_actor`.

Example in `ApplicationController`:

```ruby
class ApplicationController < ActionController::Base
  before_action :current_actor

  private

  def current_actor
    Current.actor = current_user
  end
end
```

With this setup, you can omit `actor:` when calling RecordingStudio APIs, and the configured `actor` will
use `Current.actor`.

### System Actors

System actors represent automated or non-human agents (background jobs, integrations, scheduled tasks). They are
stored as real records so events can attribute activity to a stable identity.

System actors must be persisted (the event stores `actor_type` + `actor_id`). Create them via seeds, migrations, or
lazy creation on first use. A simple pattern is to keep a configured name and `find_or_create_by!` the record:

```ruby
# e.g. db/seeds.rb
SystemActor.find_or_create_by!(name: "Automations")
```

When logging events, pass the system actor explicitly or set `Current.actor` to the system actor record in the
execution context.

### Impersonation

Impersonation lets an admin act “as” another user while preserving who the real actor was. RecordingStudio stores
both values: the event `actor` is the user being impersonated, and the `impersonator` is the admin who initiated the
impersonation.

If you use the Pretender gem, `current_user` returns the impersonated user and `true_user` returns the admin. You
can wire this into RecordingStudio by setting both `Current.actor` and `Current.impersonator`:

```ruby
class ApplicationController < ActionController::Base
  before_action :current_actor

  private

  def current_actor
    Current.actor = current_user
    Current.impersonator = respond_to?(:true_user) ? true_user : nil
  end
end
```

You can also pass `impersonator:` explicitly when calling RecordingStudio APIs. Either way, events will capture
both identities.

## Query API

The quick examples below are accurate for the current code, but the exhaustive method reference lives in
[docs/API_REFERENCE.md](docs/API_REFERENCE.md).

### Recordings

| Query | Description |
| --- | --- |
| `root_recording.recordings_query` | Direct recordings for a root recording (newest first). Preloads each row's recordable. |
| `root_recording.recordings_query(type: "Page")` | Recordings filtered by recordable type. |
| `root_recording.recordings_query(id: page.id)` | Recordings filtered by recordable ID. |
| `root_recording.recordings_query(parent_id: recording.id)` | Recordings filtered by parent recording. |
| `root_recording.recordings_query(created_after: 1.week.ago, created_before: Time.current)` | Recordings created in a time range. |
| `root_recording.recordings_query(updated_after: 1.week.ago, updated_before: Time.current)` | Recordings updated in a time range. |
| `root_recording.recordings_query(order: { updated_at: :asc })` | Recordings ordered by a recording column. |
| `root_recording.recordings_query(type: "Page", recordable_order: { score: :asc })` | Recordings ordered by recordable attributes. |
| `root_recording.recordings_query(type: "Page", recordable_filters: { topic: "Plans" })` | Recordings filtered by recordable attributes. |
| `root_recording.recordings_query(type: "Page", recordable_scope: ->(scope) { scope.where("topic ILIKE ?", "%Plans%") })` | Recordings filtered by a custom recordable scope. |
| `root_recording.recordings_query(limit: 50, offset: 100)` | Paginated recordings. |
| `root_recording.recordings_query(include_children: true)` | Recordings for a root recording (includes nested children). |
| `root_recording.recordings_with_children(type: Page, child_type: Comment)` | Parent recordings that have matching direct children. |
| `root_recording.recordings_with_descendants(type: Page, descendant_type: Comment)` | Ancestor recordings that have matching nested descendants. |
| `root_recording.recordings_without_children(type: Page, child_type: Comment)` | Parent recordings that do not have matching direct children. |
| `root_recording.recording_for(page)` | One recording wrapper for a persisted recordable in the current root. |
| `root_recording.recordings_for([page, folder])` | Recording wrappers for multiple persisted recordables, preserving input order. |
| `root_recording.recordables_of(Page, include_children: true)` | Raw current recordable models for the filtered recordings under the root. |
| `root_recording.child_recordings_of(folder_recording, type: Page)` | Direct child recordings for a parent recording under the same root. |
| `root_recording.events_query` | Newest 50 events in the root. Page with `cursor:` from `RecordingStudio::Event.cursor_for`. |
| `root_recording.events_query(actions: ["published"], type: "Page")` | Root-scoped event timeline filtered by recording and event attributes. |
| `root_recording.recordings_with_events(actions: ["published"], actor: current_user)` | Distinct recordings whose event history matches the filters. |
| `RecordingStudio::Recording.all` | Latest recordings first. |
| `RecordingStudio::Recording.for_root(root_recording.id)` | All recordings belonging to a root recording. |
| `RecordingStudio::Recording.within(recording)` | That recording's tree, including itself. A root uses `for_root` and does not walk. Pass a recording or its id. |
| `RecordingStudio::Recording.of_type(Page)` | Recordings whose current recordable is a given type. |
| `RecordingStudio::Recording.kept` | Recordings that pass every registered kept filter, in registration order. Every recording when none are registered. |
| `RecordingStudio::Recording.newest_first` | Orders by `created_at`, then `id`, newest first. |
| `RecordingStudio::Recording.older_than_cursor(cursor)` | Next older page after `cursor_for`. A blank cursor does not filter. An invalid cursor raises `ArgumentError`. |
| `RecordingStudio::Recording.cursor_for(recording)` | Opaque cursor for one recording's `created_at` and `id`. |
| `recording.kept?` | True when this recording passes every registered kept filter. True when none are registered. |

### Subtree and keyset pages

`Recording.within(recording)` is the shared filter for recordings in one tree. API and Accessible listings can chain it instead of walking every descendant into an `id IN` list.

The recording itself is included. Pass a `Recording` or its id. A blank, malformed, or unknown id returns an empty relation.

When `parent_recording_id` is nil, `within` is `for_root(recording.id)`. That is every recording with that `root_recording_id`, and it does not walk. A nested recording joins `RecordingStudio::Tree.subtree_relation` with `include_self: true`. The join does not keep the walk's depth order or its subtree page seed, so `of_type`, `kept`, and `order` still apply. A cycle or a walk deeper than 1000 raises `TreeWalkError`.

Keyset pages use `created_at` then `id`, newest first. That is the same url-safe Base64 JSON cursor encoding as events.

```ruby
page = Recording.within(root).of_type(Page).kept.newest_first.limit(50)
cursor = Recording.cursor_for(page.last) if page.size == 50
Recording.within(root).of_type(Page).kept.newest_first.older_than_cursor(cursor).limit(50)
```

`newest_first` orders `created_at DESC, id DESC`. `older_than_cursor` is the next page in that order. `newer_than_cursor` is the opposite direction. A blank cursor does not filter. An invalid cursor raises `ArgumentError`. `cursor_point(cursor)` returns `[created_at, id]`.

A root page with no type uses `index_rs_recordings_on_root_created_at_id` on `(root_recording_id, created_at, id)`, newest first. A root plus type page uses `index_rs_recordings_on_root_type_created_at_id`. Neither index has a `WHERE` clause.

`kept` is still the kept-filter registry. These scopes do not know about trash.

### Kept recordings

Core does not decide what "kept" means. `RecordingStudio::Recording.kept` returns every recording until an addon
registers a filter. Trashable is the first gem that should register the condition it owns, so other gems can share
one scope instead of repeating a `trashed_at` predicate.

```ruby
initializer "recording_studio_trashable.recording_filter" do
  RecordingStudio.register_recording_filter(
    :trashable,
    sql: ->(table) { "#{table}.trashed_at IS NULL" },
    predicate: ->(recording) { recording.trashed_at.nil? }
  ) { |recordings| recordings.where(trashed_at: nil) }
end
```

Register from the addon engine initializer. The registry lives with the other core registries and survives a code
reload. `to_prepare` runs again on every reload, so leave it out of this registration.

The block filters a relation. `sql:` receives the quoted table name or alias and returns the same condition as SQL.
`predicate:` is optional. It receives the recording and returns `true` or `false`.

`recording.kept?` answers the question for one recording. With no filters it is true. When every registered filter
supplies a predicate, `kept?` runs those callables in memory and does not query. When any filter omits `predicate:`,
a saved recording checks with one query, `self.class.kept.where(id: id).exists?`. A new, unsaved recording uses the
predicates when every filter has one, and is kept when any filter has no predicate.

`RecordingStudio.kept_sql` joins those fragments with `AND`, each wrapped in parentheses. With no filters it returns
`1=1`. Pass an alias when the condition belongs on a join:

```ruby
RecordingStudio.kept_sql("parents")
```

`kept_sql` is for runtime queries only. Never use it in migrations, index definitions, or anything evaluated once at
boot or migrate time. It reflects only the filters registered at that moment, so a call before those filters exist
returns `1=1`.

Re-registering the same name replaces that filter, including its predicate, and keeps its place.
`unregister_recording_filter` removes one name. Tree walks, locks, `record_events!`, and event root sync ignore the
registry. There is no `default_scope`.

### Events

| Query | Description |
| --- | --- |
| `recording.recordables` | Distinct snapshots from the oldest 50 events, plus the current recordable. Page with `cursor:` from the array's `next_cursor`, or pass `all: true`. |
| `recording.events` | Events for a single recording, newest first. |
| `recording.events(actions: ["commented", "reverted"], actor: current_user)` | Events filtered by actions and actor. |
| `recording.events(actor_type: "User", actor_id: current_user.id)` | Events filtered by actor type and ID. |
| `recording.events(from: 2.days.ago, to: Time.current)` | Events within a time range. |
| `recording.events(limit: 50, offset: 100)` | Paginated events. |
| `recording.latest_event` | The newest event for a single recording. |
| `recording.first_event` | The oldest event for a single recording. |
| `recording.event_by_idempotency_key("publish-page-123")` | The matching event for a recording-scoped idempotency key. |
| `recording.subtree_events` | Events for the recording and all descendants, newest first. |
| `recording.subtree_events(descendant_scope: ->(scope) { scope.where(recordable_type: "Page") })` | Events for the recording plus selected descendant recordings. |
| `RecordingStudio::Event.for_root(root_recording)` | Events whose `root_recording_id` is that root. Pass `limit:` for a page. |
| `RecordingStudio::Event.by_actor(current_user)` | Events performed by a specific (polymorphic) actor. |
| `RecordingStudio::Event.by_impersonator(current_admin)` | Events performed while impersonating as a specific actor. |
| `RecordingStudio::Event.with_action("commented")` | Events with a specific action string. |
| `RecordingStudio::Event.between(2.days.ago, Time.current)` | Events whose occurred_at timestamps fall in a time range. |

Use `subtree_events` when you need a recording timeline that spans a branch of the tree without dropping the current
recording from the result set. `descendant_scope` receives a `RecordingStudio::Recording` relation for descendants only,
so you can keep the current recording's events while selectively including child recording types.

```ruby
page_recording.subtree_events(
  descendant_scope: ->(scope) { scope.where(recordable_type: "Page") },
  actions: %w[created published]
)
```

Root Recordings can filter by recordable class:

```ruby
root_recording.recordings_of(Page)
```

## Generators

```bash
rails g recording_studio:install
rails g recording_studio:migrations
rails g recording_studio:single_child_index
rails g recording_studio:views RESOURCE
```

The install generator mounts `RecordingStudio::Engine` at `/recording_studio`, creates the initializer, installs the
fresh-install migrations, and optionally adds `config/recording_studio.yml`. The mounted engine currently ships no
built-in browser UI or default routes, so treat that mount as integration surface area rather than a page to visit.
Use the dummy app for an interactive example.

The migrations generator installs the current core schema for fresh host apps.

`recording_studio:single_child_index` writes the partial unique index for
`one_per_parent: true` declarations. See [One recording per parent](#one-recording-per-parent).

The views generator scaffolds FlatPack resource templates:

- `index`, `show`, `new`, and `edit` intended for `recording_studio/default_layout` with `flat_pack_page_nav` and `register_page_nav`
- `_form` using FlatPack inputs and buttons

Generated templates set `:title`, call `flat_pack_page_nav`, and register a
primary action on the index. SEO helpers stay
(`recording_studio_seo_description`, `default_layout_head`). The resolver
picks the layout. The templates do not hard-code one.

If you are upgrading an older host app that previously depended on RecordingStudio's historical migration chain, use:

```bash
rails g recording_studio:migrations --full_history
```

That copies the full engine migration history, including legacy compatibility migrations kept for upgrade paths.

## Instrumentation

When `event_notifications_enabled` is `true`, the engine emits ActiveSupport notifications for record and event operations.
Subscribe with:

```ruby
ActiveSupport::Notifications.subscribe("recordings.event_created") do |*args|
  event = ActiveSupport::Notifications::Event.new(*args)
  Rails.logger.info("RecordingStudio: #{event.payload.inspect}")
end
```

`schema_version` stays `1`. The payload keeps the existing keys: `event_id`, `recording_id`,
`root_recording_id`, `action`, `recordable_type`, `recordable_id`, `previous_recordable_type`,
`previous_recordable_id`, `actor_type`, `actor_id`, `impersonator_type`, `impersonator_id`, and
`occurred_at`. It also includes `metadata`, a frozen copy of the event's metadata with string keys.
That copy is `{}` when the event's metadata is nil or empty. Actor and impersonator stay the write's
actor and impersonator. Callers that need
an extra fact, such as `authorized_by_type` and `authorized_by_id` for the person who authorized an
OAuth client's write, put it in `metadata`. `record!`, `record_events!`, `revise`, and `log_event!` already accept and
persist that hash. `record_events!` emits one `recordings.event_created` notification per inserted event, in input order.

## Dummy Sandbox

The dummy app in `test/dummy` showcases the architecture with `Workspace` root recordings, `Page` recordables, folders,
comments, and event history. It demonstrates:

- Recording creation, revisions, and nested content via the root recording API
- Event timeline with actors, recordables, and metadata
- Mixin-style event logging with `recording.log_event!`
- Explicit workspace-root page routes in the demo app, while RecordingStudio core stays focused on root recording primitives
- Simple browsing of workspaces, recordings, folders, and page history without built-in access management or hidden workspace switching

The dummy app's `config/credentials.yml.enc` is encrypted with the shared
RecordingStudio dummy-app development master key. Set `RAILS_MASTER_KEY` or put
that key in gitignored `test/dummy/config/master.key` if you need to decrypt or
edit it (`bin/rails credentials:show` from `test/dummy`). Do not commit the
master key.

Run the sandbox:

```bash
cd test/dummy
bin/setup --skip-server
bundle exec rails tailwindcss:build
bin/dev
```

Open `http://localhost:3000/` for the dummy app home page. Useful demo routes include `/workspaces`, `/methods`,
`/capabilities`, and `/gate_deny`. `/gate_deny` opens a denied action as a full page, inside a modal, and from a form.

## Cloud Agent boot

Cloud Agent Builds run `.cursor/install.sh`, then `.cursor/fetch-skills.sh`.
The install hook provisions a cold image. On a warm snapshot it skips apt,
ruby-build, db:prepare, and tailwind when Ruby, bundle, and Postgres are
already usable. Fetch-skills always runs last. `.cursor/start.sh` starts
PostgreSQL on each boot. Rebuild with Draft off to load a new pack. See
[Cursor skills in Cloud Agents](docs/cursor-skills.md).

## Shared Layout

`flat_pack` (>= 0.5.19) is a required dependency. It is not published on
RubyGems. The gemspec declares it, and the Gemfile supplies the git source:

```ruby
gem "flat_pack", "~> 0.5", git: "https://github.com/bowerbird-app/flatpack.git", tag: "v0.5.42"
```

`PageLayout` `page_transition:` landed in 0.5.12. `page_transition_loader:`
and the `layout.page_transition_loader` slot landed in 0.5.19. Hosts that
still have a manual `flat_pack/heroicons` importmap pin, or a
`flat-pack--icon` controller registration, remove both. Icons render on
the server.

RecordingStudio ships one public layout:

- `recording_studio/default_layout` — `FlatPack::PageLayout` with back, close, and page actions

The public file wraps `app/views/recording_studio/shared/_default_layout.html.erb`.
It does not assume a sidebar or a page kind. `<html>` sets `lang` from `I18n.locale` in BCP 47 form (`pt_BR` becomes `pt-BR`), `dir` from `recording_studio.direction` (`ltr`, `rtl`, or `auto`; anything else is `ltr`), and `data-theme="rounded"`. English ships `recording_studio.direction: ltr`. `recording_studio_html_attributes` returns those attributes.

Give each gem surface its own setting, defaulting to `nil`, and its own base
controller:

```ruby
class Library::ApplicationController < ActionController::Base
  recording_studio_layout { RecordingStudioLibrary.configuration.library_layout }
end

class Editor::ApplicationController < ActionController::Base
  recording_studio_layout { RecordingStudioLibrary.configuration.editor_layout }
end
```

The block returns that surface's setting (`nil`, `false`, a layout name, or
a callable invoked as `call(controller:)`). Lookup uses the first value that
is not `nil`: the block, then `RecordingStudio.configuration.layout`, then
`RecordingStudio::DEFAULT_LAYOUT` (`"recording_studio/default_layout"`).
`false` renders with no layout. A subclass `layout "name"` or `layout false`
still wins. The macro also adds `helper RecordingStudio::LayoutHelper`.

A host sets the core default for every nil block, or overrides one surface:

```ruby
RecordingStudio.configure do |config|
  config.layout = "application"
end

RecordingStudioLibrary.configuration.library_layout = "library"
```

Configure the page from the view:

- `content_for :title` and `content_for :subtitle` — visible `FlatPack::PageTitle`. The layout reads them with `recording_studio_layout_content`, which strips the slot and keeps it HTML-safe. `<title>` uses `:title` unless `:document_title` is set.
- `content_for :document_title` — optional `<title>` override. The visible heading stays `:title`.
- `content_for :og_title`, `:og_description`, `:og_type`, and `:og_url` — optional Open Graph overrides. Blank slots keep the previous fallbacks.
- `recording_studio_layout_content(slot)` — stripped `content_for` for a layout slot, still HTML-safe, or `nil` when blank. Also used for `:document_title`, `:og_title`, `:og_description`, `:og_type`, `:og_url`, `:background_image`, `:page_width`, `:flash_style`, and `:page_transition`. `:page_transition_loader` is HTML markup, so the layout reads `content_for(:page_transition_loader)` directly.
- `flat_pack_page_nav(round: true, style: :default, ...)` — back and close as two round buttons with `data-fp-style="default"`. The layout renders `flat_pack_page_nav_tag` on the left of `TopNav`.
- `register_page_nav "Label", path, role: :primary` — page actions. The layout renders one `page_nav_button_group` (`variant: :outlined`, ghost `md` for every role, `collapse: :menu`) on the right of `FlatPack::TopNav::Component.new(padding: :none, size: :lg)`. `PageLayout` uses the default `top_nav_width: :content` and `content_scroll: :below`, so that row shares the content column and sits above the title.
- `recording_studio_page_nav_left { ... }` — custom HTML in the left slot, before the back row. `content_for :page_nav_left` sets the same slot.
- `recording_studio_page_nav_left_after { ... }` — custom HTML in the left slot, after the back row. `content_for :page_nav_left_after` sets the same slot. The left side order is `:page_nav_left`, then the back row, then this slot. Any one of the three draws the left side and the top nav. TopNav's left section is `flex items-center gap-2`, so the siblings sit side by side. An empty slot adds no wrapper.
- `recording_studio_page_nav_right { ... }` — custom HTML in that same right slot, before the button group. `content_for :page_nav_right` sets the same slot. The back row, `:page_nav_left`, `:page_nav_left_after`, the group, or `:page_nav_right` each draw the top nav. TopNav's right section is `flex items-center justify-end gap-2`, so the two siblings sit side by side.
- `default_layout_head { ... }` — append content to `<head>`
- `app/views/recording_studio/_default_layout_before.html.erb` — optional host partial. Runs after the page template and before slot reads. Its output is discarded. `content_for` inside it is kept.
- `app/views/recording_studio/_default_layout_body_end.html.erb` and `content_for :body_end` — optional markup after the page layout, inside `<body>`. The partial renders first, then the slot.
- `recording_studio_seo_description(text)` — `<meta name="description">`, and `og:description` unless `:og_description` is set
- `recording_studio_background_image(url)` — decorative image in `FlatPack::PageLayout`'s `background` slot. `content_for :background_image, url` sets the same slot. A blank URL leaves the page without a backdrop.
- `recording_studio_page_width(width)` — `FlatPack::PageLayout` width. `content_for :page_width, width` sets the same slot. Names are `:narrow`, `:default`, `:wide`, and `:full`. A blank value stays `:default`.
- `content_for :page_transition, "clear"` — connect `flat-pack--page-transition` on this page. `"none"` leaves it off. The slot wins over `configuration.layout_page_transition` when the value is `none` or `clear`. Any other value uses that config, which defaults to `:none`.
- `recording_studio_page_transition_loader { ... }` — custom loader markup for a `:clear` transition. `content_for :page_transition_loader` sets the same slot. The slot wins over `app/views/recording_studio/_default_layout_page_transition_loader.html.erb`. When both are blank, `configuration.layout_page_transition_loader` chooses Flatpack's default spinner. That config starts as `false`. A `:none` transition never renders the loader.

Set a custom app name for `<title>` and `og:site_name` fallback:

```ruby
RecordingStudio.configure { |config| config.app_name = "My App" }
```

A host layout that replaces the default still has to render those helpers,
Flatpack stylesheets (`flat_pack/variables`, `flat_pack/application`,
`flat_pack/rich_text`), and `flash` alerts. `FlatPack::SidebarLayout` is the
application shell when the host wants a sidebar. See
`docs/layouts/default_layout.md`.

## Testing Guidance

- Assert that recordables are immutable by verifying a new recordable was created on `revise`.
- Assert `Event` counts and actions, not direct model mutations.
- Assert recordable declarations for every configured type and cover root/parent rejection paths.
- Use `idempotency_key` in tests for retriable flows.

## Release Process

RecordingStudio uses automated semantic versioning on merges to `main` through Release Please.

- A Release PR is opened/updated automatically from merged changes.
- Merging the Release PR updates `lib/recording_studio/version.rb`, updates `CHANGELOG.md`, and creates a Git tag/release.
- Use Conventional Commits to drive version bumps:
  - `fix:` -> patch bump
  - `feat:` -> minor bump
  - `feat!:` or `BREAKING CHANGE:` footer -> major bump
- For breaking changes, include migration/upgrade notes in the PR description so release notes are actionable.

## Extension Philosophy

Recording is the capability surface. All mixins should use `recording.log_event!` and never write directly to `Event`.
Recordables are immutable; history is append-only.

## Glossary

- **Recording**: Identity handle and capability surface.
- **Recordable**: Immutable snapshot of state.
- **Event**: Append-only historical entry.
- **Root Recording**: Owner and API surface for recordings.
- **Shared Root**: A root type declared `shared: true`. It is a domain forest, not an owned bucket; capability-owned children cannot attach directly under it.

## Limitations

- No built-in UI; this gem focuses on the data and service layer.
- Storage growth is linear with history; plan retention policies accordingly.
- Tree helpers use recursive CTEs and still load matching recording rows into Ruby for ordered traversal results.
- Event metadata is intentionally unbounded in shape but size-capped; keep large blobs out of `metadata`.

## Plugins / Addon Gems

RecordingStudio is designed as a core platform with optional capability addons.

Moveable behavior is no longer bundled in RecordingStudio. If your app needs that capability,
use the dedicated moveable addon instead of expecting built-in move APIs.

- `RecordingStudio::Recording` is the stable identity/lifecycle API surface.
- `recordable` is the delegated model that stores an immutable state snapshot.
- Recordable classes must be registered so delegated-type behavior works.
- Capability enablement is separate from recordable registration.

Registering a recordable means it can participate in recording/state behavior. It does **not**
automatically enable optional capability behavior.

### Registering recordable types (host app)

```ruby
RecordingStudio.configure do |config|
  config.recordable_types = ["Workspace", "Page", "Folder"]
end

RecordingStudio.register_recordable_type("Workspace")
RecordingStudio.register_recordable_type("Page")
RecordingStudio.register_recordable_type("Folder")
```

### Capability mixins are explicit opt-in

Installing a mixin gem does **not** enable it. A capability is enabled for a recordable type only when that
model includes the mixin's `.to` wrapper. Parent rules stay on `recording_studio_recordable`.

```ruby
class Page < ApplicationRecord
  recording_studio_recordable label: "Page", root: false, allowed_parent_types: ["Workspace", "Folder"]

  include RecordingStudio::Capabilities::Reviewable.to(approval_class: "Approval")
end
```

This means:

- `Page` has that capability enabled.
- Other recordable types do **not** gain that capability unless they also include the mixin.
- Installing an addon gem does not silently enable behavior globally.
- Destination and parent rules stay on the type declaration, not on the mixin include.

Mixin authors wrap the core factory as that thin `.to`. The factory lives on
`RecordingStudio::Capabilities`, not on the `RecordingStudio::Capability` concern mixed into
`Recording`:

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

On include, `include_for` calls `enable_capability` and `set_capability_options`. It does not
register the capability.

### Capability behavior is called on recordings

Mixins are included on the **recordable model**, but behavior is invoked on the corresponding
`RecordingStudio::Recording`:

```ruby
page_recording.capability_enabled?(:reviewable)
page_recording.capabilities
page_recording.capability_options(:reviewable)
```

You can also inspect capability state without a recording instance:

```ruby
RecordingStudio.capability_enabled?(:reviewable, for: Page)
RecordingStudio.capabilities_for(Page)
RecordingStudio.capability_options(:reviewable, for: Page)
```

### Capability mixin options configure behavior per recordable type

Capability mixins can accept parameters; they are not only on/off flags:

```ruby
class Page < ApplicationRecord
  include RecordingStudio::Capabilities::Reviewable.to(approval_class: "Approval")
end
```

`Page` will use the configured `Approval` recordable for addon-specific review behavior.

### Using addon gems in a host app

1. Add gems to your `Gemfile`.
2. `bundle install`.
3. Register recordable types.
4. Include addon mixins on specific recordable models with
   `include RecordingStudio::Capabilities::<Name>.to(**opts)`.
5. Call capability behavior from `RecordingStudio::Recording`.

```ruby
gem "recording_studio"
```

### Core vs addon responsibilities

RecordingStudio core is responsible for:

- recordings / recordables / events
- delegated-type registration (`register_recordable_type`)
- capability registration/apply infrastructure (`register_capability`, `apply_capabilities!`)
- capability include factory (`RecordingStudio::Capabilities.include_for`)
- capability enablement + options lookup (`enable_capability`, `set_capability_options`, `capability_options`)
- capability-owned child recordable parent allowances
- shared guards/infrastructure (`RecordingStudio::Capability`, capability-disabled checks)

Addon gems are responsible for:

- defining capability-specific mixins and APIs
- registering capability behavior with RecordingStudio
- opting recordable types into capabilities via mixins
- defining and enforcing capability-specific rules/options
- logging capability-specific events through RecordingStudio recording/event APIs

### Building addon gems

Recommended integration sequence (works for extracted capabilities in general):

1. Addon gem defines capability code (recordable mixin + recording methods).
2. Addon gem registers capability metadata with `RecordingStudio.register_capability` at boot.
   Use `recording_methods:` when the capability adds recording instance methods and `child_recordables:`
   when the capability owns child recordables whose parent allowances should be derived from enablement.
   Registered recording methods are automatically applied to `RecordingStudio::Recording`.
   `RecordingStudio.apply_capabilities!` remains available for explicit re-application in reloader/boot
   hooks, for example when your app/gem manually reloads capability constants during development.
   Do not call `register_capability` from the include factory.
3. Host app registers recordable types with RecordingStudio and keeps parent rules on
   `recording_studio_recordable`.
4. Host app includes the mixin on specific recordable models with
   `include RecordingStudio::Capabilities::<Name>.to(**opts)`.
5. RecordingStudio checks capability enablement/options by `recordable_type`.
6. Host app invokes capability behavior on `RecordingStudio::Recording`.

Useful helper methods on the recording surface:

- `recording.capability_enabled?(:reviewable)`
- `recording.capabilities`
- `recording.capability_options(:reviewable)`
- `recording.assert_capability!(:reviewable)`

## Custom / Extracted Capability Pattern (`reviewable` example)

The dummy app uses a concrete addon-style capability example as part of the same
plugin architecture story as extracted capabilities:

1. Provide a thin `.to` wrapper around `RecordingStudio::Capabilities.include_for(:name, **opts)`.
   Keep option validation in the mixin. Do not move option schemas into core.
2. Register capability metadata at boot with
   `RecordingStudio.register_capability(:reviewable, RecordingMethods, source: "recording_studio_reviewable", child_recordables: ["Approval"])`.
   Do not put `register_capability` inside the include factory.
3. Hosts opt specific recordable types in with the one include verb. Parent rules stay on
   `recording_studio_recordable`.
4. The include factory calls `enable_capability` and `set_capability_options`.
5. Optionally register supporting recordable types when needed. Child-only recordables may omit
   `allowed_parent_types:` in their declaration when a registered capability derives those parent allowances.
6. Invoke behavior from the recording:

```ruby
class MyPage < ApplicationRecord
  include RecordingStudio::Capabilities::Reviewable.to(approval_class: "MyApproval")
end

recording.capability_enabled?(:reviewable)
recording.capabilities
recording.capability_options(:reviewable)
```

If a capability is not enabled for a recordable type, calling its recording method raises
`RecordingStudio::CapabilityDisabled`.

### Capability-owned child recordables

Addon gems that own internal child recordables should declare those children when registering the capability:

```ruby
RecordingStudio.register_capability(
  :accessible,
  RecordingStudioAccessible::RecordingMethods,
  source: "recording_studio_accessible",
  child_recordables: ["RecordingStudio::Access"]
)
```

The recording-methods module is optional:

```ruby
RecordingStudio.register_capability(
  :accessible,
  source: "recording_studio_accessible",
  child_recordables: ["RecordingStudio::Access"]
)
```

Whenever a host recordable enables `:accessible`, that host type becomes an allowed parent for
`RecordingStudio::Access`. The child recordable must still be registered, declare `recording_studio_recordable`, and be
non-root. `source:` is provenance metadata for debugging, validation, introspection, and conflict detection; it is not an
authentication boundary.

Useful introspection:

```ruby
RecordingStudio.capability_child_recordables_for(:accessible)
RecordingStudio.capability_allowed_parent_types_for("RecordingStudio::Access")
RecordingStudio.recordable_parent_allowances_for("RecordingStudio::Access")
RecordingStudio.declared_allowed_parent_types_for("RecordingStudio::Access")
RecordingStudio.allowed_parent_types_for("RecordingStudio::Access")
```

Capability-owned children grant only structural eligibility. They do not bypass addon authorization, role checks,
service-layer validation, deduplication, direct-creation guards, or root/parent hierarchy validation. No wildcard parent
allowance is introduced: only recordables that explicitly enable the capability become parents for that capability's
registered child recordables.

## Maintainer Docs

Public gem usage lives in this README, [docs/API_REFERENCE.md](docs/API_REFERENCE.md), and
[docs/UPGRADING.md](docs/UPGRADING.md).

Repository-maintainer workflows live in `docs/gem_template/`. Cloud Agent boot
is documented in [docs/cursor-skills.md](docs/cursor-skills.md). The directory
name `docs/gem_template/` is historical, but the files there are maintainer
docs for this repository's development environment, generators, and release
workflow rather than alternate public API documentation.
