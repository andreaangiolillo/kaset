# ADR-0058: Manual app updates for the audited fork

## Status

Accepted. Supersedes [ADR-0007](0007-sparkle-auto-updates.md) in this fork.

## Context

The packaged fork trusted the upstream Sparkle feed and signing key. An accepted update could replace a locally reviewed build with an upstream release that had undergone a different review.

## Decision

Remove application self-updates from all build configurations, including the Sparkle dependency, update controls, feed configuration and installer permissions. The release verifier checks the packaged plist, executable linkage, embedded framework and entitlements for updater remnants. The release workflow can still produce downloadable artifacts without publishing a Sparkle feed.

## Consequences

Owners apply app and security updates by reviewing the new revision, rebuilding and replacing their local copy. Release notes and optional browser extension updates remain available as separate features.
