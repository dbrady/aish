# frozen_string_literal: true

module Aish
  # Settings management - key/value store in SQLite
  class Settings
    class << self
      def get(key)
        row = Database.connection.query_single_hash(
          "SELECT value FROM settings WHERE key = ?", key.to_s
        )
        row ? row[:value] : Aish::DEFAULTS[key.to_s]
      end

      def set(key, value)
        Database.connection.execute(
          "INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)",
          key.to_s, value.to_s
        )
      end

      def delete(key)
        Database.connection.execute(
          "DELETE FROM settings WHERE key = ?", key.to_s
        )
      end

      def all
        rows = Database.connection.query("SELECT key, value FROM settings")
        result = Aish::DEFAULTS.dup
        rows.each { |row| result[row[:key]] = row[:value] }
        result
      end

      # Convenience methods
      def model
        get("model")
      end

      def max_tokens
        get("max_tokens").to_i
      end
    end
  end
end
