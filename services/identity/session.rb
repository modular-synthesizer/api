# frozen_string_literal: true

module Modusynth
  module Services
    module Identity
      # What a request authenticated by an identity access token knows about its caller. It
      # answers like a `Models::Session` where the code reads one (`account`, `expired?`), but
      # is never stored: the token is checked on every request, and expires by itself.
      class Session
        attr_reader :account, :permissions, :sid

        def initialize(account:, permissions:, sid:)
          @account = account
          @permissions = permissions
          @sid = sid
        end

        # A verified token is unexpired by definition.
        def expired?
          false
        end

        def identity?
          true
        end
      end
    end
  end
end
