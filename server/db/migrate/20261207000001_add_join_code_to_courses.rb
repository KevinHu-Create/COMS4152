# Invite codes let students join a course themselves. The guards make the
# migration safe to run on databases that already have the column (local
# databases are created from schema.sql, which includes it).
class AddJoinCodeToCourses < ActiveRecord::Migration[7.1]
  def up
    add_column :courses, :join_code, :text unless column_exists?(:courses, :join_code)
    add_index :courses, :join_code, unique: true unless index_exists?(:courses, :join_code)

    Course.reset_column_information
    Course.where(join_code: nil).find_each do |course|
      course.update_column(:join_code, Course.generate_join_code)
    end
  end

  def down
    remove_index :courses, :join_code if index_exists?(:courses, :join_code)
    remove_column :courses, :join_code if column_exists?(:courses, :join_code)
  end
end
