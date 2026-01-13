# frozen_string_literal: true

require "optimist"

module Aish
  # Main CLI - handles chat mode and subcommand delegation
  class CLI
    SUBCOMMANDS = %w[prompt config].freeze

    class << self
      def run(argv)
        # Check for subcommand first
        if argv.any? && SUBCOMMANDS.include?(argv.first)
          delegate_subcommand(argv)
          return
        end

        # Check for external subcommand (git-style extensibility)
        if argv.any? && !argv.first.start_with?("-")
          external = find_external_command(argv.first)
          if external
            exec(external, *argv[1..])
            return
          end
        end

        # Parse options for chat mode
        opts = parse_options(argv)
        message = build_message(opts, argv)

        if message.nil? || message.empty?
          Optimist.educate
          return
        end

        execute_chat(opts, message)
      end

      private

      def delegate_subcommand(argv)
        subcommand = argv.shift
        case subcommand
        when "prompt"
          Commands::Prompt.run(argv)
        when "config"
          Commands::Config.run(argv)
        end
      end

      def find_external_command(name)
        cmd_name = "aish-#{name}"
        ENV["PATH"].split(File::PATH_SEPARATOR).each do |dir|
          path = File.join(dir, cmd_name)
          return path if File.executable?(path)
        end
        nil
      end

      def parse_options(argv)
        Optimist.options(argv) do
          version "aish #{Aish::VERSION}"
          banner <<~BANNER
            aish - AI Shell CLI for OpenRouter

            Usage:
              aish [options] "message"
              aish [options] --infile=FILE
              aish prompt <subcommand> [args]
              aish config <subcommand> [args]

            Options:
          BANNER

          opt :infile, "Read input from file", type: :string
          opt :outfile, "Write output to file", type: :string
          opt :prompt, "Use named system prompt", type: :string
          opt :max_tokens, "Maximum tokens in response", type: :integer
          opt :model, "Model to use (overrides default)", type: :string

          stop_on_unknown
        end
      end

      def build_message(opts, remaining_argv)
        if opts[:infile]
          unless File.exist?(opts[:infile])
            warn "Error: File not found: #{opts[:infile]}"
            exit 1
          end
          File.read(opts[:infile])
        elsif remaining_argv.any?
          remaining_argv.join(" ")
        elsif !$stdin.tty?
          $stdin.read
        end
      end

      def execute_chat(opts, message)
        # Look up named prompt if specified
        system_prompt = nil
        if opts[:prompt]
          prompt = Prompt.find(opts[:prompt])
          if prompt.nil?
            warn "Error: Prompt '#{opts[:prompt]}' not found. Use 'aish prompt list' to see available prompts."
            exit 1
          end
          system_prompt = prompt.content
        end

        # Create client with overrides
        client = Client.new(
          model: opts[:model],
          max_tokens: opts[:max_tokens]
        )

        # Set up output
        output = $stdout
        outfile = nil
        if opts[:outfile]
          outfile = File.open(opts[:outfile], "w")
          output = TeeIO.new($stdout, outfile)
        end

        begin
          client.chat(message, system_prompt: system_prompt, output: output)
        ensure
          outfile&.close
        end
      end
    end

    # Helper to write to multiple IO objects
    class TeeIO
      def initialize(*ios)
        @ios = ios
      end

      def print(*args)
        @ios.each { |io| io.print(*args) }
      end

      def puts(*args)
        @ios.each { |io| io.puts(*args) }
      end

      def flush
        @ios.each(&:flush)
      end
    end
  end
end
