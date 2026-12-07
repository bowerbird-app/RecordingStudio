# frozen_string_literal: true

require "test_helper"

class StoredRootIdQueryTest < ActiveSupport::TestCase
  # Counts from 7.10.0 with the root association unloaded. Each path loaded
  # the root row once, then ran the real read.
  QUERIES_BEFORE = {
    descendant_ids: 2,
    subtree_recordings: 2,
    recordings_query: 6,
    direct_children: 3,
    recordings_for: 3,
    events_query: 2,
    recordings_with_descendants: 7
  }.freeze

  ROOT_ROW_LOAD = /
    SELECT\s"recording_studio_recordings"\.\*\sFROM\s"recording_studio_recordings"
    \sWHERE\s"recording_studio_recordings"\."id"\s=\s\$1\sLIMIT
  /x

  def setup
    @original_types = RecordingStudio.configuration.recordable_types
    @original_declarations = RecordingStudio::RecordableDeclarations.declarations.dup
    RecordingStudio.configuration.recordable_types = %w[
      Workspace
      RecordingStudioPage
      RecordingStudioComment
      RecordingStudioFolder
      RecordingStudioCover
    ]
    RecordingStudio::DelegatedTypeRegistrar.apply!
    reset_recording_studio_tables!(RecordingStudioFolder, RecordingStudioPage, RecordingStudioComment)
  end

  def teardown
    RecordingStudio.configuration.recordable_types = @original_types
    RecordingStudio::RecordableDeclarations.replace_declarations!(@original_declarations)
  end

  def test_descendant_ids_skip_the_root_row_and_keep_the_same_ids
    tree = build_tree
    expected = {
      root: [tree[:child].id, tree[:page].id, tree[:deep].id],
      child: [tree[:page].id, tree[:deep].id],
      deep: []
    }

    %i[root child deep].each do |role|
      recording = reload_node(tree[role])
      ids = nil
      queries = capture_queries { ids = recording.descendant_ids }

      assert_equal expected[role], ids
      assert_stored_root_read(:descendant_ids, queries, recording)
      assert_includes queries.join, tree[:root].id

      recording = reload_node(tree[role])
      with_self = nil
      queries = capture_queries { with_self = recording.descendant_ids(include_self: true) }

      assert_equal [recording.id] + expected[role], with_self
      assert_stored_root_read(:descendant_ids, queries, recording)
    end
  end

  def test_subtree_recordings_skip_the_root_row_and_keep_the_same_ids
    tree = build_tree
    expected = {
      root: [tree[:root].id, tree[:child].id, tree[:page].id, tree[:deep].id],
      child: [tree[:child].id, tree[:page].id, tree[:deep].id],
      deep: [tree[:deep].id]
    }

    %i[root child deep].each do |role|
      recording = reload_node(tree[role])
      built = nil
      queries = capture_queries { built = recording.subtree_recordings }
      assert_equal 0, queries.size
      refute recording.association(:root_recording).loaded?

      ids = nil
      queries = capture_queries { ids = built.map(&:id) }
      assert_equal expected[role], ids
      assert_stored_root_read(:subtree_recordings, queries, recording)

      recording = reload_node(tree[role])
      without_self = nil
      queries = capture_queries { without_self = recording.subtree_recordings(include_self: false).map(&:id) }
      assert_equal expected[role] - [recording.id], without_self
      assert_stored_root_read(:subtree_recordings, queries, recording)
    end
  end

  def test_recordings_query_skips_the_root_row_and_stays_on_that_root
    tree = build_tree
    other = build_tree(name: "Other")
    whole_tree = [tree[:root].id, tree[:child].id, tree[:page].id, tree[:deep].id]

    %i[root child deep].each do |role|
      recording = reload_node(tree[role])
      relation = nil
      queries = capture_queries { relation = recording.recordings_query(include_children: true) }
      assert_equal 0, queries.size
      refute recording.association(:root_recording).loaded?

      ids = nil
      queries = capture_queries { ids = relation.map(&:id) }
      assert_equal whole_tree.sort, ids.sort
      refute_includes ids, other[:root].id
      assert_stored_root_read(:recordings_query, queries, recording)

      recording = reload_node(tree[role])
      direct = nil
      queries = capture_queries { direct = recording.recordings_query.map(&:id) }
      assert_equal [tree[:child].id], direct
      assert_stored_root_read(:direct_children, queries, recording)
    end
  end

  def test_recordings_for_and_events_query_skip_the_root_row
    tree = build_tree
    recordables = [tree[:child].recordable, tree[:page].recordable]
    expected_recordings = [tree[:child].id, tree[:page].id]
    expected_events = RecordingStudio::Event.where(root_recording_id: tree[:root].id).timeline.limit(50).pluck(:id)

    %i[root child deep].each do |role|
      recording = reload_node(tree[role])
      root_id = nil
      queries = capture_queries { root_id = recording.send(:root_query_root_id) }
      assert_equal tree[:root].id, root_id
      assert_equal 0, queries.size
      refute recording.association(:root_recording).loaded?

      found = nil
      queries = capture_queries { found = recording.recordings_for(recordables).map(&:id) }
      assert_equal expected_recordings, found
      assert_stored_root_read(:recordings_for, queries, recording)

      recording = reload_node(tree[role])
      events = nil
      queries = capture_queries { events = recording.events_query.map(&:id) }
      assert_equal expected_events, events
      assert_stored_root_read(:events_query, queries, recording)
    end
  end

  def test_paged_recordings_with_descendants_skip_the_root_row
    tree = build_tree
    expected = [tree[:root].id, tree[:child].id, tree[:page].id].sort

    %i[root child deep].each do |role|
      recording = reload_node(tree[role])
      ids = nil
      queries = capture_queries do
        ids = recording.recordings_with_descendants(include_children: true, limit: 10).map(&:id)
      end

      assert_equal expected, ids.sort
      refute_includes ids, tree[:deep].id
      assert_stored_root_read(:recordings_with_descendants, queries, recording)
    end
  end

  def test_unsaved_recording_keeps_a_nil_root_id
    tree = build_tree
    unsaved = RecordingStudio::Recording.new

    assert_nil unsaved.id
    assert_nil unsaved.root_recording_id
    assert_nil RecordingStudio.root_recording_id_for(unsaved)

    root_id = nil
    queries = capture_queries { root_id = unsaved.send(:root_query_root_id) }
    assert_nil root_id
    assert_equal 0, queries.size

    assert_equal [], unsaved.descendant_ids

    listed = nil
    queries = capture_queries { listed = unsaved.recordings_query(include_children: true).to_a }
    assert_empty listed
    assert_equal 1, queries.size

    found = nil
    queries = capture_queries { found = unsaved.recordings_for([tree[:page].recordable]) }
    assert_empty found
    assert_equal 1, queries.size

    events = nil
    queries = capture_queries { events = unsaved.events_query.to_a }
    assert_empty events
    assert_equal 1, queries.size
    refute unsaved.association(:root_recording).loaded?
    refute(queries.any? { |sql| sql.match?(ROOT_ROW_LOAD) })
  end

  def test_root_recording_or_self_still_loads_the_root_object
    tree = build_tree
    child = reload_node(tree[:child])
    loaded = nil
    queries = capture_queries { loaded = child.root_recording_or_self }

    assert_equal tree[:root].id, loaded.id
    assert_equal 1, queries.size
    assert_match ROOT_ROW_LOAD, queries.first
    assert child.association(:root_recording).loaded?
  end

  private

  def assert_stored_root_read(name, queries, recording)
    assert_equal QUERIES_BEFORE.fetch(name) - 1, queries.size, name.to_s
    refute(queries.any? { |sql| sql.match?(ROOT_ROW_LOAD) }, queries.join("\n"))
    refute recording.association(:root_recording).loaded?
  end

  def capture_queries(&block)
    queries = []
    callback = lambda { |_name, _start, _finish, _id, payload|
      sql = payload[:sql].to_s
      next if payload[:name] == "SCHEMA"
      next if sql.match?(/\A\s*(BEGIN|COMMIT|ROLLBACK|SAVEPOINT|RELEASE|SET |SHOW )/i)

      queries << sql.squish
    }
    ActiveRecord::Base.uncached do
      ActiveSupport::Notifications.subscribed(callback, "sql.active_record", &block)
    end
    queries
  end

  def build_tree(name: "Workspace")
    workspace = Workspace.create!(name: name)
    root = RecordingStudio.create_root_recording!(workspace)
    folder = root.record(RecordingStudioFolder) { |item| item.name = "Projects" }
    page = root.record(RecordingStudioPage, parent_recording: folder) { |item| item.title = "Roadmap" }
    comment = root.record(RecordingStudioComment, parent_recording: page) { |item| item.body = "Looks good" }
    { root: root, child: folder, deep: comment, page: page }
  end

  def reload_node(recording)
    RecordingStudio::Recording.find(recording.id)
  end
end
