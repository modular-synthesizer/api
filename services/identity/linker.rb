# frozen_string_literal: true

module Modusynth
  module Services
    module Identity
      # Links former accounts to identity accounts by email: the former account, with its
      # synthesizers, becomes the one its owner reaches with an identity access token. Fed
      # with the export of the identity service (`[{ "sub", "email" }]`). Idempotent: run it
      # again as people register on identity. Emails of former accounts are trusted as
      # verified (decided for the friends-and-testers base of 2026).
      class Linker
        Report = Struct.new(:linked, :already_linked, :without_former_account, :removed_projections,
                            :conflicts, keyword_init: true) do
          def self.empty
            new(linked: [], already_linked: [], without_former_account: [], removed_projections: [],
                conflicts: {})
          end
        end

        # @param entries [Array<Hash>] `{ 'sub' => ..., 'email' => ... }` per identity account.
        # @param dry_run [Boolean] decides everything but writes nothing.
        # @return [Report] the subs in each outcome; conflicts map a sub to its reason.
        def link(entries, dry_run: false)
          entries.each_with_object(Report.empty) do |entry, report|
            sub = entry['sub'].to_s
            email = entry['email'].to_s.strip.downcase
            next report.conflicts[sub] = 'malformed entry' if sub.empty? || email.empty?

            link_one(sub, email, report, dry_run)
          end
        end

        private

        def link_one(sub, email, report, dry_run)
          formers = former_accounts(email)
          projection = model.where(identity_sub: sub, password_digest: nil).first
          outcome = diagnose(sub, formers, projection)
          return record(outcome, sub, report) unless outcome == :link

          attach(formers.first, sub, projection) unless dry_run
          report.removed_projections << sub unless projection.nil?
          report.linked << sub
        end

        # What to do for one identity account: :link, or why not.
        def diagnose(sub, formers, projection)
          return :without_former_account if formers.empty?
          return 'several former accounts have this email' if formers.size > 1
          return :already_linked if formers.first.identity_sub == sub
          return 'the former account is linked to another sub' if formers.first.identity_sub?
          return 'the projection created by the token already has synthesizers' if projection&.memberships&.exists?

          :link
        end

        def record(outcome, sub, report)
          case outcome
          when :without_former_account then report.without_former_account << sub
          when :already_linked then report.already_linked << sub
          else report.conflicts[sub] = outcome
          end
        end

        # The projection goes first: `identity_sub` is unique.
        def attach(former, sub, projection)
          projection&.delete
          former.set(identity_sub: sub)
        end

        # Accounts that signed up on this API (they have a password), whatever the case of
        # their email.
        def former_accounts(email)
          model.where(email: /\A#{Regexp.escape(email)}\z/i, :password_digest.ne => nil).to_a
        end

        def model
          Modusynth::Models::Account
        end
      end
    end
  end
end
