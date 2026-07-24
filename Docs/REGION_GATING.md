# Region gating

The single most important file in this kit. Read before shipping.

## What changed

Epic v. Apple concluded when the Supreme Court declined to hear the appeals.
Apple updated the App Review Guidelines effective **1 May 2025**, revising
3.1.1, 3.1.1(a), 3.1.3 and 3.1.3(a) for apps distributed in the **United
States**. On the US storefront, apps may include buttons, external links, and
other calls to action directing customers to purchasing mechanisms outside
in-app purchase, and no longer need the StoreKit External Purchase Link
Entitlement to do it. The 27% commission on external purchases was struck down.

**Everywhere else, the old restrictions still apply.** Apps outside the US
generally may not include such links without an appropriate entitlement.

## The rule this creates

One binary. The link is a **runtime** decision.

Shipping two builds is technically allowed but rarely worth it — you only want
separate builds when the experience meaningfully differs beyond the link.
Otherwise read the storefront at runtime and hide the UI outside the US.

## Why `Storefront.current` and nothing else

| Signal | Why it's wrong |
|---|---|
| `Locale.current.region` | Device language/region setting. A user with a US Apple Account travelling in Japan may have region JP. Unrelated to which storefront they buy from. |
| SIM / carrier country | Same problem, plus wrong on Wi-Fi-only devices. |
| IP geolocation | VPNs. Also a network call you don't need. |
| `Storefront.current` | **Correct.** The App Store storefront the Apple Account is signed in to. This is the thing Apple's rule is scoped to. |

A user in Berlin signed into a US Apple Account is on the US storefront and
should see the link. A user in Texas signed into a German account should not.
Only `Storefront.current` gets both of those right.

## Fail closed

`StorefrontGate.allowsExternalPurchaseLinks` returns `false` for both
`.undetermined` and `.unavailable`. The asymmetry is deliberate:

- Showing the link where it is not permitted → review failure, possible
  entitlement revocation.
- Hiding it where it is permitted → you lose some margin on a few sessions
  until the storefront resolves.

Never default to showing. Never render a placeholder that becomes the link.

## Storefront changes mid-session

The user can switch Apple Accounts in Settings without quitting your app.
`StorefrontGate` observes `Storefront.updates` for exactly this. If you replace
it with a one-shot `await Storefront.current` at launch, a mid-session account
switch leaves the link visible in the wrong region.

## Do not add the EU to the permitted list

The EU has its own regime under the Digital Markets Act with different
mechanics — alternative distribution, separate entitlements, a different fee
structure, different disclosure requirements. An EU external link is not the
same product as a US one. `StorefrontPolicy.externalPurchaseLinkStorefronts` is
US-only on purpose. If you need EU support, build it as a separate path, not by
appending country codes to that set.

## The look-alike button trap

If the external link visually resembles the in-app purchase button — similar
size, position, prominence, language — App Review pattern-matches on the visual
and expects the full disclosure flow regardless of what you intended.

`ExternalPurchaseLink` defaults to `.secondary` style and
`requiresDisclosure: true` for this reason. If you promote the link to primary
visual weight, keep the disclosure on.

## The pricing trap

Advertising a saving that the actual all-in web price does not support is a
5.1.1 violation. Sales tax is where this usually goes wrong: the list price is
20% lower, the post-tax price is 15% lower, and the app says 20%.

`PriceClaimValidator` takes the **all-inclusive** external price and computes
the percentage itself, rounding down. Do not compute it yourself and do not
hardcode it.

## Expect rejections

Guidance from implementation write-ups in the first half of 2026: budget for
two rejection rounds on an external-link submission. New guideline language
tends to be enforced strictly and unevenly until boundaries clarify through
public rejections. Ship early in your release window.

## Sources

- iClarified, *Apple Updates App Store Rules to Allow External Purchase Links
  in US*, 2 May 2025
- Stora, *How to Add External Purchase Links to Your iOS App in 2026*, 16 May 2026
- App Store Review Guidelines §3.1.1 —
  https://developer.apple.com/app-store/review/guidelines/
