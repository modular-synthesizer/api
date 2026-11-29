# frozen_string_literal: true

module Modusynth
  module Services
    # Everything needed to trust the access tokens (JWT) issued by the identity service.
    module Identity
      autoload :AccessTokens, './services/identity/access_tokens'
      autoload :Jwks, './services/identity/jwks'
      autoload :Linker, './services/identity/linker'
      autoload :Session, './services/identity/session'
    end
  end
end
