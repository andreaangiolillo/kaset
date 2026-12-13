# ADR-0059: Google and YouTube network access in the local fork

## Status

Accepted in this fork. This supersedes the Last.fm and in-app extension decisions in ADR-0011, ADR-0014, and ADR-0053.

## Decision

The app only configures native HTTP requests to approved Google and YouTube hosts. Authenticated requests and the YouTube Music bootstrap require same-origin redirects. Artwork requests can redirect between approved hosts and supply no cookies. YouTube Music supplies lyrics, and the app reads release notes from a bundled Markdown file. The fork omits Last.fm and the in-app extension loader. The separate browser handoff extension still sends supported YouTube URLs to Kaset locally.

The WebKit content filter blocks resource URLs outside the approved HTTPS destinations. Login, account switching, and playback also validate frame navigations. Kaset attaches the filter before loading any remote page and leaves those pages unloaded if the filter fails. AirPlay is disabled for the playback WebViews.

## Verification

The website resource filter is an application control. A later network check should monitor and deny unapproved endpoints for Kaset and its WebKit helpers. Inspect sign-in, guest playback, signed-in playback, artwork, and lyrics before using a primary account. macOS can make its own service connections independently of Kaset.
