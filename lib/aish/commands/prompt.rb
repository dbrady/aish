# frozen_string_literal: true

require "optimist"

module Aish
  module Commands
    # Prompt management subcommand
    class Prompt
      SUBCOMMANDS = %w[list show add edit delete].freeze

      class << self
        def run(argv)
          if argv.empty? || argv.first.start_with?("-")
            show_help
            return
          end

          subcommand = argv.shift
          case subcommand
          when "list" then list
          when "show" then show(argv)
          when "add" then add(argv)
          when "edit" then edit(argv)
          when "delete" then delete(argv)
          else
            warn "Unknown subcommand: #{subcommand}"
            show_help
            exit 1
          end
        end

        private

        def show_help
          puts <<~HELP
            aish prompt - Manage saved prompts

            Usage:
              aish prompt list              List all prompts
              aish prompt show <name>       Display a prompt's content
              aish prompt add <name>        Add a prompt (reads from stdin)
              aish prompt edit <name>       Edit a prompt in $EDITOR
              aish prompt delete <name>     Delete a prompt
          HELP
        end

        def list
          prompts = Aish::Prompt.all
          if prompts.empty?
            puts "No prompts saved. Add one with: aish prompt add <name>"
            return
          end

          puts "Saved prompts:"
          prompts.each do |prompt|
            preview = prompt.content.gsub(/\s+/, " ")[0, 50]
            preview += "..." if prompt.content.length > 50
            puts "  #{prompt.name}: #{preview}"
          end
        end

        def show(argv)
          name = argv.first
          unless name
            warn "Usage: aish prompt show <name>"
            exit 1
          end

          prompt = Aish::Prompt.find(name)
          unless prompt
            warn "Prompt '#{name}' not found."
            exit 1
          end

          puts prompt.content
        end

        def add(argv)
          name = argv.first
          unless name
            warn "Usage: aish prompt add <name>"
            warn "Reads content from stdin. Example:"
            warn "  echo 'You are a helpful assistant' | aish prompt add helper"
            exit 1
          end

          if $stdin.tty?
            warn "Enter prompt content (Ctrl+D to finish):"
          end

          content = $stdin.read.strip
          if content.empty?
            warn "Error: No content provided."
            exit 1
          end

          Aish::Prompt.create(name, content)
          puts "Prompt '#{name}' saved."
        end

        def edit(argv)
          name = argv.first
          unless name
            warn "Usage: aish prompt edit <name>"
            exit 1
          end

          editor = ENV["EDITOR"] || "vi"
          prompt = Aish::Prompt.find(name)
          content = prompt&.content || ""

          require "tempfile"
          Tempfile.create(["aish-prompt-", ".txt"]) do |f|
            f.write(content)
            f.flush

            system(editor, f.path)

            f.rewind
            new_content = f.read.strip

            if new_content.empty?
              warn "Error: Empty content. Prompt not saved."
              exit 1
            end

            Aish::Prompt.create(name, new_content)
            puts "Prompt '#{name}' saved."
          end
        end

        def delete(argv)
          name = argv.first
          unless name
            warn "Usage: aish prompt delete <name>"
            exit 1
          end

          unless Aish::Prompt.exists?(name)
            warn "Prompt '#{name}' not found."
            exit 1
          end

          Aish::Prompt.delete(name)
          puts "Prompt '#{name}' deleted."
        end
      end
    end
  end
end
