# Optional time after which a presentation's evaluations are locked.
# Guarded so it is safe on databases that already have the column.
class AddEvaluationDeadlineToPresentations < ActiveRecord::Migration[7.1]
  def up
    return if column_exists?(:presentations, :evaluation_deadline)

    add_column :presentations, :evaluation_deadline, :datetime
  end

  def down
    remove_column :presentations, :evaluation_deadline if column_exists?(:presentations, :evaluation_deadline)
  end
end
