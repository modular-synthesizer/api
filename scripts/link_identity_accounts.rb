# frozen_string_literal: true

# Links the former accounts of this API to identity accounts with the same email.
#
#   bundle exec ruby scripts/link_identity_accounts.rb <export.json> [--dry-run]
#
# <export.json> comes from the identity service: `pnpm accounts:export --out <file>`. It holds
# emails: delete it once linked. The database is the one of RACK_ENV in config/mongoid.yml
# (production: MONGODB_URL). Idempotent; --dry-run prints the outcome without writing.
require 'bundler/setup'
require 'json'
require 'dotenv'
# Variables already set win over the .env file.
ENV.merge!(Dotenv.load) { |_key, current, _from_file| current }

# Only what the models need: requiring the whole bundle would start Sinatra.
require 'mongoid'
require './module'
Mongoid.load!('config/mongoid.yml', ENV.fetch('RACK_ENV', 'development').to_sym)

path = ARGV.find { |arg| !arg.start_with?('--') }
abort 'usage: bundle exec ruby scripts/link_identity_accounts.rb <export.json> [--dry-run]' if path.nil?
dry_run = ARGV.include?('--dry-run')

report = Modusynth::Services::Identity::Linker.new.link(JSON.parse(File.read(path)), dry_run:)

puts dry_run ? 'DRY RUN: nothing written.' : 'Done.'
puts "linked: #{report.linked.size}"
puts "already linked: #{report.already_linked.size}"
puts "without a former account: #{report.without_former_account.size}"
puts "empty projections removed: #{report.removed_projections.size}"
puts "conflicts: #{report.conflicts.size}"
report.conflicts.each { |sub, reason| puts "  #{sub}: #{reason}" }
