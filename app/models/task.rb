class Task < ApplicationRecord
  belongs_to :parent, class_name: "Task", optional: true
  has_many :children, class_name: "Task", foreign_key: "parent_id", dependent: :destroy

  # Исправленный синтаксис enum для Rails 8
  enum :status, [:todo, :in_progress, :on_hold, :done, :cancelled]
  enum :priority, [:low, :medium, :high, :critical]

  attribute :status, :string, default: "todo"
  attribute :priority, :string, default: "medium"
  attribute :progress, :integer, default: 0

  validates :title, presence: true
  validates :progress, numericality: { only_integer: true, in: 0..100 }, allow_nil: true
  validates :status, :priority, presence: true

  def complete_tree!
    transaction do
      children.each do |child|
        child.complete_tree!
      end
      update!(status: :done, progress: 100)
    end
  end

  def reopen_with_parents!
    transaction do
      update!(status: :in_progress, progress: 0)
      if parent && parent.status == 'done'
        parent.reopen_with_parents!
      end
    end
  end
end