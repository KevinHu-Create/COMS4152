# Auto create database and seed if empty
Rails.application.config.after_initialize do
  # Local development only: the test suite builds its own database
  # (spec/support/database_schema.rb) and production runs `rails db:prepare`
  # in Heroku's release phase.
  next unless Rails.env.development?

  db_path = Rails.root.join('storage', 'development.sqlite3')
  schema_path = Rails.root.join('..', 'schema.sql')

  # Create database from schema if not exists
  unless File.exist?(db_path)
    puts "Database not found, creating from schema.sql..."
    FileUtils.mkdir_p(File.dirname(db_path))
    system("sqlite3 #{db_path} < #{schema_path}")
    puts "Database created!"
  end

  # Bring older local databases up to date (new columns such as join_code).
  # The migrations are written to skip changes the database already has.
  migrations = ActiveRecord::Base.connection.migration_context
  if migrations.needs_migration?
    puts "Applying database migrations..."
    migrations.migrate
  end

  # Seed if users table is empty
  if ActiveRecord::Base.connection.table_exists?('users') && User.count == 0
    puts "Database is empty, running seeds..."
    Rails.application.load_seed
    puts "Seed data loaded!"
  end

  # Databases created before passwords were hashed still hold plain text.
  User.hash_plaintext_passwords! if ActiveRecord::Base.connection.table_exists?('users')
rescue => e
  puts "Auto-seed skipped: #{e.message}"
end
