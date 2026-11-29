module Modusynth
  module Services
    class Accounts < Modusynth::Services::Base
      include Singleton

      def search session:, query: '', **_
        return [] if query.size < 3

        model.where(username: /#{query}/).limit(10).to_a
      end

      def build username: nil, email: nil, password: nil, password_confirmation: nil, **rest
        model.new(username:, email:, password:, password_confirmation:)
      end

      # The local projection of an identity account: found by its `sub`, created on its first
      # request, and its username kept in line with the one in the access token. Identity owns
      # the username; this copy only serves display and search.
      def from_identity(sub:, username:)
        account = model.find_by(identity_sub: sub) || create_projection(sub:, username:)
        account.set(username:) if account.username != username
        account
      end

      def authenticate(username, password)
        account = find_or_fail_username username
        raise Modusynth::Exceptions.required 'password' if password.nil?
        raise Modusynth::Exceptions.forbidden 'username' unless account.authenticate(password)

        account
      end

      def find_or_fail_username(username)
        raise Modusynth::Exceptions.required 'username' if username.nil?

        # Only accounts with a password can sign in here: identity projections have none.
        account = model.where(username: username, :password_digest.ne => nil).first
        raise Modusynth::Exceptions.unknown 'username' if account.nil?

        account
      end

      def update instance, **payload
        if payload[:groups].is_a? Array
          instance.groups = payload[:groups].map.with_index do |group, index|
            Permissions::Groups.instance.find_or_fail(id: group[:id], field: "groups[#{index}].id")
          end
        end
        instance
      end

      def find_and_update_groups id: nil, groups: [], **_
        find_and_update(id:, groups:)
      end

      def model
        Modusynth::Models::Account
      end

      private

      # Two first requests of the same account may race: the unique index on `identity_sub`
      # lets one insert win, and the other reads it.
      def create_projection(sub:, username:)
        model.create!(identity_sub: sub, username:)
      rescue Mongo::Error::OperationFailure => e
        raise unless e.code == 11_000

        model.find_by(identity_sub: sub)
      end
    end
  end
end
