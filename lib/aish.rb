# frozen_string_literal: true

require_relative "aish/version"
require_relative "aish/database"
require_relative "aish/settings"
require_relative "aish/prompt"
require_relative "aish/keyring_wrapper"
require_relative "aish/client"
require_relative "aish/cli"
require_relative "aish/commands/prompt"
require_relative "aish/commands/config"

module Aish
  class Error < StandardError; end

  # Default configuration values
  DEFAULTS = {
    "model" => "anthropic/claude-3.5-haiku",
    "max_tokens" => "4096"
  }.freeze

  # Config directory path
  def self.config_dir
    @config_dir ||= File.expand_path("~/.config/aish")
  end

  # Database path
  def self.db_path
    File.join(config_dir, "aish.db")
  end

  # Ensure config directory exists
  def self.ensure_config_dir!
    FileUtils.mkdir_p(config_dir) unless Dir.exist?(config_dir)
  end
end
