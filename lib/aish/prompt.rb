# frozen_string_literal: true

module Aish
  # Prompt model - named system prompts stored in SQLite
  class Prompt
    attr_reader :name, :content, :created_at

    def initialize(name:, content:, created_at: nil)
      @name = name
      @content = content
      @created_at = created_at
    end

    class << self
      def all
        Database.connection.query("SELECT name, content, created_at FROM prompts ORDER BY name")
          .map { |row| new(**row) }
      end

      def find(name)
        row = Database.connection.query_single_hash(
          "SELECT name, content, created_at FROM prompts WHERE name = ?", name
        )
        row ? new(**row) : nil
      end

      def create(name, content)
        Database.connection.execute(
          "INSERT OR REPLACE INTO prompts (name, content, created_at) VALUES (?, ?, datetime('now'))",
          name, content
        )
        find(name)
      end

      def delete(name)
        Database.connection.execute(
          "DELETE FROM prompts WHERE name = ?", name
        )
      end

      def exists?(name)
        row = Database.connection.query_single_hash(
          "SELECT 1 FROM prompts WHERE name = ?", name
        )
        !row.nil?
      end
    end
  end
end
