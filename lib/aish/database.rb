# frozen_string_literal: true

require "extralite"
require "fileutils"

module Aish
  # Database connection and schema management
  class Database
    SCHEMA = <<~SQL
      CREATE TABLE IF NOT EXISTS settings (
        key VARCHAR(255) PRIMARY KEY,
        value TEXT
      );

      CREATE TABLE IF NOT EXISTS prompts (
        name VARCHAR(255) PRIMARY KEY,
        content TEXT NOT NULL,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    SQL

    class << self
      def connection
        @connection ||= begin
          Aish.ensure_config_dir!
          db = Extralite::Database.new(Aish.db_path)
          ensure_schema!(db)
          db
        end
      end

      def reset_connection!
        @connection&.close
        @connection = nil
      end

      private

      def ensure_schema!(db)
        SCHEMA.split(";").each do |statement|
          statement = statement.strip
          db.execute(statement) unless statement.empty?
        end
      end
    end
  end
end
