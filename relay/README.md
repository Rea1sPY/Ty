# TypeJet relay

A tiny Cloudflare Worker that lets up to six phones race over the internet. It forwards small JSON frames between the players of one room and never reads them.

## Deploy (free)

1. Make a free Cloudflare account and install Node.js (LTS).
2. In this folder:
   ```
   npm install
   npx wrangler login
   npx wrangler deploy
   ```
3. Wrangler prints a URL like `https://typejet-relay.<name>.workers.dev`. Opening it in a browser must say `TypeJet relay OK`.
4. Put it in the app as `wss://typejet-relay.<name>.workers.dev`: in `lib/core/relay_config.dart` (`kRelayUrl`, for everyone who installs your build) or per phone in Settings.

## Limits

Durable Objects run on the Workers Free plan. Requests are capped per day (WebSocket messages count 1 per 20); when the cap is hit the relay stops answering until 00:00 UTC. Check the current numbers at developers.cloudflare.com/durable-objects/platform/pricing.

## Safety

Frames are not encrypted and the relay operator can read them. Do not send anything private. At most 6 players per room, 4 KB per frame.

## Test

`npm test` runs a mock simulation of the routing logic.
