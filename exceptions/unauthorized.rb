# frozen_string_literal: true

module Modusynth
  module Exceptions
    # The request has no valid identity access token: the client renews its token, or signs in.
    class Unauthorized < StandardError
      attr_reader :key, :error

      def initialize(key, error)
        super("#{key}.#{error}")
        @key = key
        @error = error
      end
    end
  end
end
