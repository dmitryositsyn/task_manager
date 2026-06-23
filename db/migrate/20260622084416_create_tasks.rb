class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks do |t|
      t.string :title
      t.text :description
      t.string :status, default: "todo"
      t.string :priority, default: "medium"
      t.integer :progress, default: 0
      t.references :parent, null: true, foreign_key: { to_table: :tasks }
      t.text :notes

      t.timestamps
    end
    add_index :tasks, :title
  end
end