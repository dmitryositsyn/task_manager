require "test_helper"

class TaskTest < ActiveSupport::TestCase
  # --- Validations ---

  test "invalid without title" do
    task = Task.new(status: "todo", priority: "medium")
    assert_not task.valid?
    assert_includes task.errors[:title], "can't be blank"
  end

  test "invalid without status" do
    task = Task.new(title: "Fix bug", priority: "medium", status: nil)
    assert_not task.valid?
  end

  test "invalid without priority" do
    task = Task.new(title: "Fix bug", status: "todo", priority: nil)
    assert_not task.valid?
  end

  test "invalid when progress is below 0" do
    task = Task.new(title: "Fix bug", status: "todo", priority: "medium", progress: -1)
    assert_not task.valid?
  end

  test "invalid when progress is above 100" do
    task = Task.new(title: "Fix bug", status: "todo", priority: "medium", progress: 101)
    assert_not task.valid?
  end

  test "valid when progress is nil" do
    task = Task.new(title: "Fix bug", status: "todo", priority: "medium", progress: nil)
    assert task.valid?
  end

  test "valid when progress is 0" do
    task = Task.new(title: "Fix bug", status: "todo", priority: "medium", progress: 0)
    assert task.valid?
  end

  test "valid when progress is 100" do
    task = Task.new(title: "Fix bug", status: "todo", priority: "medium", progress: 100)
    assert task.valid?
  end

  # --- Defaults ---

  test "default status, priority and progress" do
    task = Task.new
    assert_equal "todo", task.status
    assert_equal "medium", task.priority
    assert_equal 0, task.progress
  end

  # --- Associations ---

  test "can have a parent task" do
    parent = tasks(:parent_task)
    child  = tasks(:child_task)
    assert_equal parent, child.parent
  end

  test "can have children tasks" do
    parent = tasks(:parent_task)
    assert_includes parent.children, tasks(:child_task)
  end

  test "parent is optional" do
    task = Task.new(title: "Root task", status: "todo", priority: "medium")
    assert task.valid?
  end

  test "destroying parent destroys all children" do
    parent = tasks(:parent_task)
    child_id = tasks(:child_task).id
    grandchild_id = tasks(:grandchild_task).id
    parent.destroy
    assert_nil Task.find_by(id: child_id)
    assert_nil Task.find_by(id: grandchild_id)
  end

  test "destroying parent destroys only children not ancestors" do
    parent_id = tasks(:parent_task).id
    child = tasks(:child_task)
    grandchild_id = tasks(:grandchild_task).id
    child.destroy
    assert_equal parent_id, Task.find_by(id: parent_id).id
    assert_nil Task.find_by(id: grandchild_id)
  end

  # --- Enums ---

  test "status enum values are correct" do
    assert_equal %w[todo in_progress on_hold done cancelled], Task.statuses.keys
  end

  test "priority enum values are correct" do
    assert_equal %w[low medium high critical], Task.priorities.keys
  end

  # --- complete_tree! ---

  test "complete_tree! marks task as done with 100 progress" do
    task = tasks(:parent_task)
    task.complete_tree!
    assert_equal "done", task.reload.status
    assert_equal 100, task.progress
  end

  test "complete_tree! recursively completes all children" do
    parent = tasks(:parent_task)
    child  = tasks(:child_task)
    parent.complete_tree!
    assert_equal "done", child.reload.status
    assert_equal 100, child.progress
  end

  # --- reopen_with_parents! ---

  test "reopen_with_parents! sets task to in_progress with 0 progress" do
    task = tasks(:done_task)
    task.reopen_with_parents!
    assert_equal "in_progress", task.reload.status
    assert_equal 0, task.progress
  end

  test "reopen_with_parents! reopens parent if parent is done" do
    parent = tasks(:parent_task)
    child  = tasks(:child_task)
    parent.update!(status: :done, progress: 100)

    child.reopen_with_parents!

    assert_equal "in_progress", parent.reload.status
  end

  test "reopen_with_parents! does not touch parent if parent is not done" do
    parent = tasks(:parent_task)
    child  = tasks(:child_task)
    parent.update!(status: :in_progress, progress: 40)

    child.reopen_with_parents!

    assert_equal "in_progress", parent.reload.status
    assert_equal 40, parent.progress
  end

  test "reopen_with_parents! reopens all ancestors" do
    parent = tasks(:done_parent_task)
    child = tasks(:done_child_task)
    grandchild = tasks(:done_grandchild_task)

    assert_equal "done", parent.status
    assert_equal "done", child.status
    assert_equal "done", grandchild.status
    assert_equal 100, parent.progress
    assert_equal 100, child.progress
    assert_equal 100, grandchild.progress

    grandchild.reopen_with_parents!

    assert_equal "in_progress", parent.reload.status
    assert_equal "in_progress", child.reload.status
    assert_equal "in_progress", grandchild.reload.status
    assert_equal 0, parent.progress
    assert_equal 0, child.progress
    assert_equal 0, grandchild.progress
  end

  test "reopen_with_parents! reopens only ancestors" do
    parent = tasks(:done_parent_task)
    child = tasks(:done_child_task)
    grandchild = tasks(:done_grandchild_task)

    assert_equal "done", parent.status
    assert_equal "done", child.status
    assert_equal "done", grandchild.status
    assert_equal 100, parent.progress
    assert_equal 100, child.progress
    assert_equal 100, grandchild.progress

    child.reopen_with_parents!

    assert_equal "in_progress", parent.reload.status
    assert_equal "in_progress", child.reload.status
    assert_equal "done", grandchild.reload.status
    assert_equal 0, parent.progress
    assert_equal 0, child.progress
    assert_equal 100, grandchild.progress
  end
end
