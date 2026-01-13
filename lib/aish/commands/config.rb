# frozen_string_literal: true

require "optimist"
require "io/console"

module Aish
  module Commands
    # Config management subcommand
    class Config
      SUBCOMMANDS = %w[list get set set-api-key].freeze

      class << self
        def run(argv)
          if argv.empty? || argv.first.start_with?("-")
            show_help
            return
          end

          subcommand = argv.shift
          case subcommand
          when "list" then list
          when "get" then get(argv)
          when "set" then set(argv)
          when "set-api-key" then set_api_key
          else
            warn "Unknown subcommand: #{subcommand}"
            show_help
            exit 1
          end
        end

        private

        def show_help
          puts <<~HELP
            aish config - Manage settings

            Usage:
              aish config list              List all settings
              aish config get <key>         Get a setting value
              aish config set <key> <value> Set a setting value
              aish config set-api-key       Securely set API key (stored in OS keyring)

            Settings:
              model       Default model (e.g., anthropic/claude-3.5-haiku)
              max_tokens  Maximum tokens in response
          HELP
        end

        def list
          puts "Current settings:"
          Settings.all.each do |key, value|
            puts "  #{key}: #{value}"
          end

          # Show API key status
          api_key = KeyringWrapper.get_api_key
          if api_key
            masked = api_key[0, 8] + "..." + api_key[-4, 4]
            puts "  api_key: #{masked} (from #{api_key_source})"
          else
            puts "  api_key: (not set)"
          end
        end

        def get(argv)
          key = argv.first
          unless key
            warn "Usage: aish config get <key>"
            exit 1
          end

          if key == "api_key"
            api_key = KeyringWrapper.get_api_key
            if api_key
              masked = api_key[0, 8] + "..." + api_key[-4, 4]
              puts masked
            else
              warn "API key not set."
              exit 1
            end
          else
            value = Settings.get(key)
            if value
              puts value
            else
              warn "Setting '#{key}' not found."
              exit 1
            end
          end
        end

        def set(argv)
          if argv.length < 2
            warn "Usage: aish config set <key> <value>"
            exit 1
          end

          key = argv.shift
          value = argv.join(" ")

          if key == "api_key"
            warn "Use 'aish config set-api-key' to securely set the API key."
            exit 1
          end

          Settings.set(key, value)
          puts "Set #{key} = #{value}"
        end

        def set_api_key
          print "Enter your OpenRouter API key: "

          # Read password without echo if possible
          api_key = if $stdin.respond_to?(:noecho)
                      $stdin.noecho(&:gets)&.chomp
                    else
                      $stdin.gets&.chomp
                    end
          puts

          if api_key.nil? || api_key.empty?
            warn "Error: No API key provided."
            exit 1
          end

          if KeyringWrapper.set_api_key(api_key)
            puts "API key stored securely in system keyring."
          else
            warn "Could not store in keyring. Set OPENROUTER_API_KEY environment variable instead."
            exit 1
          end
        end

        def api_key_source
          if ENV["OPENROUTER_API_KEY"] && !ENV["OPENROUTER_API_KEY"].empty?
            "environment"
          else
            "keyring"
          end
        end
      end
    end
  end
end
