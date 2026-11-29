# frozen_string_literal: true

# The permission of the identity service that grants each right, for callers that
# authenticate with an access token. A right missing here (accounts::admin, groups::*,
# rights::*...) is never granted to them: identity administers accounts, roles and
# permissions itself. Kept out of `Rights`, whose constants are all right labels.
module IdentityRights
  PERMISSIONS = {
    Rights::ACCOUNTS_READ => 'members:search',
    Rights::CATEGORIES_READ => 'categories:read',
    Rights::CATEGORIES_WRITE => 'categories:write',
    Rights::GENERATORS_READ => 'generators:read',
    Rights::GENERATORS_WRITE => 'generators:write',
    Rights::SYNTHESIZERS_READ => 'synthesizers:read',
    Rights::SYNTHESIZERS_WRITE => 'synthesizers:write',
    Rights::TOOLS_READ => 'blueprints:read',
    Rights::TOOLS_WRITE => 'blueprints:write',
    Rights::TOOLS_EXP => 'blueprints:experimental'
  }.freeze

  # Whether an identity caller holding `permissions` has the right `label`.
  def self.granted?(permissions, label)
    permission = PERMISSIONS[label]
    !permission.nil? && permissions.include?(permission)
  end
end
