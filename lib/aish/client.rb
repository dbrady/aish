# frozen_string_literal: true

require "net/http"
require "uri"
require "json"

module Aish
  # OpenRouter API client with streaming support
  class Client
    OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions"

    def initialize(api_key: nil, model: nil, max_tokens: nil)
      @api_key = api_key || KeyringWrapper.get_api_key
      @model = model || Settings.model
      @max_tokens = max_tokens || Settings.max_tokens
    end

    # Send a chat request with streaming
    # @param message [String] The user message
    # @param system_prompt [String, nil] Optional system prompt
    # @param output [IO] Where to write streamed output (default: $stdout)
    # @return [String] The complete response text
    def chat(message, system_prompt: nil, output: $stdout)
      raise Error, "No API key configured. Set OPENROUTER_API_KEY or run: aish config set-api-key" unless @api_key

      messages = build_messages(message, system_prompt)
      response_text = String.new

      stream_request(messages) do |chunk|
        output.print chunk
        output.flush
        response_text << chunk
      end

      output.puts unless response_text.end_with?("\n")
      response_text
    end

    private

    def build_messages(user_message, system_prompt)
      messages = []
      messages << { role: "system", content: system_prompt } if system_prompt
      messages << { role: "user", content: user_message }
      messages
    end

    def stream_request(messages, &block)
      uri = URI(OPENROUTER_URL)
      
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.read_timeout = 120

      request = Net::HTTP::Post.new(uri)
      request["Authorization"] = "Bearer #{@api_key}"
      request["Content-Type"] = "application/json"
      request["HTTP-Referer"] = "https://github.com/dbrady/aish"
      request["X-Title"] = "aish"

      request.body = {
        model: @model,
        messages: messages,
        max_tokens: @max_tokens,
        stream: true
      }.to_json

      http.request(request) do |response|
        unless response.is_a?(Net::HTTPSuccess)
          body = response.read_body
          error_msg = begin
            JSON.parse(body).dig("error", "message") || body
          rescue JSON::ParserError
            body
          end
          raise Error, "API request failed (#{response.code}): #{error_msg}"
        end

        parse_sse_stream(response, &block)
      end
    end

    def parse_sse_stream(response, &block)
      buffer = String.new

      response.read_body do |chunk|
        buffer << chunk

        while (line_end = buffer.index("\n"))
          line = buffer.slice!(0, line_end + 1).strip
          next if line.empty?

          if line.start_with?("data: ")
            data = line[6..]
            next if data == "[DONE]"

            begin
              parsed = JSON.parse(data)
              content = parsed.dig("choices", 0, "delta", "content")
              block.call(content) if content
            rescue JSON::ParserError
              # Skip malformed JSON
            end
          end
        end
      end
    end
  end
end
