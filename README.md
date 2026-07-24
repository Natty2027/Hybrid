# HybridMonetizationKit

StoreKit 2 entitlements plus a compliant US external web checkout — one binary,
region-gated at runtime.

## Why

Following Epic v. Apple and Apple's failed appeal, Apple revised guidelines
3.1.1, 3.1.1(a), 3.1.3 and 3.1.3(a) effective 1 May 2025: apps on the **US
storefront** may include buttons, links, and calls to action pointing to
purchase mechanisms outside in-app purchase, with no entitlement required, and
the 27% external-purchase commission was struck down. Outside the US, the old
restrictions still apply.

That's 15–30% of subscription revenue back, and it is awkward enough to
implement that most indie developers have left it on the table. The reported
failure modes are consistent:

1. Misleading comparative pricing → 5.1.1 violation.
2. External buttons that look like IAP buttons without the disclosure flow.
3. Global builds shipping external-link UI with no region check → fails review
   outside the US, sometimes costs the entitlement.

This kit removes all three by construction.

## How

**`StorefrontGate`** reads `Storefront.current` — not `Locale`, not IP, not the
SIM. It observes `Storefront.updates` so an Apple Account switch mid-session
flips the UI. It fails closed: unknown or unavailable means no link.

**`ExternalPurchaseLink`** renders `EmptyView()` outside permitted storefronts.
Not `.hidden()`, not `.disabled()` — genuinely absent from the hierarchy.

**`PriceClaimValidator`** computes the savings percentage from two all-in
prices and **rounds down**. You cannot hardcode "save 20%". Feed it the post-tax
web price and it writes the sentence, or tells you no honest claim exists.

```swift
PriceClaimValidator.claim(for: ExternalOffer(
    inAppPrice: 9.99,
    externalPriceAllInclusive: 8.53,   // AFTER tax
    currencyCode: "USD",
    destination: URL(string: "https://you.com/subscribe")!,
    periodDescription: "per month"
))
// .success → "Save 14% on our website"   (14.6% rounded down)
```

## And the boring parts that actually break

**`EntitlementStore`** merges StoreKit entitlements with externally-purchased
ones from your backend. A user who subscribed on your website and then installs
the app has *zero* StoreKit transactions — if your entitlement check only reads
StoreKit, they are locked out of something they paid for. That is the defining
hybrid-monetization bug and it produces refund requests.

**`RestoreCoordinator`** names `.noPurchasesFound` as its own case with its own
message. This is the state a reviewer hits, because the review account has never
bought anything, and a restore that silently succeeds with nothing is
indistinguishable from a broken one.

**`EntitlementState`** models grace period and billing retry, so a user whose
card just failed keeps access instead of being locked out mid-cycle.

## Layout

```
Storefront/    Runtime region gate + pure, testable policy rules
External/      Offer model, price claim validator, the link view
Entitlements/  Entitlement identity, merged StoreKit + external store
Restore/       Restore with every outcome named
Paywall/       Remotely-configurable paywall model with a safe fallback
UI/            Assembled PaywallView, disclosure sheet, restore button
Docs/          Region gating, test matrix, App Review notes
Examples/Demo/ Runnable SwiftUI demo app
```

## Setup

```swift
@State private var storefront = StorefrontGate()
@State private var entitlements = EntitlementStore(
    productMapping: { $0.hasPrefix("com.you.pro") ? .pro : nil },
    externalSync: { try await api.fetchWebEntitlements() }
)

WindowGroup {
    RootView()
        .hybridStorefrontGate(storefront)
        .environment(entitlements)
        .task { storefront.start(); entitlements.start() }
}
```

## The assembled paywall

If you don't want to lay out the screen yourself, `PaywallView` wires every
piece together in the compliant order — IAP plans as the primary call to
action, subscription terms, restore, and the external link *only* where the
storefront permits it. It stays vendor-neutral: you hand it a
`PaywallConfiguration` and an `onPurchase` closure and run your own
`Product.purchase()` inside it.

```swift
PaywallView(
    configuration: config,                 // from your server, or .fallback(...)
    restoreCoordinator: RestoreCoordinator(entitlementStore: entitlements),
    externalOffer: offer,                   // nil to never show a web link
    onPurchase: { plan in
        // your StoreKit purchase for plan.productID
    }
)
.hybridStorefrontGate(storefront)
```

## Demo

`Examples/Demo` is a runnable SwiftUI app (an executable product in this
package). It presents the real `PaywallView` with a storefront switcher so you
can watch the external-purchase link gate in and out between the US and a non-US
storefront without a sandbox account — the one behaviour that's otherwise
invisible on a dev machine.

```
swift run HybridMonetizationDemo        # macOS
```

On iOS, add the package to an app target and present `PaywallView` directly.

## Before you ship

`Docs/REGION_GATING.md` first — it explains why `Locale.current.region` is the
wrong signal and will silently show the link to the wrong people.

Then `Docs/TEST_MATRIX.md`. Rows 6, 7, 18 and 22 are the ones that catch real
bugs: storefront-vs-device-region, web-only purchaser on fresh install, and
restore-with-nothing-to-restore.

Budget two rejection rounds. Guidance from implementation write-ups in the
first half of 2026 is consistent that new guideline language gets enforced
strictly and unevenly until boundaries clarify through public rejections.

## Status

**Compiles clean and tested.** Builds with the Swift 6.3 toolchain for iOS 17
and macOS 14, with no warnings; all 27 tests pass (`swift test`). The
StoreKit-facing types (`StorefrontGate`, `EntitlementStore`, `RestoreCoordinator`)
were reconciled against the current `Storefront.updates` / `Transaction`
async-sequence shapes and `@Observable` main-actor isolation during that first
build.

The pure-logic tests (`PriceClaimValidatorTests`, `StorefrontPolicyTests`,
`EntitlementTests`) carry no StoreKit dependency and run anywhere; the
storefront- and transaction-dependent paths still need sandbox verification on a
device against `Docs/TEST_MATRIX.md`.

Verify the permitted-storefront list against current guidelines before
shipping. It was US-only as of July 2026; other jurisdictions are in motion.

## License

MIT. See LICENSE.
