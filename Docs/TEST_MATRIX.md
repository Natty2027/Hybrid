# Test matrix

Sandbox testing for hybrid monetization. Every row is a real state a user or
reviewer will reach.

## Setup

1. App Store Connect ▸ Users and Access ▸ Sandbox ▸ create testers in **at
   least two regions**: United States and one non-US (United Kingdom is easy).
2. On device: Settings ▸ Developer ▸ Sandbox Apple Account ▸ sign in.
3. Add a StoreKit configuration file to the scheme for fast local iteration,
   but **do not** rely on it alone — it does not exercise real storefront
   behavior.

## Storefront gating

| # | Setup | Expected |
|---|---|---|
| 1 | US sandbox account | External link visible |
| 2 | UK sandbox account | External link completely absent from hierarchy |
| 3 | Switch US → UK while app is foregrounded | Link disappears without relaunch |
| 4 | Switch UK → US while app is foregrounded | Link appears without relaunch |
| 5 | Airplane Mode at cold launch | No link (fails closed), no crash, paywall still renders IAP |
| 6 | US account, device region set to Japan | Link **visible** — storefront governs, not device region |
| 7 | UK account, device region set to US | Link **hidden** |

Row 6 and 7 are the ones that catch a locale-based implementation. Run them.

## Price claims

| # | In-app | Web all-in | Expected |
|---|---|---|---|
| 8 | $9.99 | $7.99 | "Save 20% on our website" |
| 9 | $9.99 | $8.53 | "Save 14%" — rounds down from 14.6% |
| 10 | $9.99 | $9.90 | No claim; neutral copy or no link |
| 11 | $9.99 | $10.99 | No claim; validator returns `.noSavings` |
| 12 | Destination is `http://` | — | Validator returns `.insecureDestination` |

## Purchase and entitlement

| # | Scenario | Expected |
|---|---|---|
| 13 | Buy monthly in sandbox | Entitlement active within seconds, paywall dismisses |
| 14 | Cancel in sandbox, before period ends | Access retained, `willRenew == false` |
| 15 | Let sandbox subscription lapse | Access removed on next refresh |
| 16 | Force billing retry (sandbox interrupted purchase) | Grace period keeps access, soft prompt shown |
| 17 | Buy, delete app, reinstall, do nothing | `currentEntitlements` restores silently on launch |
| 18 | Buy on web only, install app fresh | External sync grants access — **this is the one that breaks** |
| 19 | Backend down, StoreKit purchase active | Access retained, quiet error, not a lockout |
| 20 | Ask to Buy / Family Sharing approval pending | `.purchasePending` message, no dead spinner |

Row 18 is the hybrid-specific bug. A user who bought on your website and then
installs the app has zero StoreKit transactions. If your entitlement check only
reads StoreKit, they are locked out of something they paid for, and they will
ask for a refund. Test it.

## Restore

| # | Scenario | Expected |
|---|---|---|
| 21 | Restore with an account that has purchases | "Your purchase has been restored." |
| 22 | Restore with a **fresh** account, no purchases | "No previous purchases were found…" — an explicit message, not silence |
| 23 | Cancel the Apple Account sign-in sheet | Returns to `.idle`, no error alert |
| 24 | Restore with no network | Named error with retry suggestion |

Row 22 is what the reviewer will hit, because the review account has never
bought anything. A restore button that appears to do nothing is a rejection.

## Before submitting

- [ ] Rows 1–7 pass on a **physical device**, not just the simulator.
- [ ] Row 18 passes.
- [ ] Row 22 shows a real message.
- [ ] Screenshots in App Store Connect were taken on a US account if they show
      the external link — and consider not showing it in screenshots at all,
      since metadata is reviewed globally.
- [ ] `Docs/APP_REVIEW_NOTES.md` filled in and pasted into App Store Connect.
