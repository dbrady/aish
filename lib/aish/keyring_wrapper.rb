# frozen_string_literal: true

begin
  require "keyring"
rescue LoadError
  # Keyring gem not available, will use env var fallback
end

module Aish
  # Wrapper for OS keyring access with environment variable fallback
  class KeyringWrapper
    SERVICE_NAME = "aish"
    ACCOUNT_NAME = "openrouter_api_key"

    class << self
      def get_api_key
        # First check environment variable
        env_key = ENV["OPENROUTER_API_KEY"]
        return env_key if env_key && !env_key.empty?

        # Try keyring if available
        return nil unless keyring_available?

        begin
          keyring.get_password(SERVICE_NAME, ACCOUNT_NAME)
        rescue StandardError
          nil
        end
      end

      def set_api_key(key)
        unless keyring_available?
          warn "Keyring not available. Set OPENROUTER_API_KEY environment variable instead."
          return false
        end

        begin
          keyring.set_password(SERVICE_NAME, ACCOUNT_NAME, key)
          true
        rescue StandardError => e
          warn "Failed to store API key in keyring: #{e.message}"
          false
        end
      end

      def delete_api_key
        return false unless keyring_available?

        begin
          keyring.delete_password(SERVICE_NAME, ACCOUNT_NAME)
          true
        rescue StandardError
          false
        end
      end

      def keyring_available?
        defined?(Keyring)
      end

      private

      def keyring
        @keyring ||= Keyring.new
      end
    end
  end
end
