# Installation

## Prerequisites

To use this application, you need to have installed :
* Ruby >= 3.0.0, preferably with RVM as the installation method
* MongoDB >= 6.0.0 as the database system

## Install dependencies

Go in the project folder and run the command :

```
gem install bundler
bundler install
```

## Environment variable

Copy the template in a .env file

```bash
cp env.template .env
```

Edit the `.env` file to add a valid value to the `MONGODB_URL` variable to plug the API on your database.

## Run the application

Go to your application folder and run the `bundle exec rackup` command, you can access the application at `http://localhost:9292`

## Run tests

To run tests, just go to a terminal and run `bundle exec rspec`

## Lint the application

TO run the linter, use the `rubocop` gem with the command `bundle exec rubocop`. For now only controllers have been linted.
## Identity access tokens

Besides the historical `auth_token`, every protected route accepts an access token of the identity service, `Authorization: Bearer <JWT>`, which takes precedence:

- the token is verified with the public keys of `IDENTITY_ISSUER` (`/.well-known/jwks.json`, cached 5 minutes): EdDSA only, `typ` `at+jwt`, issuer, audience (`IDENTITY_AUDIENCE`, default `synple`), expiry. With `IDENTITY_ISSUER` unset, access tokens are refused;
- the caller's account is a local projection of the identity account (`identity_sub`), created on its first request, whose username follows the token;
- its rights come from the `permissions` of the token (see `constants/identity_rights.rb`); an invalid token answers `401 { key: 'authorization', message: 'invalid' }`, a missing permission `403 { key: 'authorization', message: 'forbidden' }`.

### Linking former accounts

A former account is linked to the identity account with the same email, so that its owner finds their synthesizers. From the identity repository, export the accounts (the file holds emails: delete it afterwards), then link them here:

```bash
pnpm build && DATABASE_URL_UNPOOLED='<identity database>' pnpm accounts:export --out /tmp/identity-accounts.json
RACK_ENV=production MONGODB_URL='<api database>' bundle exec ruby scripts/link_identity_accounts.rb /tmp/identity-accounts.json --dry-run
RACK_ENV=production MONGODB_URL='<api database>' bundle exec ruby scripts/link_identity_accounts.rb /tmp/identity-accounts.json
rm /tmp/identity-accounts.json
```

The script is idempotent: run it again as people register on identity.
