require "rails_helper"

# Tests and local development build the database from ../schema.sql, while
# Heroku builds it from db/schema.rb. This spec fails when the two drift apart.
RSpec.describe "Database schema files" do
  def sql_tables
    File.read(Rails.root.join("..", "schema.sql"))
        .scan(/CREATE TABLE (\w+) \((.*?)\n\);/m)
        .to_h do |table, body|
          columns = body.lines.map(&:strip).reject { |l| l.empty? || l.match?(/\A(FOREIGN|PRIMARY|UNIQUE)\b/) }
          [table, columns.map { |l| l.split.first }.sort]
        end
  end

  def ruby_tables
    File.read(Rails.root.join("db", "schema.rb"))
        .scan(/create_table "(\w+)", (.*?) do \|t\|\n(.*?)\n  end/m)
        .to_h do |table, options, body|
          pk = options[/primary_key: "(\w+)"/, 1]
          columns = body.scan(/^\s+t\.\w+ "(\w+)"/).flatten
          [table, (columns + [pk].compact).sort]
        end
  end

  it "define the same tables" do
    expect(ruby_tables.keys).to match_array(sql_tables.keys)
  end

  it "define the same columns in every table" do
    sql_tables.each do |table, columns|
      expect(ruby_tables[table]).to eq(columns), "columns of #{table} differ between schema.sql and db/schema.rb"
    end
  end

  it "match the database the tests run on" do
    sql_tables.each do |table, columns|
      expect(ActiveRecord::Base.connection.columns(table).map(&:name).sort).to eq(columns)
    end
  end

  it "records the newest migration as the schema version" do
    newest = Dir[Rails.root.join("db", "migrate", "*.rb")].map { |f| File.basename(f)[/\A\d+/] }.max
    version = File.read(Rails.root.join("db", "schema.rb"))[/version: ([\d_]+)/, 1].delete("_")
    expect(version).to eq(newest)
  end
end
